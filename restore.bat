@echo off
chcp 65001 >nul
powershell.exe -NoProfile -ExecutionPolicy Bypass -File "%~dp0revert_patches.ps1" %*
set "EXITCODE=%ERRORLEVEL%"
if not "%EXITCODE%"=="0" (
  echo.
  echo Failed, exit code %EXITCODE%. Closing in 3 seconds...
  timeout /t 3 /nobreak >nul
)
exit /b %EXITCODE%