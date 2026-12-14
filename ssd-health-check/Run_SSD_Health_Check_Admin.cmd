@echo off
setlocal
title Windows 11 SSD Health Check & Online Scan

echo ==========================================================
echo        Windows 11 SSD Health Check ^& Online Scan
echo ==========================================================
echo.

:: Check for Administrator elevation
net session >nul 2>&1
if %errorlevel% neq 0 (
    echo [i] Administrator privileges required. Elevating via UAC...
    powershell.exe -Command "Start-Process cmd -ArgumentList '/c \"\"%~dpnx0\"\"' -Verb RunAs"
    exit /b
)

:: Running elevated
cd /d "%~dp0"
echo [*] Running SSD health diagnostic and online NTFS scan...
echo.
powershell.exe -NoProfile -ExecutionPolicy Bypass -File ".\Check-SSDHealth.ps1" -RunChkdsk

echo.
echo ==========================================================
echo Process finished. Press any key to exit this window.
echo ==========================================================
pause >nul
