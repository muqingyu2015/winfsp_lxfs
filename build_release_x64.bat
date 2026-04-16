@echo off
setlocal EnableDelayedExpansion

rem Generic command-line build: no full VS2017 required.
rem Install one of:
rem   - Visual Studio 2019/2022 (Desktop C++)
rem   - "Build Tools for Visual Studio" with MSVC + MSBuild
rem
rem Usage:
rem   build_release_x64.bat
rem   build_release_x64.bat v143
rem   build_release_x64.bat v142 "C:\Program Files\WinFsp"
rem Arg1: optional PlatformToolset (v141 / v142 / v143). If omitted, inferred from MSBuild path.
rem Arg2: optional WinFspInstallDir (only used if Arg1 is toolset; if Arg1 omitted and you need WinFsp path, use env WINFSP_DIR)

set SCRIPT_DIR=%~dp0
pushd "%SCRIPT_DIR%"

set PROJECT=winfsp_lxfs.vcxproj
set CONFIG=Release
set PLATFORM=x64
if not defined JAVA_HOME set "JAVA_HOME=D:\cursor\lxdb\mount.lxfs\mount.win\jdk"
if not exist "%JAVA_HOME%\include\jni.h" set "JAVA_HOME=D:\cursor\lxdb\mount.lxfs\mount.win\jdk"
echo [INFO] JAVA_HOME: %JAVA_HOME%

set "USER_TOOLSET="
if /i "%~1"=="v141" set "USER_TOOLSET=v141"
if /i "%~1"=="v142" set "USER_TOOLSET=v142"
if /i "%~1"=="v143" set "USER_TOOLSET=v143"
set "ARG_WINFSP="
if defined USER_TOOLSET (
  set "ARG_WINFSP=%~2"
) else (
  set "ARG_WINFSP=%~1"
)
if defined USER_TOOLSET if "%ARG_WINFSP%"=="" if defined WINFSP_DIR set "ARG_WINFSP=%WINFSP_DIR%"

set "MSBUILD_EXE="

for %%E in (Community Professional Enterprise BuildTools) do (
  if not defined MSBUILD_EXE if exist "C:\Program Files\Microsoft Visual Studio\2022\%%E\MSBuild\Current\Bin\MSBuild.exe" set "MSBUILD_EXE=C:\Program Files\Microsoft Visual Studio\2022\%%E\MSBuild\Current\Bin\MSBuild.exe"
)
for %%E in (Community Professional Enterprise BuildTools) do (
  if not defined MSBUILD_EXE if exist "%ProgramFiles(x86)%\Microsoft Visual Studio\2019\%%E\MSBuild\Current\Bin\MSBuild.exe" set "MSBUILD_EXE=%ProgramFiles(x86)%\Microsoft Visual Studio\2019\%%E\MSBuild\Current\Bin\MSBuild.exe"
)
for %%E in (Community Professional Enterprise BuildTools) do (
  if not defined MSBUILD_EXE if exist "%ProgramFiles(x86)%\Microsoft Visual Studio\2017\%%E\MSBuild\15.0\Bin\MSBuild.exe" set "MSBUILD_EXE=%ProgramFiles(x86)%\Microsoft Visual Studio\2017\%%E\MSBuild\15.0\Bin\MSBuild.exe"
)

if not defined MSBUILD_EXE (
  for /f "delims=" %%i in ('where msbuild 2^>nul') do (
    set "MSBUILD_EXE=%%i"
    goto :found_msbuild
  )
)

:found_msbuild
if not defined MSBUILD_EXE (
  echo [ERROR] MSBuild not found.
  echo Install "Build Tools for Visual Studio" or VS 2017/2019/2022 with "Desktop development with C++".
  popd
  exit /b 1
)

set "TOOLSET=%USER_TOOLSET%"
if not defined TOOLSET (
  echo %MSBUILD_EXE% | findstr /i "\\2017\\" >nul && set "TOOLSET=v141"
)
if not defined TOOLSET (
  echo %MSBUILD_EXE% | findstr /i "\\2019\\" >nul && set "TOOLSET=v142"
)
if not defined TOOLSET (
  echo %MSBUILD_EXE% | findstr /i "\\2022\\" >nul && set "TOOLSET=v143"
)
if not defined TOOLSET set "TOOLSET=v142"

echo [INFO] MSBuild: %MSBUILD_EXE%
echo [INFO] PlatformToolset: %TOOLSET%
echo [INFO] SourceDir: %SCRIPT_DIR%src\
echo [INFO] Building %PROJECT% ^(%CONFIG%^|%PLATFORM%^)...

set "WINFPROP="
if not "!ARG_WINFSP!"=="" set "WINFPROP=/p:WinFspInstallDir=\"!ARG_WINFSP!\""

"%MSBUILD_EXE%" "%PROJECT%" /m /v:m /t:Build /p:Configuration=%CONFIG% /p:Platform=%PLATFORM% /p:PlatformToolset=%TOOLSET% !WINFPROP!

set ERR=%ERRORLEVEL%
if not "%ERR%"=="0" (
  echo [ERROR] Build failed. ExitCode=%ERR%
  popd
  exit /b %ERR%
)

echo [OK] Build succeeded.
echo [OK] Output: %SCRIPT_DIR%bin\%PLATFORM%\%CONFIG%\lxfs.exe
popd
exit /b 0

