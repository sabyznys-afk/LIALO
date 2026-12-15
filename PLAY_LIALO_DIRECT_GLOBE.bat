@echo off
setlocal
set "GODOT_EXE=C:\Users\arnos\Downloads\Godot_v4.7.2-stable_win64.exe\Godot_v4.7.2-stable_win64.exe"
if not exist "%GODOT_EXE%" (
    set "GODOT_EXE=C:\Users\arnos\Downloads\Godot_v4.7.2-stable_win64.exe\Godot_v4.7.2-stable_win64_console.exe"
)
if not exist "%GODOT_EXE%" (
    echo [ERROR] Godot 4.7.2 executable not found at:
    echo   C:\Users\arnos\Downloads\Godot_v4.7.2-stable_win64.exe\
    pause
    exit /b 1
)
set "PROJECT_DIR=D:\downpour-godot-wt-globe"
if not exist "%PROJECT_DIR%\project.godot" (
    set "PROJECT_DIR=%~dp0"
)
cd /d "%PROJECT_DIR%"
start "" "%GODOT_EXE%" --rendering-driver opengl3 --path . -- --globe
exit /b 0
