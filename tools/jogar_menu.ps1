# Abre o jogo no menu de cinema (a ruína sobre o vale), em janela pequena, com um progresso só de teste: o seu não é tocado.
# Uso: tools/jogar_menu.ps1     Como quem nunca jogou: -Novo
param([switch]$Novo)
$root = Split-Path $PSScriptRoot
$cfg = Join-Path $root 'override.cfg'
if (Test-Path $cfg) { Write-Error 'override.cfg já existe: outro teste está aberto.'; exit 1 }
[IO.File]::WriteAllText($cfg, "[display]`n`nwindow/size/mode=0`nwindow/size/window_width_override=1280`nwindow/size/window_height_override=720`n")
$antes = $env:APPDATA
$env:APPDATA = Join-Path $env:TEMP 'crownfall_ver_menu'
New-Item -ItemType Directory -Force $env:APPDATA | Out-Null
$jogo = @('-s', 'res://tools/play.gd', '--', 'menu_play')
if ($Novo) { $jogo += 'new' }
try { & godot_console --path $root @jogo } finally { Remove-Item $cfg; $env:APPDATA = $antes }
