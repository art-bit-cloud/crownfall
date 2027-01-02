# Abre o mundo aberto em janela pequena para lutar contra os inimigos novos. O progresso do jogo não é mexido.
# F5 Inquisidor, F6 Penitentes, F7 Besteiras, F8 Cepo, F9 Zumbis, F10 tira todos.
$root = Split-Path $PSScriptRoot
$cfg = Join-Path $root 'override.cfg'
if (Test-Path $cfg) { Write-Error 'override.cfg já existe: outro teste está aberto.'; exit 1 }
[IO.File]::WriteAllText($cfg, "[display]`n`nwindow/size/mode=0`nwindow/size/window_width_override=960`nwindow/size/window_height_override=540`n")
try { & godot_console --path $root -s res://tools/play.gd -- foe_fight } finally { Remove-Item $cfg }
