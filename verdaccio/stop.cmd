@echo off
setlocal
set "ROOT=%~dp0.."
powershell -NoProfile -ExecutionPolicy Bypass -File "%ROOT%\scripts\windows\stop.ps1" %*
exit /b %ERRORLEVEL%
