#!/bin/sh
# Films or photographs with a tool of tools/play.gd, never in the full screen: a small window in the corner, which takes no focus.
# Far off the screen does not work: Windows brings the window back.
# With -s, Godot ignores --windowed, --resolution and --position, so they come from override.cfg, taken away at the end.
# Usage: tools/film.sh [--write-movie build/x.avi] -- overhead_film <tag> --film     Only to see the settings: tools/film.sh --check
cd "$(dirname "$0")/.." || exit 1
[ -e override.cfg ] && { echo "override.cfg already exists"; exit 1; }
trap 'rm -f override.cfg' EXIT INT TERM
cat > override.cfg <<'CFG'
[display]

window/size/mode=0
window/size/window_width_override=960
window/size/window_height_override=540
window/size/no_focus=true
window/size/initial_position_type=0
window/size/initial_position=Vector2i(950, 480)
CFG
if [ "$1" = "--check" ]; then
	probe="$(mktemp -d)/probe.gd"
	cat > "$probe" <<'GD'
extends SceneTree
func _initialize() -> void:
	for key: String in ["mode", "window_width_override", "window_height_override", "no_focus", "initial_position_type", "initial_position"]:
		print(key, " = ", ProjectSettings.get_setting("display/window/size/" + key))
	quit()
GD
	godot --headless --path . -s "$(cygpath -m "$probe")" 2>&1 | grep " = "
	exit
fi
movie=""
[ "$1" = "--write-movie" ] && { movie="$2"; shift 2; }
[ "$1" = "--" ] && shift
APPDATA="$(cygpath -w "$TEMP/crownfall_film")"; export APPDATA; mkdir -p "$APPDATA"
if [ -n "$movie" ]; then
	godot --path . --write-movie "$movie" --fixed-fps 60 -s res://tools/play.gd -- "$@"
else
	godot --path . --fixed-fps 60 -s res://tools/play.gd -- "$@"
fi
