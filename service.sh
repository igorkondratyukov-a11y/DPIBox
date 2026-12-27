#!/bin/bash
cd "$(dirname "$(readlink -f "$0")")" || exit 1
[ "$(id -u)" = 0 ] || exec sudo "$0" "$@"
DIR=$PWD
. ./deps.sh; deps || exit 1

if [ -d /run/systemd/system ]; then INIT=systemd
elif [ -d /run/openrc ]; then INIT=openrc
elif [ -d /run/runit ] || pgrep -x runsvdir >/dev/null; then INIT=runit
elif command -v dinitctl >/dev/null; then INIT=dinit
elif [ -d /etc/init.d ]; then INIT=sysv
else INIT=unknown; fi

RUNDIR=/var/service
for d in /var/service /etc/service /run/runit/service /service; do [ -d $d ] && { RUNDIR=$d; break; }; done

svc() { # start|stop|status
  case $INIT in
    systemd) if [ $1 = status ]; then systemctl is-active dpibox; else systemctl $1 dpibox; fi;;
    openrc)  rc-service dpibox $1;;
    runit)   case $1 in start) sv up $RUNDIR/dpibox;; stop) sv down $RUNDIR/dpibox;; *) sv status $RUNDIR/dpibox;; esac;;
    dinit)   dinitctl $1 dpibox;;
    sysv)    /etc/init.d/dpibox $1;;
    *) return 1;;
  esac
}
installed() {
  case $INIT in
    systemd) [ -f /etc/systemd/system/dpibox.service ];;
    openrc|sysv) [ -f /etc/init.d/dpibox ];;
    runit) [ -e $RUNDIR/dpibox ];;
    dinit) [ -f /etc/dinit.d/dpibox ];;
    *) false;;
  esac
}
install_svc() {
  case $INIT in
    systemd) printf '[Unit]\nAfter=network-online.target\nWants=network-online.target\n[Service]\nExecStart=/bin/bash "%s/general.sh"\nRestart=on-failure\n[Install]\nWantedBy=multi-user.target\n' "$DIR" > /etc/systemd/system/dpibox.service
      systemctl daemon-reload && systemctl enable --now dpibox;;
    openrc) printf '#!/sbin/openrc-run\ncommand="/bin/bash"\ncommand_args="\\"%s/general.sh\\""\ncommand_background=true\npidfile=/run/dpibox.pid\noutput_log=/var/log/dpibox.log\nerror_log=/var/log/dpibox.log\ndepend() { need net; }\n' "$DIR" > /etc/init.d/dpibox
      chmod +x /etc/init.d/dpibox; rc-update add dpibox default && rc-service dpibox start;;
    runit) mkdir -p /etc/sv/dpibox
      printf '#!/bin/sh\nexec /bin/bash "%s/general.sh" >>/var/log/dpibox.log 2>&1\n' "$DIR" > /etc/sv/dpibox/run
      chmod +x /etc/sv/dpibox/run; ln -sfn /etc/sv/dpibox $RUNDIR/dpibox
      echo "Enabled, starts within 5 seconds";;
    dinit) printf 'type = process\ncommand = /bin/bash "%s/general.sh"\nrestart = true\nlogfile = /var/log/dpibox.log\n' "$DIR" > /etc/dinit.d/dpibox
      dinitctl enable dpibox;;
    sysv) cat > /etc/init.d/dpibox <<INIT
#!/bin/sh
### BEGIN INIT INFO
# Provides: dpibox
# Required-Start: \$network
# Required-Stop: \$network
# Default-Start: 2 3 4 5
# Default-Stop: 0 1 6
### END INIT INFO
case \$1 in
  start) /bin/bash "$DIR/general.sh" >>/var/log/dpibox.log 2>&1 & echo \$! >/run/dpibox.pid;;
  stop) kill \$(cat /run/dpibox.pid);;
  restart) \$0 stop; sleep 1; \$0 start;;
  status) kill -0 \$(cat /run/dpibox.pid) && echo running || echo stopped;;
