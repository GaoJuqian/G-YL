@echo off
setlocal
set "ROOT=%~dp0"
powershell -NoProfile -ExecutionPolicy Bypass -File "%ROOT%scripts\prepare-offline.ps1" %*
exit /b %ERRORLEVEL%
