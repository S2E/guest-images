:: This file is executed when base image installation is completed
:: and before the system is rebooted in TCG mode

cd /d %~dp0
copy snapshot.bat c:\s2e
copy wait_idle.ps1 c:\s2e
copy ngen.bat c:\s2e

echo ==^> Rename computer
cmd.exe /c "powershell.exe Rename-Computer -NewName S2E-GUEST -force"

echo ==^> Disabling Windows update
sc config Wuauserv start= disabled
sc config spupdsvc start= disabled

:: Build the global assembly cache so that it doesn't happen during
:: symbolic execution, which will severely degrade performance
:: to the point of making the system unusable.
c:\Windows\Microsoft.NET\Framework\v4.0.30319\ngen.exe executequeueditems
c:\Windows\Microsoft.NET\Framework\v2.0.50727\ngen.exe executequeueditems
c:\Windows\Microsoft.NET\Framework\v1.1.4322\ngen.exe executequeueditems

if exist "%SystemDrive%\Program Files (x86)" (
    C:\Windows\Microsoft.NET\Framework64\v4.0.30319\ngen.exe executequeueditems
)

:: Wait until all ngen instances completed
:wait
timeout 5
tasklist /fi "imagename eq ngen.exe" 2>&1 | find ":" > nul
if "%ERRORLEVEL%"=="1" goto wait

ver | find "10.0" > nul
if not %ERRORLEVEL% == 0 goto not10
echo ==^> Disabling maintenance work
PowerShell.exe -ExecutionPolicy Unrestricted -File disable_maintenance.ps1
call ngen.bat
:not10

echo ==^> Disabling crash dumps
:: This takes effect at the next boot. 20_tcg_reboot deletes the files.
ver | find "5.1" > nul
if %ERRORLEVEL% == 0 (
    reg add "HKLM\SYSTEM\CurrentControlSet\Control\CrashControl" /v CrashDumpEnabled /t REG_DWORD /d 3 /f
    reg add "HKLM\SYSTEM\CurrentControlSet\Control\Session Manager\Memory Management" /v PagingFiles /t REG_MULTI_SZ /d "" /f
) else (
    reg delete "HKLM\SYSTEM\CurrentControlSet\Control\CrashControl" /v DedicatedDumpFile /f
    reg delete "HKLM\SYSTEM\CurrentControlSet\Control\CrashControl" /v DumpFileSize /f
    reg delete "HKLM\SYSTEM\CurrentControlSet\Control\CrashControl" /v IgnorePagefileSize /f
)

timeout 60
shutdown /r /t 0
