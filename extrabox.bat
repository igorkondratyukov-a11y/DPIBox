@echo off
setlocal EnableDelayedExpansion
cd /d "%~dp0"
set "LINK=%APPDATA%\Microsoft\Windows\Start Menu\Programs\Startup\extrabox.bat"
if "%~1"=="run" goto run
:menu
set /p CUR=<extrabox-current.txt
echo.
echo Strategy: %CUR%   Proxy: SOCKS5 127.0.0.1:1080
echo 1) Run  2) Auto test  3) Autostart  4) Remove autostart  0) Exit
set "C="
set /p "C=> "
if "%C%"=="1" goto run
if "%C%"=="2" call :test
if "%C%"=="3" >"%LINK%" echo @start "extrabox" /min "%~f0" run
if "%C%"=="4" del "%LINK%" 2>nul
if "%C%"=="0" exit /b
goto menu

:run
set /p CUR=<extrabox-current.txt
call :line %CUR%
bin\windows-x86_64\ciadpi.exe -i 127.0.0.1 -p 1080 -H lists\general.txt !ARGS!
pause
exit /b

:line
set I=0
for /f "usebackq delims=" %%a in ("extrabox-strategies.txt") do (set /a I+=1& if !I!==%1 set "ARGS=%%a")
exit /b

:test
set BEST=0
set "PICK="
set K=0
for /f "usebackq delims=" %%s in ("extrabox-strategies.txt") do (
  set /a K+=1
  start "extrabox-test" /b bin\windows-x86_64\ciadpi.exe -i 127.0.0.1 -p 1081 -H lists\general.txt %%s >nul 2>&1
  timeout /t 1 >nul
  set N=0
  for %%u in (https://www.youtube.com https://discord.com https://i.ytimg.com/generate_204) do curl.exe -s -o nul -m 8 -r 0-65535 --socks5-hostname 127.0.0.1:1081 %%u && set /a N+=1
  taskkill /f /im ciadpi.exe >nul 2>&1
  echo !K! [%%s]: !N!/3
  if !N! gtr !BEST! (set BEST=!N!& set PICK=!K!)
)
if defined PICK (>extrabox-current.txt echo !PICK!& echo Selected !PICK!) else echo Nothing worked
exit /b
