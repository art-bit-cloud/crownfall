#!/bin/sh
# A tour of tools/cold_tour.gd as on a computer that never opened the game: the card keeps what it made by the name of the program, and the
# game keeps it in the folder of the saves, so both are new each time. Waits for any other Godot to end: two at once spoil the times.
# Usage: tools/cold.sh <world|story|kings> [class=3]. With WARM=1, the same program and folder of the last time. SMALL_CPU=1: four threads.
cd "$(dirname "$0")/.." || exit 1
[ -e override.cfg ] && { echo "override.cfg already exists"; exit 1; }
while tasklist | grep -qi "^godot\|^crownfall"; do sleep 3; done
home="${TEMP}/crownfall_cold"
mkdir -p "$home" build/cold
if [ -z "$WARM" ]; then
	rm -f "$home"/crownfall_cold_*.exe
	rm -rf "$home/saves"
	cp "$(dirname "$(readlink -f "$(command -v godot_console)")")/Godot_v4.8-stable_win64.exe" "$home/crownfall_cold_$(date +%s).exe"
fi
mkdir -p "$home/saves"
trap 'rm -f override.cfg' EXIT INT TERM
printf '[display]\n\nwindow/size/mode=0\nwindow/size/window_width_override=960\nwindow/size/window_height_override=540\nwindow/size/no_focus=true\n' > override.cfg
log="build/cold/$1_$(date +%H%M%S).txt"
export APPDATA="$(cygpath -w "$home/saves")"
timeout "${LIMIT:-460}" "$home"/crownfall_cold_*.exe --path . -s res://tools/play.gd -- cold_tour "$@" --medir --film > "$log" 2>&1
grep "SCRIPT ERROR" -A3 "$log" | head -20
echo "$log"
grep "^TOUR\|^HITCHES\|^HITCH_LOG" "$log"
