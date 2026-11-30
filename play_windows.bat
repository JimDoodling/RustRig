@echo off
rem Run IRONROAD. Add "editor" to open the Godot editor instead.
cd /d "%~dp0"
if /I "%1"=="editor" ( "tools\Godot_v4.4.1-stable_win64.exe" -e --path project ) else ( "tools\Godot_v4.4.1-stable_win64.exe" --path project )
