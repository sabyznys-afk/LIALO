@echo off
setlocal
set "GODOT_EXE=C:\Users\arnos\Downloads\Godot_v4.7.2-stable_win64.exe\Godot_v4.7.2-stable_win64.exe"
if not exist "%GODOT_EXE%" (
    echo [ERROR] Godot 4.7.2 executable not found at:
    echo   %GODOT_EXE%
    pause
    exit /b 1
)
cd /d "%~dp0"
start "" "%GODOT_EXE%" --rendering-driver opengl3 --path "%~dp0"
exit /b 0
