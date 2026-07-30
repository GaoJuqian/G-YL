@echo off
setlocal
powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0pnpm-airgap.ps1" %*
exit /b %ERRORLEVEL%
