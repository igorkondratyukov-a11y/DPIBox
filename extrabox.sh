#!/bin/bash
# ./extrabox.sh [run|test|autostart|remove]   (root is not needed)
cd "$(dirname "$(readlink -f "$0")")" || exit 1
case $(uname -m) in x86_64) A=x86_64;; aarch64) A=arm64;; *) echo "Unsupported CPU"; exit 1;; esac
BIN=bin/linux-$A/ciadpi
DESK="$HOME/.config/autostart/extrabox.desktop"
line() { sed -n "${1}p" extrabox-strategies.txt | tr -d '\r'; }
start() { "$BIN" -i 127.0.0.1 -p "$2" -H lists/general.txt $(line "$1"); }
case ${1:-run} in
  run) echo "SOCKS5 proxy 127.0.0.1:1080, strategy $(cat extrabox-current.txt). Ctrl+C to stop."
       start "$(cat extrabox-current.txt)" 1080;;
  test)
    command -v curl >/dev/null || { echo "Install curl"; exit 1; }
    best=0; bestms=999999; pick=; p=
    trap 'kill $p 2>/dev/null; exit' INT TERM
    for i in $(seq "$(grep -c . extrabox-strategies.txt)"); do
      start "$i" 1081 >/dev/null 2>&1 & p=$!; sleep 1
      kill -0 $p 2>/dev/null || { echo "$i: did not start (port 1081 busy?)"; continue; }
      n=0; ms=0
      for u in https://www.youtube.com https://discord.com https://i.ytimg.com/generate_204; do
        if t=$(LC_ALL=C curl -s -o /dev/null -m 8 -r 0-65535 --socks5-hostname 127.0.0.1:1081 -w '%{time_total}' "$u")
        then n=$((n+1)); else t=8.000; fi
        ms=$((ms + 10#${t%.*} * 1000 + 10#$(printf '%.3s' "${t#*.}000")))
      done
      kill $p; wait $p 2>/dev/null
      echo "$i [$(line $i)]: $n/3, $ms ms"
      if (( n > best || (n > 0 && n == best && ms < bestms) )); then best=$n; bestms=$ms; pick=$i; fi
    done
    [ -n "$pick" ] && { echo "$pick" > extrabox-current.txt; echo "Selected $pick"; } || echo "Nothing worked";;
  autostart) mkdir -p "${DESK%/*}"
    printf '[Desktop Entry]\nType=Application\nName=extrabox\nExec="%s/extrabox.sh" run\n' "$PWD" > "$DESK"
    echo "Added $DESK. Without a desktop environment add 'extrabox.sh run' to your WM startup.";;
  remove) rm -f "$DESK"; echo Removed;;
  *) echo "Usage: $0 [run|test|autostart|remove]";;
esac
