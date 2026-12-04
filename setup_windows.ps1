# IRONROAD - Windows setup. Run from the project folder in PowerShell:
#   powershell -ExecutionPolicy Bypass -File .\setup_windows.ps1          # get Godot 4.4.1 and play
#   powershell -ExecutionPolicy Bypass -File .\setup_windows.ps1 -Dev     # also install the C++ toolchain and rebuild the sim core
param([switch]$Dev, [switch]$NoLaunch)
$ErrorActionPreference = "Stop"
$root = $PSScriptRoot
$tools = Join-Path $root "tools"
$godot = Join-Path $tools "Godot_v4.4.1-stable_win64.exe"
New-Item -ItemType Directory -Force -Path $tools | Out-Null

# 1. Godot 4.4.1 (official release, checked against the published SHA-512)
if (-not (Test-Path $godot)) {
    $base = "https://github.com/godotengine/godot/releases/download/4.4.1-stable"
    $zipName = "Godot_v4.4.1-stable_win64.exe.zip"
    $zip = Join-Path $tools $zipName
    Write-Host "Downloading Godot 4.4.1..."
    $ProgressPreference = "SilentlyContinue"   # the progress bar slows Invoke-WebRequest down a lot in PowerShell 5.1
    Invoke-WebRequest "$base/$zipName" -OutFile $zip -UseBasicParsing
    # GitHub serves the sums file as application/octet-stream, so .Content is a byte array: decode it to text first
    $content = (Invoke-WebRequest "$base/SHA512-SUMS.txt" -UseBasicParsing).Content
    if ($content -is [byte[]]) { $content = [System.Text.Encoding]::UTF8.GetString($content) }
    $line = $content -split "`r?`n" | Where-Object { $_ -match "\s$([regex]::Escape($zipName))\s*$" } | Select-Object -First 1
    if (-not $line) { Remove-Item $zip; throw "No SHA-512 entry for $zipName in SHA512-SUMS.txt" }
    $want = ($line.Trim() -split "\s+")[0].ToLower()
    $got = (Get-FileHash $zip -Algorithm SHA512).Hash.ToLower()
    if ($got -ne $want) { Remove-Item $zip; throw "Godot download checksum mismatch" }
    Expand-Archive $zip -DestinationPath $tools -Force
    Remove-Item $zip
}
Write-Host "Godot: $godot"

# 2. Optional developer toolchain: Python + SCons + Visual Studio C++ build tools, then rebuild
if ($Dev) {
    if (-not (Get-Command python -ErrorAction SilentlyContinue)) {
        winget install -e --id Python.Python.3.12 --accept-source-agreements --accept-package-agreements
        $env:Path = [Environment]::GetEnvironmentVariable("Path", "Machine") + ";" + [Environment]::GetEnvironmentVariable("Path", "User")
    }
    python -m pip install --upgrade scons
    $vswhere = "${env:ProgramFiles(x86)}\Microsoft Visual Studio\Installer\vswhere.exe"
    $hasVC = (Test-Path $vswhere) -and (& $vswhere -products * -requires Microsoft.VisualStudio.Component.VC.Tools.x86.x64 -property installationPath)
    if (-not $hasVC) {
        winget install -e --id Microsoft.VisualStudio.2022.BuildTools --accept-source-agreements --accept-package-agreements `
            --override "--quiet --wait --add Microsoft.VisualStudio.Workload.VCTools --includeRecommended"
    }
    & (Join-Path $root "build_windows.bat")
    if ($LASTEXITCODE -ne 0) { throw "Build failed" }
}

$dll = Join-Path $root "project\bin\libironroad.windows.template_debug.x86_64.dll"
if (-not (Test-Path $dll)) { throw "Sim core DLL missing: run with -Dev to build it" }

# 3. Import assets once, then run the game
& $godot --headless --path (Join-Path $root "project") --import | Out-Null
if (-not $NoLaunch) { & $godot --path (Join-Path $root "project") }
