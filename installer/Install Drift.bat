@echo off
title Drift Installer
powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0Install-Drift.ps1" %*
echo.
pause