esac
INIT
      chmod +x /etc/init.d/dpibox
      if command -v update-rc.d >/dev/null; then update-rc.d dpibox defaults; else chkconfig --add dpibox; fi
      /etc/init.d/dpibox start;;
    *) echo "Unknown init. Add to your autostart: /bin/bash $DIR/general.sh";;
  esac
}
remove_svc() {
  installed || { echo "Not installed"; return; }
  svc stop
  case $INIT in
    systemd) systemctl disable dpibox; rm -f /etc/systemd/system/dpibox.service; systemctl daemon-reload;;
    openrc) rc-update del dpibox; rm -f /etc/init.d/dpibox;;
    runit) rm -f $RUNDIR/dpibox; rm -rf /etc/sv/dpibox;;
    dinit) dinitctl disable dpibox; rm -f /etc/dinit.d/dpibox;;
    sysv) command -v update-rc.d >/dev/null && update-rc.d -f dpibox remove; rm -f /etc/init.d/dpibox;;
  esac
}
restart() { installed && { svc stop; sleep 1; svc start; }; return 0; }
check() { # prints: sites_ok total_ms
  n=0; ms=0
  for u in https://www.youtube.com https://discord.com https://i.ytimg.com/generate_204; do
    if t=$(curl -s -o /dev/null -m 8 -r 0-65535 -w '%{time_total}' "$@" "$u"); then n=$((n+1)); else t=8; fi
    t=${t/,/.}; ms=$((ms + 10#${t%.*} * 1000 + 10#$(printf '%.3s' "${t#*.}000")))
  done; echo "$n $ms"; }
autotest() { # $1 = file pattern
  installed && svc stop >/dev/null 2>&1
  sleep 1
  read -r base _ <<<"$(check)"; best=$base; bestms=999999; pick=; p=
  echo "without bypass: $base/3"
  [ $base = 3 ] && echo "All sites already open (VPN on?). The test cannot compare strategies."
  trap 'kill $p 2>/dev/null; echo' INT
  for f in $(ls strategies/$1.txt | sort -V); do a=$(basename "$f" .txt)
    DBX_TEST=1 /bin/bash ./general.sh "$a" >engine.log 2>&1 & p=$!; sleep 2
    if ! kill -0 $p 2>/dev/null; then echo "$a: engine did not start:"; tail -n 15 engine.log; p=; break; fi
    read -r r ms <<<"$(check)"; kill $p 2>/dev/null; wait $p 2>/dev/null
    echo "$a: $r/3, $ms ms"
    if [ "$r" -gt "$best" ] || { [ -n "$pick" ] && [ "$r" = "$best" ] && [ "$ms" -lt "$bestms" ]; }; then best=$r; bestms=$ms; pick=$a; fi
  done
  trap - INT
  if [ -n "$pick" ]; then echo "$pick" > current.txt; echo "Selected $pick"
  else echo "No strategy was better than no bypass"; fi
  installed && svc start
}
dom() { local d=${1#*://}; d=${d%%/*}; d=${d%%:*}; echo "${d#www.}" | tr -d ' \r' | tr A-Z a-z; }
case $(uname -m) in x86_64) CIADPI=bin/linux-x86_64/ciadpi;; *) CIADPI=bin/linux-arm64/ciadpi;; esac
proxy() { "$CIADPI" -i 127.0.0.1 -p "$1" -H lists/general.txt -s 1+s; }
diag() {
  installed && svc stop >/dev/null 2>&1
  for h in www.youtube.com discord.com; do
    ip=$(getent ahostsv4 $h | awk 'NR==1{print $1}')
    [ -z "$ip" ] && { echo "$h: DNS fails -> change DNS / enable DoH"; continue; }
    out=$(curl -s -o /dev/null -m 8 -r 0-65535 -w '%{time_connect}' https://$h); rc=$?
    if [ $rc = 0 ]; then echo "$h ($ip): opens without bypass"
    elif [[ $out =~ ^0[.,]0+$ || -z $out ]]; then echo "$h ($ip): no TCP connection -> IP block or DNS spoofing, DPI bypass will not help"
    else echo "$h ($ip): TCP ok, TLS/data cut (curl $rc) -> DPI, try Auto test / Hybrid"; fi
  done
  installed && svc start
}
hybrid_test() {
  installed && svc stop >/dev/null 2>&1
  proxy 1081 >/dev/null 2>&1 & pp=$!; p=; sleep 1
  trap 'kill $p $pp 2>/dev/null' INT
  kill -0 $pp 2>/dev/null || { echo "Proxy did not start"; return; }
  best=0; bestms=999999; pick=
  for f in $(ls strategies/*.txt | sort -V); do a=$(basename "$f" .txt)
    DBX_TEST=1 /bin/bash ./general.sh "$a" >engine.log 2>&1 & p=$!; sleep 2
    kill -0 $p 2>/dev/null || { tail -n 15 engine.log; break; }
    read -r r ms <<<"$(check --socks5-hostname 127.0.0.1:1081)"; kill $p; wait $p 2>/dev/null
    echo "hybrid $a: $r/3, $ms ms"
    if (( r > best || (r > 0 && r == best && ms < bestms) )); then best=$r; bestms=$ms; pick=$a; fi
  done
  kill $pp 2>/dev/null; trap - INT
  [ -n "$pick" ] && { echo "$pick" > current.txt; echo "Best: $pick. Start it with 'hybrid run'."; }
  installed && svc start
}
hybrid_run() {
  installed && svc stop >/dev/null 2>&1
  proxy 1080 & pp=$!
  echo "Hybrid: set browser proxy SOCKS5 127.0.0.1:1080. Ctrl+C to stop."
  trap : INT; DBX_NOWD=1 /bin/bash ./general.sh; trap - INT; kill $pp 2>/dev/null
}
get() { sed -n "s/^$1=//p" settings.conf | tr -d '\r'; }
settings() {
  while true; do
    echo; nl -ba settings.conf
    echo "number = toggle, b = block a domain, a = allow a domain, Enter = back"
    read -rp "settings> " s || return
    case $s in
      [1-9]) line=$(sed -n "${s}p" settings.conf | tr -d '\r'); k=${line%%=*}
        case ${line#*=} in on) v=off;; off) v=on;; allow) v=block;; block) v=allow;; *) continue;; esac
        sed -i "s/^$k=.*/$k=$v/" settings.conf;;
      b) read -rp "domain: " d; d=$(dom "$d"); [ -n "$d" ] && echo "$d" >> lists/block/trackers.txt;;
      a) read -rp "domain: " d; d=$(dom "$d"); [ -n "$d" ] && echo "$d" >> lists/allow.txt;;
      *) restart; return;;
    esac
  done
}
emergency() {
  echo "Emergency: heavy strategies"; rm -f engine.log
  autotest 'emergency*'
  [ -z "$pick" ] && echo "If sites are still closed, use extrabox (8) as a fallback."
}
reset_net() {
  installed && svc stop >/dev/null 2>&1
  pkill -x nfqws2; pkill -x ciadpi; nft delete table inet dpibox 2>/dev/null
  echo "All stopped, firewall rules removed."
}
while true; do
  if installed; then st=$(svc status 2>&1); else st="not installed"; fi
  echo; echo "Init: $INIT | strategy: $(cat current.txt) | service: $st"
  echo "1) Install autostart  2) Remove  3) Choose alt  4) Auto test  5) Add site  6) Run now"
  echo "7) Settings/firewall  8) extrabox  9) Emergency  10) Reset network  11) Diagnose  12) Hybrid  0) Exit"
  read -rp "> " c || exit 0
  case $c in
    1) install_svc;;
    2) remove_svc;;
    3) ls strategies | sed 's/\.txt//' | sort -V | tr '\n' ' '; echo
       read -rp "name or number: " a; [[ $a =~ ^[0-9]+$ ]] && a=alt$a
       if [ -f "strategies/$a.txt" ]; then echo "$a" > current.txt; echo "Selected $a"; restart
       else echo "No such alt"; fi;;
    4) autotest 'alt*';;
    5) read -rp "domain: " d; d=$(dom "$d"); [ -n "$d" ] && echo "$d" >> lists/general.txt; restart;;
    6) installed && svc stop >/dev/null 2>&1; trap : INT; /bin/bash ./general.sh; trap - INT;;
    7) settings;;
    8) read -rp "extrabox (no root): test / run / autostart / remove: " x
       case $x in test|run|autostart|remove)
         installed && echo "Note: dpibox service is installed, remove it (2) before using extrabox"
         trap : INT; sudo -u "${SUDO_USER:-root}" -H ./extrabox.sh "$x"; trap - INT;;
       *) echo "Unknown command";; esac;;
    9) emergency;;
    10) reset_net;;
    11) diag;;
    12) read -rp "hybrid: test / run: " x; case $x in test) hybrid_test;; run) hybrid_run;; esac;;
    0) exit 0;;
  esac
done
