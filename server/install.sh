#!/bin/bash
# Installs or updates the Crownfall server on Ubuntu 24.04 (x86_64). Run as root, in the folder with crownfall_servidor.pck:
#   bash install.sh            install, or change to the new version
#   bash install.sh remove     take everything away
# It only touches /opt/crownfall, the user and the service "crownfall" and, if ufw is on, the rule of its port.
set -euo pipefail

PORT=24565
HOME_DIR=/opt/crownfall
UNIT=/etc/systemd/system/crownfall.service
GODOT=Godot_v4.8-stable_linux.x86_64
URL=https://github.com/godotengine/godot/releases/download/4.8-stable/$GODOT.zip
# From SHA512-SUMS.txt of the official release.
SUM=3b56f9fe8f0ea24c9af9ed820d6f7897664aef4aa0fba5fa8cfc2ed6022782bba1a7a1ca69b940e680b0e942b3e154c651db1609c9eb9c96f31f2fad8352193b

[ "$(id -u)" = 0 ] || { echo "Rode como root."; exit 1; }
has_ufw() { command -v ufw >/dev/null && ufw status | grep -q '^Status: active'; }

if [ "${1:-}" = remove ]; then
	systemctl disable --now crownfall 2>/dev/null || true
	rm -f "$UNIT"
	systemctl daemon-reload
	rm -rf "$HOME_DIR"
	if id crownfall >/dev/null 2>&1; then userdel crownfall; fi
	if has_ufw; then ufw delete allow $PORT/udp || true; fi
	echo "Servidor do Crownfall removido."
	exit 0
fi

cd "$(dirname "$(readlink -f "$0")")"
[ "$(uname -m)" = x86_64 ] || { echo "Este servidor não é x86_64."; exit 1; }
[ -f crownfall_servidor.pck ] || { echo "Falta o arquivo crownfall_servidor.pck nesta pasta."; exit 1; }
if ! systemctl is-active --quiet crownfall && ss -Hlun "sport = :$PORT" | grep -q .; then
	echo "Outro programa já usa a porta $PORT UDP. Nada foi mudado."
	exit 1
fi

mkdir -p "$HOME_DIR"
if ! [ -x "$HOME_DIR/$GODOT" ]; then
	# Only what is missing: with other services on the machine, apt might restart them.
	missing=()
	for package in ca-certificates curl unzip libfontconfig1; do
		dpkg -s "$package" 2>/dev/null | grep -q '^Status: install ok installed' || missing+=("$package")
	done
	if [ ${#missing[@]} -gt 0 ]; then
		apt-get update -q
		DEBIAN_FRONTEND=noninteractive NEEDRESTART_MODE=l apt-get install -yq --no-install-recommends "${missing[@]}"
	fi
	work=$(mktemp -d)
	trap 'rm -rf "$work"' EXIT
	curl -L --fail --retry 4 -o "$work/godot.zip" "$URL"
	echo "$SUM  $work/godot.zip" | sha512sum -c -
	unzip -q "$work/godot.zip" -d "$work"
	install -m 755 "$work/$GODOT" "$HOME_DIR/$GODOT"
fi
id crownfall >/dev/null 2>&1 || useradd --system --no-create-home --shell /usr/sbin/nologin crownfall
# The one of before stays, to go back.
if [ -f "$HOME_DIR/crownfall_servidor.pck" ]; then cp "$HOME_DIR/crownfall_servidor.pck" "$HOME_DIR/anterior.pck"; fi
install -m 644 crownfall_servidor.pck "$HOME_DIR/novo.pck"
mv "$HOME_DIR/novo.pck" "$HOME_DIR/crownfall_servidor.pck"

cat > "$UNIT" <<UNIT_END
[Unit]
Description=Crownfall: servidor da partida
After=network-online.target
Wants=network-online.target

[Service]
User=crownfall
StateDirectory=crownfall
WorkingDirectory=/var/lib/crownfall
Environment=HOME=/var/lib/crownfall
ExecStart=$HOME_DIR/$GODOT --headless --main-pack $HOME_DIR/crownfall_servidor.pck res://scenes/net/server.tscn -- --port=$PORT
Restart=on-failure
RestartSec=3
MemoryMax=1G
CPUQuota=100%
# The other services of the machine come first.
CPUWeight=50
NoNewPrivileges=true
ProtectSystem=strict
ProtectHome=true
PrivateTmp=true
PrivateDevices=true
ProtectKernelTunables=true
ProtectControlGroups=true
RestrictSUIDSGID=true
CapabilityBoundingSet=

[Install]
WantedBy=multi-user.target
UNIT_END
systemctl daemon-reload
systemctl enable -q crownfall
systemctl restart crownfall
if has_ufw; then ufw allow $PORT/udp comment Crownfall; fi

for _ in $(seq 20); do
	if systemctl is-active --quiet crownfall && ss -Hlun "sport = :$PORT" | grep -q .; then
		echo "Pronto: servidor do Crownfall aberto na porta $PORT UDP."
		exit 0
	fi
	sleep 1
done
echo "O servidor não abriu a porta. O que ele disse:"
journalctl -u crownfall -n 30 --no-pager
exit 1
