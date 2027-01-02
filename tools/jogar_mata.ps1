# Abre o jogo no fundo do vale, no nível 16, ao lado da névoa que leva à Mata dos Bonecos: escolha Continuar. Janela pequena.
# O progresso fica numa pasta própria (build/jogar_mata) e não toca no do jogo normal. Com -Novo, começa outra vez.
param([switch]$Novo)
$root = Split-Path $PSScriptRoot
$own = Join-Path $root 'build\jogar_mata'
$cfg = Join-Path $root 'override.cfg'
if (Test-Path $cfg) { Write-Host 'Outro teste desta pasta está aberto. Feche e tente de novo.'; exit 1 }
$before = $env:APPDATA
$saves = Join-Path $own 'rpg-acao\saves'
$options = Join-Path $own 'rpg-acao\options.cfg'
if ($Novo -and (Test-Path $saves)) { Remove-Item $saves -Recurse }
New-Item -ItemType Directory -Force (Split-Path $options) | Out-Null
if (-not (Test-Path $options) -and (Test-Path "$before\rpg-acao\options.cfg")) { Copy-Item "$before\rpg-acao\options.cfg" $options }
try {
	$env:APPDATA = $own
	if (-not (Test-Path $saves)) { & godot_console --headless --path $root -s res://tools/play.gd -- quest_seed haunt }
	[IO.File]::WriteAllText($cfg, "[display]`n`nwindow/size/mode=0`nwindow/size/window_width_override=960`nwindow/size/window_height_override=540`n")
	& godot_console --path $root
} finally {
	$env:APPDATA = $before
	if (Test-Path $cfg) { Remove-Item $cfg }
}
