@echo off
rem Run RustRig. Add "editor" to open the Godot editor instead.
cd /d "%~dp0"
rem After the sim core was renamed from ironroad to rustrig, an old import cache still points at the old name: re-import once
if exist "project\.godot\extension_list.cfg" findstr /c:"ironroad.gdextension" "project\.godot\extension_list.cfg" >nul && "tools\Godot_v4.4.1-stable_win64.exe" --headless --path project --import
if /I "%1"=="editor" ( "tools\Godot_v4.4.1-stable_win64.exe" -e --path project ) else ( "tools\Godot_v4.4.1-stable_win64.exe" --path project )
