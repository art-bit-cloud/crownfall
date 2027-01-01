# Abre as três asas com o brilho no máximo, em janela pequena. Nada é salvo.
$root = Split-Path $PSScriptRoot
$cfg = Join-Path $root 'override.cfg'
if (Test-Path $cfg) { Write-Error 'override.cfg já existe: outro teste está aberto.'; exit 1 }
$env:APPDATA = Join-Path $env:TEMP 'crownfall_asas'
New-Item -ItemType Directory -Force $env:APPDATA | Out-Null
[IO.File]::WriteAllText($cfg, "[display]`n`nwindow/size/mode=0`nwindow/size/window_width_override=960`nwindow/size/window_height_override=540`n")
try { & godot_console --path $root -s res://tools/play.gd -- wings_glow } finally { Remove-Item $cfg }
