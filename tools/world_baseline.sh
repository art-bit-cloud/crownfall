#!/bin/sh
# Measures or photographs the open world always in the same way (tools/world_baseline.gd says the modes).
# A small window in the corner, which takes no focus, and no vertical sync. With -s, Godot ignores --windowed, so the
# window comes from override.cfg, taken away at the end. The progress of who plays is not touched.
# Usage: tools/world_baseline.sh <tag> <photos|weather|cost|levels|parts|walk|memory> [level=2] [view=wood ...]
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
window/size/initial_position=Vector2i(1250, 640)
window/vsync/vsync_mode=0
CFG
APPDATA="$(cygpath -w "$TEMP/crownfall_visual")"; export APPDATA; mkdir -p "$APPDATA"
godot ${EXTRA:-} --path . -s res://tools/play.gd -- world_baseline "$@" --mundo --film --tempo=limpo
