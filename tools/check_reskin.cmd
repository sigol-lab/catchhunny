@echo off
setlocal DisableDelayedExpansion
chcp 65001 >nul
if "%~1"=="" (
    echo Drag the edited GLB onto this file. Keep its original filename.
    pause
    exit /b 2
)
if exist "%~dp0..\runtime\python.exe" (
    "%~dp0..\runtime\python.exe" -I -B -X utf8 "%~dp0check_reskin.py" "%~f1"
) else (
    python -I -B -X utf8 "%~dp0check_reskin.py" "%~f1"
)
set "rc=%errorlevel%"
pause
exit /b %rc%
