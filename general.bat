@echo off
setlocal EnableDelayedExpansion
net session >nul 2>&1 || (powershell -NoProfile -Command "Start-Process -Verb RunAs -FilePath '%~f0' -ArgumentList '%1 '" & exit /b)
cd /d "%~dp0"
set "ALT=%~1"
if not defined ALT set /p ALT=<current.txt
if not exist "strategies\%ALT%.txt" (echo No strategy %ALT% & pause & exit /b 1)
for /f "usebackq tokens=1,2 delims==" %%a in ("settings.conf") do set "%%a=%%b"
if defined DBX_TEST set LOG=off
netsh advfirewall firewall delete rule name=dpibox-quic >nul 2>&1
if "%QUIC%"=="block" netsh advfirewall firewall add rule name=dpibox-quic dir=out action=block protocol=UDP remoteport=443 >nul
set "L=--hostlist=lists/general.txt --hostlist-exclude=lists/exclude.txt"
set "TLS=--filter-tcp=443 --filter-l7=tls"
set "UQ=--filter-udp=443 --filter-l7=quic"
set "BL="
if "%BLOCK_ADS%"=="on" set "BL=!BL! --hostlist=lists/block/ads.txt"
if "%BLOCK_TRACKERS%"=="on" set "BL=!BL! --hostlist=lists/block/trackers.txt"
if "%BLOCK_TELEMETRY%"=="on" set "BL=!BL! --hostlist=lists/block/telemetry.txt"
set "ARGS=--wf-tcp-out=443 --wf-udp-out=443,19294-19344,50000-50100 --lua-init=@lua/zapret-lib.lua --lua-init=@lua/zapret-antidpi.lua --lua-init=@lua/dbx.lua"
if defined BL set "ARGS=!ARGS! !TLS! !BL! --hostlist-exclude=lists/allow.txt --payload=tls_client_hello --lua-desync=dbx_log:tag=BLOCKED --lua-desync=drop --new !UQ! !BL! --hostlist-exclude=lists/allow.txt --payload=quic_initial --lua-desync=dbx_log:tag=BLOCKED --lua-desync=drop --new"
set "ARGS=!ARGS! !TLS! !L! --out-range=-d10 --payload=tls_client_hello"
if "%LOG%"=="on" set "ARGS=!ARGS! --lua-desync=dbx_log:tag=BYPASS"
for /f "usebackq delims=" %%a in ("strategies\%ALT%.txt") do set "ARGS=!ARGS! %%a"
set "ARGS=!ARGS! --new !UQ! !L! --payload=quic_initial --lua-desync=fake:blob=fake_default_quic:repeats=6"
set "ARGS=!ARGS! --new --filter-udp=19294-19344,50000-50100 --filter-l7=discord,stun --payload=discord_ip_discovery,stun --lua-desync=fake:blob=0x00000000000000000000000000000000:repeats=6"
if "%LOG%"=="on" set "ARGS=!ARGS! --new !TLS! --payload=tls_client_hello --lua-desync=dbx_log:tag=DIRECT --new !UQ! --payload=quic_initial --lua-desync=dbx_log:tag=DIRECT"
echo Running %ALT%. Close this window to stop.
bin\windows-x86_64\winws2.exe !ARGS!
if errorlevel 1 if not defined DBX_TEST pause
