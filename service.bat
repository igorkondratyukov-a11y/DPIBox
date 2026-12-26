@echo off
setlocal EnableDelayedExpansion
net session >nul 2>&1 || (powershell -NoProfile -Command "Start-Process -Verb RunAs -FilePath '%~f0'" & exit /b)
cd /d "%~dp0"
:menu
set /p CUR=<current.txt
echo.
echo Strategy: %CUR%
echo 1) Install autostart  2) Remove  3) Choose alt  4) Auto test  5) Add site  6) extrabox  7) Settings  8) Emergency  9) Reset  0) Exit
set "C="
set /p "C=> "
if "%C%"=="1" call :install
if "%C%"=="2" (schtasks /end /tn dpibox & schtasks /delete /tn dpibox /f & taskkill /f /im winws2.exe)
if "%C%"=="3" call :choose
if "%C%"=="4" (set "PAT=alt*" & call :autotest)
if "%C%"=="5" call :add
if "%C%"=="6" call extrabox.bat
if "%C%"=="7" (notepad settings.conf & call :restart)
if "%C%"=="8" (set "PAT=emergency*" & call :autotest)
if "%C%"=="9" call :reset
if "%C%"=="0" exit /b
goto menu

:choose
set "A="
set /p "A=1..11 or name: "
if not exist "strategies\%A%.txt" set "A=alt%A%"
if not exist "strategies\%A%.txt" (echo No such alt & exit /b)
>current.txt echo %A%
call :restart
exit /b

:add
set "D="
set /p "D=domain: "
if defined D >>lists\general.txt echo %D%
call :restart
exit /b

:restart
schtasks /query /tn dpibox >nul 2>&1 || exit /b
schtasks /end /tn dpibox >nul 2>&1
taskkill /f /im winws2.exe >nul 2>&1
schtasks /run /tn dpibox
exit /b

:autotest
set DBX_TEST=1
schtasks /end /tn dpibox >nul 2>&1
taskkill /f /im winws2.exe >nul 2>&1
timeout /t 2 >nul
call :check
set BEST=!N!
set "PICK="
echo without bypass: !N!/3
for %%f in (strategies\%PAT%.txt) do (
  start "dpibox-test" /min cmd /c general.bat %%~nf
  timeout /t 3 >nul
  call :check
  taskkill /f /im winws2.exe >nul 2>&1
  echo %%~nf: !N!/3
  if !N! gtr !BEST! (set BEST=!N!& set "PICK=%%~nf")
)
if defined PICK (>current.txt echo !PICK!& echo Selected !PICK!) else echo No strategy was better than no bypass
set "DBX_TEST="
call :restart
exit /b

:check
set N=0
for %%u in (https://www.youtube.com https://discord.com https://i.ytimg.com/generate_204) do curl.exe -s -o nul -m 8 -r 0-65535 %%u && set /a N+=1
exit /b

:install
schtasks /create /tn dpibox /tr "\"%~dp0general.bat\"" /sc onstart /ru SYSTEM /f || exit /b
rem default task settings stop it after 72 hours and on battery
powershell -NoProfile -Command "Set-ScheduledTask -TaskName dpibox -Settings (New-ScheduledTaskSettingsSet -ExecutionTimeLimit 0 -AllowStartIfOnBatteries -DontStopIfGoingOnBatteries)" >nul
schtasks /run /tn dpibox
exit /b

:reset
schtasks /end /tn dpibox >nul 2>&1
taskkill /f /im winws2.exe >nul 2>&1
taskkill /f /im ciadpi.exe >nul 2>&1
netsh advfirewall firewall delete rule name=dpibox-quic >nul 2>&1
echo All stopped. Use 2 to remove autostart.
exit /b
