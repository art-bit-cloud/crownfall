cd /a/Jogos/rpg-acao-chefes; mkdir -p build/v; b=$1; shift; rm -f build/v/${b}_*
timeout 200 godot_console --path . --resolution 1280x720 -s res://tools/play.gd -- boss_view $b A:/Jogos/rpg-acao-chefes/build/v "$@" 2>&1 | grep -A3 -E "ERROR|Error|error" | head -30; ls build/v/${b}_* | wc -l
