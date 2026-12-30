:: This file is executed when base image installation is completed (in tcg mode)

:: Delete the files of the crash dumps that 10_setup_finalize disabled
if exist c:\crash.dmp del /f /a c:\crash.dmp
if exist c:\pagefile.sys del /f /a c:\pagefile.sys

:: Wait until all ngen instances completed
:wait
timeout 5
tasklist /fi "imagename eq ngen.exe" 2>&1 | find ":" > nul
if "%ERRORLEVEL%"=="1" goto wait

timeout 60
shutdown /r /t 0
