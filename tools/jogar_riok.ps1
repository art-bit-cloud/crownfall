# Abre o Sky Lobby para jogar com o Riok, em janela pequena. Ele ainda não é classe: os golpes e as habilidades são do Lutador, só para experimentar. O progresso do jogo não muda.
# O projeto abre em tela cheia, por isso o tamanho vem de override.cfg, apagado ao fechar o jogo.
$root = Split-Path $PSScriptRoot
$cfg = Join-Path $root 'override.cfg'
if (Test-Path $cfg) { Write-Error 'override.cfg já existe: outro teste está aberto.'; exit 1 }
[IO.File]::WriteAllText($cfg, "[display]`n`nwindow/size/mode=0`nwindow/size/window_width_override=960`nwindow/size/window_height_override=540`n")
$env:APPDATA = Join-Path $env:TEMP "crownfall_riok"; New-Item -ItemType Directory -Force $env:APPDATA | Out-Null
try { & godot_console --path $root -s res://tools/play.gd @args -- riok_play livre } finally { Remove-Item $cfg }
