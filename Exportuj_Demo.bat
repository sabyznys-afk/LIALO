@echo off
setlocal
title LIALO - Windows Demo Export

echo ========================================================
echo   LIALO - Windows Demo Export (Preset: "Windows Demo")
echo ========================================================

set "GODOT_EXE="
for %%P in (
  "C:\Users\arnos\Downloads\Godot_v4.7.2-stable_win64.exe\Godot_v4.7.2-stable_win64_console.exe"
  "godot"
  "godot4"
) do (
  if exist %%P set "GODOT_EXE=%%~P"
)

if "%GODOT_EXE%"=="" (
  where godot >nul 2>nul && set "GODOT_EXE=godot"
)
if "%GODOT_EXE%"=="" (
  echo [ERROR] Godot 4.7.2 console executable not found!
  echo Edit Exportuj_Demo.bat and set GODOT_EXE path.
  exit /b 1
)

echo Using Godot: "%GODOT_EXE%"
if not exist "%~dp0dist\demo" mkdir "%~dp0dist\demo"

echo [1/2] Importing project resources...
"%GODOT_EXE%" --headless --path "%~dp0." --import
if errorlevel 1 (
  echo [ERROR] Godot import failed!
  exit /b 1
)

echo [2/2] Exporting preset "Windows Demo" -> dist\demo\LIALO_Demo.exe ...
"%GODOT_EXE%" --headless --path "%~dp0." --export-release "Windows Demo"
if errorlevel 1 (
  echo [ERROR] Export failed! Check Godot output above.
  exit /b 1
)

if not exist "%~dp0dist\demo\LIALO_Demo.exe" (
  echo [ERROR] Expected output missing: dist\demo\LIALO_Demo.exe
  exit /b 1
)

echo.
echo [SUCCESS] Exported: dist\demo\LIALO_Demo.exe
exit /b 0
