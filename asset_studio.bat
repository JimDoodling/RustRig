@echo off
rem IRONROAD Asset Studio: browse and edit every asset in the project (needs the project folder, not the exported game).
rem When it closes, Godot reimports anything changed so the game picks it up.
cd /d "%~dp0project"
"%~dp0tools\Godot_v4.4.1-stable_win64.exe" --path . res://scenes/studio.tscn --resolution 1600x900
"%~dp0tools\Godot_v4.4.1-stable_win64_console.exe" --headless --path . --import
