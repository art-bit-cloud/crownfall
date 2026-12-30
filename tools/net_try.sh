#!/bin/sh
# A server and two people playing alone, in two small windows that leave the focus and the mouse to who uses the computer.
# The project opens in the full screen and ignores --windowed, so the size comes from override.cfg, taken away at the end.
# With PACK=1 the server is the one of tools/build_server.ps1; with ADDRESS=host:port it is one that is already open somewhere.
# Usage: tools/net_try.sh [seconds]     Pictures: build/net     What each one saw: build/net/*.txt
seconds=${1:-14}
cd "$(dirname "$0")/.." || exit 1
[ -e override.cfg ] && { echo "override.cfg already exists"; exit 1; }
trap 'rm -f override.cfg' EXIT INT TERM
cat > override.cfg <<'CFG'
[display]

window/size/mode=0
window/size/window_width_override=640
window/size/window_height_override=360
window/size/no_focus=true
window/size/initial_position_type=0
window/size/initial_position=Vector2i(1260, 50)
CFG
mkdir -p build/net && rm -f build/net/*.png build/net/*.txt
home=$(cygpath -w "$TEMP")
limit=$((seconds + 45))
if [ -z "$ADDRESS" ]; then
	from="--path ."
	[ -n "$PACK" ] && from="--main-pack build/servidor/crownfall_servidor.pck"
	APPDATA="$home\\crownfall_net_server" timeout $((limit + 8)) godot_console --headless $from res://scenes/net/server.tscn > build/net/server.txt 2>&1 &
	sleep 4
fi
walk() {
	APPDATA="$home\\crownfall_net_$1" timeout $limit godot_console --path . -s res://tools/play.gd -- net_walk "$1" "$2" "$seconds" "${ADDRESS:-127.0.0.1}" > "build/net/$1.txt" 2>&1
	echo "exit $?" >> "build/net/$1.txt"
}
walk Ana 0 & a=$!
sleep 3
walk Bruno 4 & b=$!
wait $a $b
[ -z "$ADDRESS" ] && grep -E 'Entrou|Saiu' build/net/server.txt
grep -hE 'sees|inside|exit|SCRIPT ERROR' build/net/Ana.txt build/net/Bruno.txt
