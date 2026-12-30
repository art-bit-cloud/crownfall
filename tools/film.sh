#!/bin/sh
# Films without taking the focus. Usage: tools/film.sh out.avi <words for group_film.gd>
out=$1; shift
APPDATA="$(cygpath -w "$TEMP/crownfall_film")" godot_console --path . --windowed --position 6000,200 --resolution 1920x1080 --write-movie "$out" --fixed-fps 60 -s res://tools/group_film.gd -- --group --film "$@"
