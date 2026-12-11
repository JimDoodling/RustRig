# Builds RustRig-New.exe (the rebuild) on Windows. Run from anywhere in PowerShell:
#   powershell -ExecutionPolicy Bypass -File .\rebuild\build_windows.ps1
# It fetches Godot 4.7.2 and its Windows export templates the first time (about 1.3 GB, checked against the
# published SHA-512), builds the physics core with MSVC, and exports to rebuild\export\ (or -Out <folder>).
# It needs Python and the Visual Studio C++ build tools; setup_windows.ps1 -Dev in the repo root installs both.
param([string]$Out = "")
$ErrorActionPreference = "Stop"
$ProgressPreference = "SilentlyContinue"   # the progress bar slows Invoke-WebRequest down a lot in PowerShell 5.1
$root = $PSScriptRoot
$tools = Join-Path $root "tools"
$release = "4.7.2-stable"
$base = "https://github.com/godotengine/godot/releases/download/$release"
$godot = Join-Path $tools "Godot_v${release}_win64_console.exe"
$templates = Join-Path $env:APPDATA "Godot\export_templates\4.7.2.stable"
if (-not $Out) { $Out = Join-Path $root "export" }
New-Item -ItemType Directory -Force -Path $tools, $Out | Out-Null

function Get-Checked([string]$name) {
    $file = Join-Path $tools $name
    Write-Host "Downloading $name..."
    Invoke-WebRequest "$base/$name" -OutFile $file -UseBasicParsing
    $sums = (Invoke-WebRequest "$base/SHA512-SUMS.txt" -UseBasicParsing).Content
    if ($sums -is [byte[]]) { $sums = [System.Text.Encoding]::UTF8.GetString($sums) }
    $line = $sums -split "`r?`n" | Where-Object { $_ -match "\s$([regex]::Escape($name))\s*$" } | Select-Object -First 1
    if (-not $line) { Remove-Item $file; throw "No SHA-512 entry for $name" }
    if ((Get-FileHash $file -Algorithm SHA512).Hash.ToLower() -ne ($line.Trim() -split "\s+")[0].ToLower()) {
        Remove-Item $file; throw "${name}: checksum mismatch"
    }
    return $file
}

# 1. Godot 4.7.2 editor (it does the import and the export)
if (-not (Test-Path $godot)) {
    $zip = Get-Checked "Godot_v${release}_win64.exe.zip"
    Expand-Archive $zip -DestinationPath $tools -Force
    Remove-Item $zip
}

# 2. Windows export templates, in the place Godot looks for them. Only the two Windows ones are kept.
if (-not (Test-Path (Join-Path $templates "windows_release_x86_64.exe"))) {
    $tpz = Get-Checked "Godot_v${release}_export_templates.tpz"
    New-Item -ItemType Directory -Force -Path $templates | Out-Null
    Add-Type -AssemblyName System.IO.Compression.FileSystem
    $archive = [System.IO.Compression.ZipFile]::OpenRead($tpz)
    try {
        foreach ($entry in $archive.Entries) {
            if ($entry.Name -in @("windows_release_x86_64.exe", "windows_debug_x86_64.exe", "version.txt")) {
                [System.IO.Compression.ZipFileExtensions]::ExtractToFile($entry, (Join-Path $templates $entry.Name), $true)
            }
        }
    } finally { $archive.Dispose() }
    Remove-Item $tpz
}

# 3. The physics core: the debug build is what the editor loads to import, the release build is what ships
Push-Location (Join-Path $root "core")
try {
    foreach ($target in @("template_debug", "template_release")) {
        python -m SCons platform=windows target=$target arch=x86_64 "-j$env:NUMBER_OF_PROCESSORS"
        if ($LASTEXITCODE -ne 0) { throw "Physics core build failed ($target)" }
    }
} finally { Pop-Location }

# 4. Import, then export. The game is stamped with the state it was built from, for the report key (F2) to tell.
$game = Join-Path $root "game"
$commit = "unknown"
try { $found = (& git -C $root rev-parse --short HEAD); if ($LASTEXITCODE -eq 0 -and $found) { $commit = "$found".Trim() } } catch { }
$stamp = '{"commit": "' + $commit + '", "built": "' + (Get-Date -Format "yyyy-MM-dd HH:mm") + '"}'
[System.IO.File]::WriteAllText((Join-Path $game "build.json"), $stamp)
& $godot --headless --path $game --import
$exe = Join-Path $Out "RustRig-New.exe"
& $godot --headless --path $game --export-release "Windows Desktop" $exe
if (-not (Test-Path $exe)) { throw "Export failed: $exe was not written" }
# The game's data is RustRig-New.pck beside the exe, not packed inside it: with every continent's map the
# exe passed 2 GB, and antivirus distrusts a huge exe (Norton flagged the old game's). Copy both together.
if (-not (Test-Path (Join-Path $Out "RustRig-New.pck"))) { throw "Export failed: RustRig-New.pck was not written beside the exe" }
# The credits and licences go beside the game too (the same text as its Credits and licences screen).
python (Join-Path $root "make_credits.py") --txt (Join-Path $Out "CREDITS.txt")
if ($LASTEXITCODE -ne 0) { throw "CREDITS.txt was not written" }
# A helper program (one that tests the game by writing commands to a file) plays its own game, with its own
# trip, rig, money, settings and reports: this starts it. The player's own game is RustRig-New.exe as ever.
$bat = "@echo off`r`nrem The helper's own game: see remote_command_README.txt in %APPDATA%\Godot\app_userdata\RustRig`r`nstart `"`" `"%~dp0RustRig-New.exe`" -- --helper`r`n"
[System.IO.File]::WriteAllText((Join-Path $Out "Play as helper.bat"), $bat, [System.Text.Encoding]::ASCII)
# The same as a program, so it can be pinned to the taskbar: built with the C# compiler Windows comes with.
$csc = Join-Path $env:WINDIR "Microsoft.NET\Framework64\v4.0.30319\csc.exe"
if (Test-Path $csc) {
    & $csc /nologo /target:winexe /optimize+ "/win32icon:$(Join-Path $game 'icon.ico')" "/out:$(Join-Path $Out 'RustRig Helper.exe')" (Join-Path $root "helper_launcher.cs")
    if ($LASTEXITCODE -ne 0) { throw "RustRig Helper.exe was not built" }
} else { Write-Host "No C# compiler found: RustRig Helper.exe not built (Play as helper.bat does the same)" }
Write-Host "Built $exe"
