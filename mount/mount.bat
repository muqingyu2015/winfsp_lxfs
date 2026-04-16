@echo off
setlocal EnableDelayedExpansion

cd /d "%~dp0"
set "ROOT=%~dp0"
set "TRACE_LOG=%ROOT%logs\mount_trace.log"
set "TRACE_ON=0"
if /i "%LXFS_TRACE%"=="1" set "TRACE_ON=1"

rem ---------- bootstrap for Java Runtime.exec(..., new String[]{}, ...) ----------
rem WinMount clears environment; rebuild minimal Windows vars so external tools and WinFsp discovery work.
if not defined SystemRoot set "SystemRoot=C:\Windows"
if not defined windir set "windir=%SystemRoot%"
if not defined ComSpec set "ComSpec=%SystemRoot%\System32\cmd.exe"
if not defined ProgramFiles set "ProgramFiles=C:\Program Files"
if not defined ProgramFiles(x86) set "ProgramFiles(x86)=C:\Program Files (x86)"
set "PATH=%SystemRoot%\System32;%SystemRoot%;%SystemRoot%\System32\Wbem;%PATH%"

rem ---------- JDK ----------
set "JAVA_HOME=%ROOT%jdk"
if not exist "%JAVA_HOME%\bin\java.exe" (
  for %%I in ("%ROOT%..\mount.lxfs\mount.win\jdk") do set "JAVA_HOME=%%~fI"
)
if not exist "%JAVA_HOME%\bin\java.exe" (
  echo [ERROR] JDK not found.
  echo         Tried:  %ROOT%jdk
  echo         Tried:  %ROOT%..\mount.lxfs\mount.win\jdk
  echo         Run sync_from_mount_lxfs.bat or copy a JDK into %ROOT%jdk
  exit /b 1
)

rem ---------- lxfs.exe (WinFsp build; same folder name as Dokan mount.win\lxfs\) ----------
set "LXFS_EXE=%ROOT%lxfs\lxfs.exe"
if not exist "%LXFS_EXE%" (
  echo [ERROR] Missing: %LXFS_EXE%
  echo         Copy lxfs.exe from cpp_project\winfsp_lxfs\bin\x64\Release\
  exit /b 1
)

rem ---------- WinFsp (winfsp-x64.dll; without it: exit -1073741515 / 0xC0000135) ----------
if defined WINFSP_BIN if not exist "!WINFSP_BIN!\winfsp-x64.dll" set "WINFSP_BIN="
if not defined WINFSP_BIN if exist "%ProgramFiles%\WinFsp\bin\winfsp-x64.dll" set "WINFSP_BIN=%ProgramFiles%\WinFsp\bin"
if not defined WINFSP_BIN if exist "%ProgramFiles(x86)%\WinFsp\bin\winfsp-x64.dll" set "WINFSP_BIN=%ProgramFiles(x86)%\WinFsp\bin"
if not defined WINFSP_BIN (
  echo [ERROR] winfsp-x64.dll not found.
  echo         Install WinFsp: https://winfsp.dev/rel/
  echo         Expected: "%ProgramFiles%\WinFsp\bin\winfsp-x64.dll"
  echo         If WinFsp is installed elsewhere, set WINFSP_BIN to that \bin folder, then run this script again.
  exit /b 1
)

rem ---------- dirs ----------
if not exist "%ROOT%pid" mkdir "%ROOT%pid" 2>nul
if not exist "%ROOT%logs" mkdir "%ROOT%logs" 2>nul
if not exist "%ROOT%jars" mkdir "%ROOT%jars" 2>nul

rem ---------- CLASSPATH: directory of jars (short form; expanded inside lxfs.exe / libhdfs JNI) ----------
rem Use forward slashes + "/*" so jni_helper.c wildcard_expandPath matches (backslash-* is NOT expanded).
rem Avoids Windows env size limits when listing hundreds of jars with semicolon paths.
rem JARs must live directly under %ROOT%jars\ (not only in jars\lib\).
set "HAS_JAR=0"
set "JAR_DIR=%ROOT%jars"
if exist "%JAR_DIR%\*.jar" set "HAS_JAR=1"
if "!HAS_JAR!"=="0" (
  for %%I in ("%ROOT%..\mount.lxfs\mount.win\jars") do set "JAR_DIR=%%~fI"
  if exist "!JAR_DIR!\*.jar" set "HAS_JAR=1"
)
if "!HAS_JAR!"=="0" (
  echo [ERROR] No *.jar under %ROOT%jars ^(or mirror ..\mount.lxfs\mount.win\jars^).
  echo         Copy all .jar files into mount.winfsp_lxfs\jars\ next to mount.bat ^(flat folder^).
  echo         Run sync_from_mount_lxfs.bat or copy from mount.lxfs\mount.win\jars
  exit /b 1
)
set "JAR_FWD=!JAR_DIR:\=/!"
set "CLASSPATH=!JAR_FWD!/*"

set "HADOOP_HOME=%ROOT%hadoop"
if not exist "%HADOOP_HOME%\bin" (
  for %%I in ("%ROOT%..\mount.lxfs\mount.win\hadoop") do set "HADOOP_HOME=%%~fI"
)
set "PATH=%WINFSP_BIN%;%JAVA_HOME%\bin\server;%JAVA_HOME%\bin;%JAVA_HOME%\lib;%JAVA_HOME%\lib\server;%JAVA_HOME%\lib;%ROOT%lxfs;%PATH%"

