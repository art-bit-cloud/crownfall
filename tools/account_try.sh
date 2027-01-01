#!/bin/sh
# The real server of accounts, with a certificate made now, and the real game in two computers, one after the other: what one plays, the other continues.
# Usage: PYTHON=/c/somewhere/python.exe tools/account_try.sh [photo.jpg of at most 512x512]      Pictures: build/captures/conta_*.png
cd "$(dirname "$0")/.." || exit 1
[ -e override.cfg ] && { echo "override.cfg already exists"; exit 1; }
work=$(mktemp -d)
trap 'kill $server 2>/dev/null; rm -f override.cfg; rm -rf "$work"' EXIT INT TERM
at=$(cygpath -m "$work")
MSYS_NO_PATHCONV=1 openssl req -x509 -newkey rsa:2048 -nodes -days 2 -subj /CN=crownfall -keyout "$at/key.pem" -out "$at/cert.pem" 2>/dev/null
"${PYTHON:-python}" -B server/accounts.py --folder="$at/dados" --port=24573 --cert="$at/cert.pem" --key="$at/key.pem" & server=$!
sleep 1
photo=""
[ -n "$1" ] && cp "$1" "$work/foto.jpg" && photo="$at/foto.jpg"
ticket=$(printf '{"nick":"É","senha":"teste123"}' | curl -s --cacert "$at/cert.pem" --resolve crownfall:24573:127.0.0.1 --data-binary @- https://crownfall:24573/conta | sed 's/.*"ficha": "\([^"]*\)".*/\1/')
[ ${#ticket} -gt 20 ] || { echo "no account"; exit 1; }
printf '[display]\n\nwindow/size/mode=0\nwindow/size/window_width_override=960\nwindow/size/window_height_override=540\nwindow/size/no_focus=true\n' > override.cfg
mkdir -p build/captures
for pc in pc1 pc2; do
	mkdir -p "$work/$pc"
	APPDATA="$(cygpath -w "$work/$pc")" CROWNFALL_CONTAS=https://127.0.0.1:24573 CROWNFALL_CERT="$at/cert.pem" CROWNFALL_FICHA=$ticket CROWNFALL_FOTO=$photo \
		timeout 120 godot_console --path . -s res://tools/play.gd -- account_walk $pc "--nick=É" > "$work/$pc.txt" 2>&1
	echo "exit $?"; grep -E "^account|SCRIPT ERROR|TLS|   at:" "$work/$pc.txt" | head -20
done
