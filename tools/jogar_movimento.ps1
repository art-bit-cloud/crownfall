# Abre o mundo aberto com o Guerreiro (ou outra classe: -Classe fighter), em janela pequena, para sentir a movimentação nova. O progresso do jogo não é salvo.
# O projeto abre em tela cheia, por isso o tamanho vem de override.cfg, apagado ao fechar o jogo.
param([string]$Classe = 'warrior')
$root = Split-Path $PSScriptRoot
$cfg = Join-Path $root 'override.cfg'
if (Test-Path $cfg) { Write-Error 'override.cfg já existe: outro teste está aberto.'; exit 1 }
[IO.File]::WriteAllText($cfg, "[display]`n`nwindow/size/mode=0`nwindow/size/window_width_override=960`nwindow/size/window_height_override=540`n")
try { & godot_console --path $root @args -- --mundo "--classe=$Classe" } finally { Remove-Item $cfg }
