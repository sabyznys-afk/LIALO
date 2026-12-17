@echo off
chcp 65001 >nul
cd /d D:\downpour-godot
python tools\gemma_autonomous_agent.py --chat
pause
