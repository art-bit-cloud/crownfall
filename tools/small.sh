#!/bin/sh
# Opens the game or a tool in a small window that leaves the focus alone, with saves of its own. The project opens in the full screen and
# ignores --windowed, so the size comes from override.cfg, taken away at the end.
# Usage: tools/small.sh <what goes to godot after --path .>
cd "$(dirname "$0")/.." || exit 1
[ -e override.cfg ] && { echo "override.cfg already exists"; exit 1; }
trap 'rm -f override.cfg' EXIT INT TERM
printf '[display]\n\nwindow/size/mode=0\nwindow/size/window_width_override=960\nwindow/size/window_height_override=540\nwindow/size/no_focus=true\n' > override.cfg
mkdir -p build/captures
APPDATA="$(cygpath -w "$TEMP/crownfall_hall")" timeout "${LIMIT:-100}" godot_console --path . "$@"
