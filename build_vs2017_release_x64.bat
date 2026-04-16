@echo off
setlocal

echo [INFO] This script is VS2017-only.
echo [INFO] Redirecting to generic builder: build_release_x64.bat

set SCRIPT_DIR=%~dp0
if exist "%SCRIPT_DIR%build_release_x64.bat" (
  call "%SCRIPT_DIR%build_release_x64.bat" %*
  exit /b %ERRORLEVEL%
)

echo [ERROR] build_release_x64.bat not found.
exit /b 1
