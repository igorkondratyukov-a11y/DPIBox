dpibox 1.o1: zapret2 v1.0.9

Windows x64: запустите service.bat -> 4 (автотест) -> 1 (автозапуск).
Linux (x86_64/arm64, nftables, curl; systemd, OpenRC, runit, dinit, SysVinit): sudo ./service.sh, те же пункты.
Разовый запуск: general.bat / general.sh, варианты в папке alts.

lists/general.txt  - сайты для обхода
lists/exclude.txt  - сайты, которые не трогать
strategies/*.txt   - настройки альтов

Перед запуском отключите другие обходы (zapret, GoodbyeDPI) и VPN.
Антивирус может ругаться на WinDivert.

## Сторонние компоненты
- zapret2 v1.0.9 (bol-van)
- WinDivert, Cygwin (в составе релиза zapret2)

## Режимы
- dpibox (zapret2): основной, нужен root / администратор.
- extrabox (ByeDPI): локальный прокси SOCKS5 127.0.0.1:1080, root не нужен. Пункт меню extrabox или extrabox.sh / extrabox.bat.
Одновременно оба режима не включайте.

## Про dpibox/extrabox
- dpibox - режим/движок обхода DPI созданный мной на основе zapret2
- extrabox - тоже что и dpibox но на основе ByeDPI и больше похож на прокси, коим и является
