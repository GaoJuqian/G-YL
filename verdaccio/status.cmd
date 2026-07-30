@echo off
setlocal
set "ROOT=%~dp0.."
powershell -NoProfile -ExecutionPolicy Bypass -File "%ROOT%\scripts\windows\status.ps1" %*
exit /b %ERRORLEVEL%
