# Abre o pátio da fortaleza em janela pequena para sentir a resposta do combate. O progresso do jogo não é mexido.
# F5 chama três esqueletos perto do muro, F6 troca entre como era e como fica, F10 tira todos.
$root = Split-Path $PSScriptRoot
$cfg = Join-Path $root 'override.cfg'
if (Test-Path $cfg) { Write-Error 'override.cfg já existe: outro teste está aberto.'; exit 1 }
[IO.File]::WriteAllText($cfg, "[display]`n`nwindow/size/mode=0`nwindow/size/window_width_override=960`nwindow/size/window_height_override=540`n")
try { & godot_console --path $root -s res://tools/play.gd -- response_fight } finally { Remove-Item $cfg }
