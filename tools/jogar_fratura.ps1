# Abre o mundo aberto com a Fratura da Coroa no céu, em janela pequena. F8 abre o painel de teste. O progresso do jogo não é salvo. Outro estágio: tools/jogar_fratura.ps1 -Estagio 5
# O projeto abre em tela cheia, por isso o tamanho vem de override.cfg, apagado ao fechar o jogo.
param([ValidateRange(0, 7)][int]$Estagio = 1)
$root = Split-Path $PSScriptRoot
$cfg = Join-Path $root 'override.cfg'
if (Test-Path $cfg) { Write-Error 'override.cfg já existe: outro teste está aberto.'; exit 1 }
[IO.File]::WriteAllText($cfg, "[display]`n`nwindow/size/mode=0`nwindow/size/window_width_override=960`nwindow/size/window_height_override=540`n")
try { & godot_console --path $root -- --mundo "--fratura=$Estagio" } finally { Remove-Item $cfg }
