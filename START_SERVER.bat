@echo off
title Secure Gate Backend Server
color 0b
echo ===================================================
echo           SECURE GATE - BACKEND SERVER
echo ===================================================
echo.
echo Starting Python backend...
echo Network URL: http://192.168.1.43:5000
echo Local URL:   http://127.0.0.1:5000
echo.
echo NOTE: Keep this window OPEN while testing the app on your phone.
echo To stop the server, just close this window or press Ctrl+C.
echo ===================================================
echo.

cd /d "%~dp0"
python app.py
pause
