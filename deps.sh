# sourced by general.sh and service.sh (run as root)
deps() {
  miss=()
  command -v nft >/dev/null || miss+=(nftables)
  command -v curl >/dev/null || miss+=(curl)
  command -v modprobe >/dev/null || miss+=(kmod)
  [ ${#miss[@]} = 0 ] && return 0
  if command -v xbps-install >/dev/null; then pm="xbps-install -Sy"
  elif command -v apt-get >/dev/null; then pm="apt-get install -y"
  elif command -v dnf >/dev/null; then pm="dnf install -y"
  elif command -v pacman >/dev/null; then pm="pacman -S --needed --noconfirm"
  elif command -v apk >/dev/null; then pm="apk add"
  elif command -v zypper >/dev/null; then pm="zypper install -y"
  elif command -v emerge >/dev/null; then pm="emerge"
  else echo "Install manually: ${miss[*]}"; return 1; fi
  [ -t 0 ] || { echo "Missing: ${miss[*]}. Run sudo ./service.sh"; return 1; }
  read -rp "Install ${miss[*]} with '$pm'? [y/N] " y
  [[ $y == [yY] ]] || return 1
  $pm "${miss[@]}"
}
