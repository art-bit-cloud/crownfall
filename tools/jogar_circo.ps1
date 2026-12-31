# Abre a entrada do reino do circo, em janela pequena. O progresso do jogo não é salvo. F4 volta para a Boca, F7 troca de classe, Esc sai. Com -TelaCheia abre na tela toda.
# O projeto abre em tela cheia, por isso o tamanho vem de override.cfg, apagado ao fechar o jogo.
param([switch]$TelaCheia)
$root = Split-Path $PSScriptRoot
$cfg = Join-Path $root 'override.cfg'
if (Test-Path $cfg) { Write-Error 'override.cfg já existe: outro teste está aberto.'; exit 1 }
$janela = "[display]`n`nwindow/size/mode=0`nwindow/size/window_width_override=960`nwindow/size/window_height_override=540`n"
if ($TelaCheia) { $janela = "[display]`n`nwindow/size/mode=3`n" }
[IO.File]::WriteAllText($cfg, $janela)
try { & godot_console --path $root @args -- --circo } finally { Remove-Item $cfg }
