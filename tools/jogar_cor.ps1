# Abre o jogo no mundo aberto para ver a cor, em janela pequena. O progresso não é salvo.
# Uso: tools/jogar_cor.ps1 -Tempo tempestade     Para ver os chefes: -Chefes
param([ValidateSet('limpo', 'nevoa', 'chuva', 'tempestade')][string]$Tempo = 'limpo', [switch]$Chefes)
$root = Split-Path $PSScriptRoot
$cfg = Join-Path $root 'override.cfg'
if (Test-Path $cfg) { Write-Error 'override.cfg já existe: outro teste está aberto.'; exit 1 }
[IO.File]::WriteAllText($cfg, "[display]`n`nwindow/size/mode=0`nwindow/size/window_width_override=960`nwindow/size/window_height_override=540`n")
$onde = if ($Chefes) { @('--chefes') } else { @('--mundo', "--tempo=$Tempo") }
try { & godot_console --path $root -- @onde } finally { Remove-Item $cfg }
