@echo off
setlocal EnableDelayedExpansion

set CL_HOME_DIR=%~dp0

@set classpath=!classpath!;%CL_HOME_DIR%\jars\*
start "" "%CL_HOME_DIR%\jdk\bin\javaw" -cp "%classpath%" cn.lucene.plugins.lxfs.win.WinMount %CL_HOME_DIR% 

endlocal


