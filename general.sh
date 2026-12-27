#!/bin/bash
# Usage: sudo ./general.sh [alt1..alt6]
cd "$(dirname "$(readlink -f "$0")")" || exit 1
[ "$(id -u)" = 0 ] || exec sudo "$0" "$@"
ALT=${1:-$(tr -d '\r\n' < current.txt)}
case $(uname -m) in x86_64) A=x86_64;; aarch64) A=arm64;; *) echo "Unsupported CPU"; exit 1;; esac
get() { sed -n "s/^$1=//p" settings.conf | tr -d '\r'; }
LOG=$(get LOG); WD=$(get WATCHDOG)
[ -t 1 ] || LOG=off   # no browsing history in service logs
[ -n "$DBX_NOWD" ] && WD=off
[ -n "$DBX_TEST" ] && { LOG=off; WD=off; }
[ -f "strategies/$ALT.txt" ] || { echo "No strategy $ALT"; exit 1; }
. ./deps.sh; deps || exit 1
for m in nfnetlink_queue nft_queue nf_conntrack; do modprobe $m 2>/dev/null; done
exec 9>/run/dpibox.lock
for i in 1 2 3 4 5 6 7 8; do flock -n 9 && break; sleep 1; done
flock -n 9 || { echo "dpibox is already running (service? use Reset)"; exit 1; }
clean() { nft delete table inet dpibox 2>/dev/null; }
clean
nft -f - <<NFT || exit 1
table inet dpibox { chain post {
  type filter hook postrouting priority 101;
  meta mark and 0x40000000 == 0 tcp dport 443 ct original packets 1-12 queue flags bypass to 200
  meta mark and 0x40000000 == 0 udp dport { 443, 19294-19344, 50000-50100 } ct original packets 1-12 queue flags bypass to 200
  }
}
NFT
# QUIC off: reject UDP 443 so browsers switch to TCP at once
if [ "$(get QUIC)" = block ]; then
  nft 'add chain inet dpibox noquic { type filter hook output priority 0; }' &&
  nft add rule inet dpibox noquic udp dport 443 reject || echo "Could not block QUIC"
fi
trap 'kill $PID 2>/dev/null; wait $PID 2>/dev/null; clean' EXIT
trap 'exit 0' INT TERM
# nfqws2 drops capabilities and cannot read a private home dir: stage its files
DIR=$PWD; RUN=/run/dpibox
L="--hostlist=lists/general.txt --hostlist-exclude=lists/exclude.txt"
TLS="--filter-tcp=443 --filter-l7=tls"; QUIC="--filter-udp=443 --filter-l7=quic"
BL=
for c in ADS TRACKERS TELEMETRY; do
  [ "$(get BLOCK_$c)" = on ] && BL="$BL --hostlist=lists/block/$(echo $c | tr A-Z a-z).txt"
done
rm -rf "$RUN"; mkdir -p "$RUN" && cp -r lua lists "$RUN/" && chmod -R u=rwX,go=rX "$RUN" || exit 1
build() { # $1 = strategy
  A_=(--lua-init=@lua/zapret-lib.lua --lua-init=@lua/zapret-antidpi.lua --lua-init=@lua/dbx.lua)
  if [ -n "$BL" ]; then   # firewall: must stay first
    A_+=($TLS $BL --hostlist-exclude=lists/allow.txt --payload=tls_client_hello --lua-desync=dbx_log:tag=BLOCKED --lua-desync=drop --new)
    A_+=($QUIC $BL --hostlist-exclude=lists/allow.txt --payload=quic_initial --lua-desync=dbx_log:tag=BLOCKED --lua-desync=drop --new)
  fi
  A_+=($TLS $L --out-range=-d10 --payload=tls_client_hello)
  [ "$LOG" = on ] && A_+=(--lua-desync=dbx_log:tag=BYPASS)
  A_+=($(tr -d '\r' < "$DIR/strategies/$1.txt"))
  A_+=(--new $QUIC $L --payload=quic_initial --lua-desync=fake:blob=fake_default_quic:repeats=6)
  A_+=(--new --filter-udp=19294-19344,50000-50100 --filter-l7=discord,stun --payload=discord_ip_discovery,stun --lua-desync=fake:blob=0x00000000000000000000000000000000:repeats=6)
  [ "$LOG" = on ] && A_+=(--new $TLS --payload=tls_client_hello --lua-desync=dbx_log:tag=DIRECT
                          --new $QUIC --payload=quic_initial --lua-desync=dbx_log:tag=DIRECT)
}
cd "$RUN" || exit 1
engine() { build "$1"; "$DIR/bin/linux-$A/nfqws2" --qnum=200 --user=root "${A_[@]}" 9>&- & PID=$!; echo "Running $1. Ctrl+C to stop."; }
engine "$ALT"
if [ "$WD" != on ]; then wait $PID; exit; fi
fails=0; t=0; dead=0
while sleep 5 9>&- & wait $!; do
  kill -0 $PID 2>/dev/null || { dead=$((dead+1)); [ $dead -gt 3 ] && { echo "Engine keeps failing, see errors above"; exit 1; }; echo "Engine died, restarting"; engine "$ALT"; continue; }
  t=$((t+5)); [ $t -lt 60 ] && continue; t=0
  dead=0
  if curl -s -o /dev/null -m 8 -r 0-65535 https://www.youtube.com 9>&-; then fails=0; else fails=$((fails+1)); fi
  if [ $fails -ge 3 ] && curl -s -o /dev/null -m 8 https://ya.ru; then   # internet is up, strategy is not
    n=${ALT#alt}; case $n in *[!0-9]*) n=0;; esac
    ALT=alt$((n+1)); [ -f "$DIR/strategies/$ALT.txt" ] || ALT=alt1
    echo "Watchdog: switching to $ALT"; kill $PID; wait $PID 2>/dev/null; engine "$ALT"; fails=0
  fi
done
