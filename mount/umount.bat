@echo off
setlocal EnableDelayedExpansion

cd /d "%~dp0"
set "ROOT=%~dp0"

rem Bootstrap for Java Runtime.exec(..., new String[]{}, ...): env may be empty.
if not defined SystemRoot set "SystemRoot=C:\Windows"
if not defined windir set "windir=%SystemRoot%"
if not defined ProgramFiles set "ProgramFiles=C:\Program Files"
if not defined ProgramFiles(x86) set "ProgramFiles(x86)=C:\Program Files (x86)"
set "PATH=%SystemRoot%\System32;%SystemRoot%;%SystemRoot%\System32\Wbem;%PATH%"

set "WINFSP_BIN="
if exist "%ProgramFiles%\WinFsp\bin\winfsp-x64.dll" set "WINFSP_BIN=%ProgramFiles%\WinFsp\bin"
if not defined WINFSP_BIN if exist "%ProgramFiles(x86)%\WinFsp\bin\winfsp-x64.dll" set "WINFSP_BIN=%ProgramFiles(x86)%\WinFsp\bin"
if defined WINFSP_BIN set "PATH=%WINFSP_BIN%;%ROOT%lxfs;%PATH%"

rem ---------- Args: umount.bat ^<drive^>   OR   umount.bat ^<nn_host^> ^<drive^> (host ignored) ----------
set "RAW="
if not "%~2"=="" (
  set "RAW=%~2"
) else if not "%~1"=="" (
  set "RAW=%~1"
) else (
  echo Usage: %~nx0 ^<drive_letter^>
  echo        %~nx0 ^<namenode_host^> ^<drive_letter^>   ^(host ignored; same as old lxfs script^)
  echo Example: %~nx0 m     or     %~nx0 nn.group1.luxindb.com m
  exit /b 1
)

set "DRV=%RAW%"
if /i "!DRV:~-1!"==":" set "DRV=!DRV:~0,-1!"
set "MNT=%DRV%"
if "%MNT:~1,1%"=="" set "MNT=%MNT%:"

set "PIDFILE=%ROOT%pid\!DRV!"
set "JAVA_PIDFILE=%ROOT%pid\java_!DRV!"

rem Try real unmount first to avoid "mount point in use" on next mount.
if exist "%ROOT%lxfs\lxfs.exe" (
  "%ROOT%lxfs\lxfs.exe" -u %MNT% >nul 2>&1
)
mountvol %MNT%\ /D >nul 2>&1
subst %MNT% /d >nul 2>&1
net use %MNT% /delete /y >nul 2>&1

rem Java GUI contract:
rem Keep pid file for ButtonUmountListener to read and taskkill.
echo [umount] prepared for Java-side unmount on %MNT% ^(pid kept: !PIDFILE!^)

rem Optional CLI force mode (manual use only):
rem   umount.bat <host> <drive> --force
rem or umount.bat <drive> --force
if /i "%~3"=="--force" (
  if exist "!PIDFILE!" del /f /q "!PIDFILE!" 2>nul
  if exist "!JAVA_PIDFILE!" del /f /q "!JAVA_PIDFILE!" 2>nul
  echo [umount] --force: pid markers cleared.
)

exit /b 0
