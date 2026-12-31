# Abre a sala de teste do grupo para jogar com o Riok, em janela pequena: golpes e habilidades dele, com um Guerreiro que luta junto. F2 troca os inimigos, F4 tira o aliado, F7 zera as recargas. O progresso do jogo não muda. Com -jogo, abre o jogo inteiro, com o Riok na escolha de classe e um progresso à parte.
# O projeto abre em tela cheia, por isso o tamanho vem de override.cfg, apagado ao fechar o jogo.
$root = Split-Path $PSScriptRoot
$cfg = Join-Path $root 'override.cfg'
if (Test-Path $cfg) { Write-Error 'override.cfg já existe: outro teste está aberto.'; exit 1 }
[IO.File]::WriteAllText($cfg, "[display]`n`nwindow/size/mode=0`nwindow/size/window_width_override=960`nwindow/size/window_height_override=540`n")
$env:APPDATA = Join-Path $env:TEMP "crownfall_riok"; New-Item -ItemType Directory -Force $env:APPDATA | Out-Null
try {
    if ($args -contains '-jogo') { & godot_console --path $root }
    else { & godot_console --path $root -s res://tools/play.gd @args -- riok_play livre }
} finally { Remove-Item $cfg }