if "%~1"=="" (
  echo Usage: %~nx0 ^<namenode_host^> ^<drive_letter^>
  echo Example: %~nx0 192.168.1.10 Z
  exit /b 1
)
if "%~2"=="" (
  echo Usage: %~nx0 %1 ^<drive_letter^>
  exit /b 1
)

rem Drive: accept m or m:; MNT is always "X:" for WinFsp; pid files always pid\X (no colon)
set "RAW=%~2"
set "DRV=%RAW%"
if /i "%DRV:~-1%"==":" set "DRV=%DRV:~0,-1%"
set "MNT=%DRV%"
if "%MNT:~1,1%"=="" set "MNT=%MNT%:"

set "LXFS_PID_FILE=%ROOT%pid\%DRV%"
set "LXFS_JAVA_PID_FILE=%ROOT%pid\java_%DRV%"

set lxfs_nn_client_cache=true
set lxfs_use_hostname=true
set lxfs_client_debug=false
set lxfs_client_mount=true
set "LXDB_LXFS_LOCAL_MOUNT_PATH=%MNT%\"
set HADOOP_USER_NAME=lxdb
set "LIBHDFS_OPTS=-Dxxx1=xxx1 -Dlog4j.configuration=file:%ROOT%conf\log4j2.xml -Dlxfs.loghome=%ROOT%logs -Dlog4j.debug -Dxxx2=xxx2"

if "%TRACE_ON%"=="1" >>"%TRACE_LOG%" echo [%date% %time%] mount.bat begin nn=%~1 drive_raw=%~2 cwd=%cd%

if exist "%LXFS_PID_FILE%" del /f /q "%LXFS_PID_FILE%" 2>nul

rem Release stale mount point before new mount (covers network/subst/winfsp leftovers).
net use %MNT% /delete /y >nul 2>&1
subst %MNT% /d >nul 2>&1
mountvol %MNT%\ /D >nul 2>&1

rem ---------- GUI race safety ----------
rem Java may fail to kill old lxfs due to async umount timing.
rem Before a new mount, best-effort kill stale process from pid file.
if exist "%LXFS_PID_FILE%" (
  for /f "usebackq delims=" %%P in ("%LXFS_PID_FILE%") do (
    if not "%%~P"=="" (
      taskkill /PID %%~P /F >nul 2>&1
    )
  )
)
if exist "%LXFS_JAVA_PID_FILE%" del /f /q "%LXFS_JAVA_PID_FILE%" 2>nul

rem Optional broad cleanup for stubborn stale process (single-client usage).
if /i not "%LXFS_SKIP_IMAGE_KILL%"=="1" (
  taskkill /IM lxfs.exe /F >nul 2>&1
)

echo [INFO] JAVA_HOME=%JAVA_HOME%
echo [INFO] HADOOP_HOME=%HADOOP_HOME%
echo [INFO] Mount hdfs://%~1:1212/ on %MNT%
echo [INFO] Log dir: %ROOT%logs
echo.

rem GUI compatibility: run without -f so cmd /c can return immediately.
rem To force foreground debugging, set LXFS_FOREGROUND=1 before running.
if /i "%LXFS_FOREGROUND%"=="1" (
  "%LXFS_EXE%" hdfs://%~1:1212/ %MNT% -o volname=%~1 -s -f -o daemon_timeout=86400
) else (
  "%LXFS_EXE%" hdfs://%~1:1212/ %MNT% -o volname=%~1 -s -o daemon_timeout=86400
)
set RC=%ERRORLEVEL%
if not "%RC%"=="0" (
  if "%TRACE_ON%"=="1" >>"%TRACE_LOG%" echo [%date% %time%] first launch rc=%RC%, retry after cleanup
  timeout /t 2 /nobreak >nul
  taskkill /IM lxfs.exe /F >nul 2>&1
  timeout /t 1 /nobreak >nul
  if /i "%LXFS_FOREGROUND%"=="1" (
    "%LXFS_EXE%" hdfs://%~1:1212/ %MNT% -o volname=%~1 -s -f -o daemon_timeout=86400
  ) else (
    "%LXFS_EXE%" hdfs://%~1:1212/ %MNT% -o volname=%~1 -s -o daemon_timeout=86400
  )
  set RC=%ERRORLEVEL%
)

rem IMPORTANT:
rem Do not overwrite LXFS_PID_FILE here. lxfs.exe appends its own PID and monitors this file.
rem If we rewrite it with another PID, running lxfs exits with "umount pid change ...".
if exist "%LXFS_PID_FILE%" (
  if "%TRACE_ON%"=="1" >>"%TRACE_LOG%" echo [%date% %time%] pid file exists after mount: %LXFS_PID_FILE%
) else (
  if "%TRACE_ON%"=="1" >>"%TRACE_LOG%" echo [%date% %time%] pid file missing after mount: %LXFS_PID_FILE%
)

if "%TRACE_ON%"=="1" >>"%TRACE_LOG%" echo [%date% %time%] mount.bat end rc=%RC% pid_file=%LXFS_PID_FILE% drive=%MNT%
echo.
echo [mount] lxfs.exe exited, code=%RC%
exit /b %RC%
