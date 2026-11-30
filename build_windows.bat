@echo off
rem Build the IRONROAD sim core DLL with MSVC (run setup_windows.ps1 -Dev once to install the tools).
rem   build_windows.bat           debug build (used by the editor and for play)
rem   build_windows.bat release   optimised build
setlocal
set TARGET=template_debug
if /I "%1"=="release" set TARGET=template_release
cd /d "%~dp0extension"
python -m SCons platform=windows target=%TARGET% arch=x86_64 -j%NUMBER_OF_PROCESSORS%
