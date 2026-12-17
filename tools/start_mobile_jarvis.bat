@echo off
cd /d D:\downpour-godot
if exist "C:\Users\arnos\AppData\Local\Python\bin\python.exe" (
    "C:\Users\arnos\AppData\Local\Python\bin\python.exe" tools\mobile_jarvis_server.py
) else (
    python tools\mobile_jarvis_server.py
)
pause
