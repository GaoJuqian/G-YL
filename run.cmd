@echo off
setlocal enabledelayedexpansion
:: G-YL unified Windows entry point
:: Usage: run.cmd <subsystem> <command> [args...]

set "ROOT=%~dp0"
set "SCRIPTS=%ROOT%scripts\windows"

if "%~1"=="" goto :help
if /I "%~1"=="help" goto :help
if /I "%~1"=="--help" goto :help
if /I "%~1"=="-h" goto :help

if /I "%~1"=="verdaccio" goto :verdaccio
if /I "%~1"=="pnpm" goto :pnpm

echo Unknown subsystem: %~1
echo Valid subsystems: verdaccio ^| pnpm
exit /b 1

:help
echo G-YL Unified Scripts (Windows)
echo.
echo Usage: run.cmd ^<subsystem^> ^<command^> [args...]
echo.
echo Subsystems:
echo   verdaccio    Verdaccio private npm registry
echo   pnpm         pnpm-airgap offline package management
echo.
echo Verdaccio commands:
echo   start                 Start Verdaccio registry
echo   stop                  Stop Verdaccio registry
echo   status                Check Verdaccio status
echo   export [dir]          Export migration archive
echo   import [archive]      Import migration archive
echo   npm ^<args...^>         npm proxy through Verdaccio
echo   prepare-offline       Install Verdaccio dependencies
echo.
echo pnpm-airgap commands:
echo   Help                  Show usage
echo   Wizard                Interactive wizard
echo   Login                 Login to Verdaccio
echo   Fetch ^<args...^>       Download packages from source registry
echo   Publish ^<args...^>     Publish offline packages to Verdaccio
echo   State ^<args...^>       Export Verdaccio state
echo   Prune ^<args...^>       Clean stale Verdaccio versions
echo   Info ^<args...^>        View offline package info
echo   PublishTool           Publish pnpm-airgap tool itself
exit /b 0

:verdaccio
if "%~2"=="" (
    echo Usage: run.cmd verdaccio ^<command^>
    echo Commands: start ^| stop ^| status ^| export ^| import ^| npm ^| prepare-offline
    exit /b 1
)
set "SCRIPT=%SCRIPTS%\%~2.ps1"
if not exist "!SCRIPT!" (
    echo Unknown verdaccio command: %~2
    exit /b 1
)
powershell -NoProfile -ExecutionPolicy Bypass -File "!SCRIPT!" %3 %4 %5 %6 %7 %8 %9
exit /b %ERRORLEVEL%

:pnpm
powershell -NoProfile -ExecutionPolicy Bypass -File "%SCRIPTS%\pnpm-airgap.ps1" %2 %3 %4 %5 %6 %7 %8 %9
exit /b %ERRORLEVEL%
