@echo off
cd /d D:\downpour-godot
if exist "C:\Users\arnos\AppData\Local\Python\bin\pythonw.exe" (
    start "" "C:\Users\arnos\AppData\Local\Python\bin\pythonw.exe" tools\ram_ai_monitor.py
) else (
    start "" python tools\ram_ai_monitor.py
)
