#!/bin/sh
# Opens tools/secrets_look.gd in a small window that leaves the focus alone. override.cfg goes away at the end.
# Usage: tools/secrets_look.sh [only=signs|tomb|bell|thief ...]     Pictures: build/captures/secret_*.jpg
cd "$(dirname "$0")/.." || exit 1
[ -e override.cfg ] && { echo "override.cfg already exists"; exit 1; }
trap 'rm -f override.cfg' EXIT INT TERM
cat > override.cfg <<CFG
[display]

window/size/mode=0
window/size/window_width_override=960
window/size/window_height_override=540
window/size/no_focus=true
CFG
mkdir -p build/captures && touch build/.gdignore
timeout 170 godot --path . --fixed-fps 60 -s res://tools/play.gd -- secrets_look --mundo --film "$@"
