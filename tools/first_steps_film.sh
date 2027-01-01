#!/bin/sh
# Films a part of the beginning without taking the focus. Usage: tools/first_steps_film.sh out.avi <tool of play.gd and its words>
out=$1; shift
APPDATA="$(cygpath -w "$TEMP/crownfall_first")" godot_console --path . --windowed --position 6000,200 --resolution 1280x720 --write-movie "$out" --fixed-fps 60 -s res://tools/play.gd -- "$@" --film
