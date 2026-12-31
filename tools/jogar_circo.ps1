# Abre a entrada do reino do circo, em janela pequena. O progresso do jogo não é salvo. F4 recomeça onde você está, F7 troca de classe, Esc sai. Com -Lona começa dentro da Grande Lona. Com -TelaCheia abre na tela toda.
# O projeto abre em tela cheia, por isso o tamanho vem de override.cfg, apagado ao fechar o jogo.
param([switch]$TelaCheia, [switch]$Lona)
$root = Split-Path $PSScriptRoot
$cfg = Join-Path $root 'override.cfg'
if (Test-Path $cfg) { Write-Error 'override.cfg já existe: outro teste está aberto.'; exit 1 }
$janela = "[display]`n`nwindow/size/mode=0`nwindow/size/window_width_override=960`nwindow/size/window_height_override=540`n"
if ($TelaCheia) { $janela = "[display]`n`nwindow/size/mode=3`n" }
[IO.File]::WriteAllText($cfg, $janela)
$onde = @("--circo"); if ($Lona) { $onde += "--lona" }
try { & godot_console --path $root @args -- @onde } finally { Remove-Item $cfg }
