@echo off
setlocal
powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0prepare-offline.ps1" %*
exit /b %ERRORLEVEL%
