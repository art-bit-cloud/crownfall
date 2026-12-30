# Exports the game and makes, in build/versoes/<version>, what goes to the release "v<version>" of GitHub. It publishes nothing.
# With a last version published, only the pieces that changed go in the new package: -Last says where its manifesto.json is.
# Usage: powershell -ExecutionPolicy Bypass -File tools/build_version.ps1 -Version 0.2 -Notes notas.txt [-Last build\versoes\0.1\manifesto.json] [-Exe a game already exported]
param([Parameter(Mandatory)][string]$Version, [Parameter(Mandatory)][string]$Notes, [string]$Last = '-', [string]$Exe = '')
$project = Split-Path $PSScriptRoot
$out = Join-Path $project "build\versoes\$Version"
$folder = Join-Path $project 'build\versao_em_preparo'
if (Test-Path $out) { Write-Output "$out already exists"; exit 1 }
New-Item -ItemType Directory -Force $folder, $out | Out-Null
$game = Join-Path $folder 'Crownfall.exe'
if ($Exe) { Copy-Item $Exe $game -Force }
else {
	if (Test-Path $game) { Remove-Item $game }
	$output = cmd /c "godot_console --headless --path `"$project`" --export-release Windows `"$game`" 2>&1"
	if ($LASTEXITCODE -ne 0 -or -not (Test-Path $game) -or ($output -match 'SCRIPT ERROR|Parse Error')) { $output; Write-Output 'EXPORT FAILED'; exit 1 }
}
$net = [int]([regex]::Match((Get-Content (Join-Path $project 'scripts\net.gd') -Raw), 'const VERSION: int = (\d+)').Groups[1].Value)
$tools = Join-Path $project 'build\launcher'
& "$tools\empacotar.exe" $folder $Version $net $Notes $out $Last "$tools\CrownfallLauncher.exe"
if ($LASTEXITCODE -ne 0) { Write-Output 'PACKING FAILED'; exit 1 }
Get-ChildItem $out | Select-Object Name, Length
