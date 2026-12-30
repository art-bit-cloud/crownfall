# Makes build/servidor, the folder that goes to the VPS: the game without pictures and sounds, and the installer. Takes some minutes.
# It needs no export templates: on the VPS the official Godot for Linux opens the pack.
# Usage: powershell -ExecutionPolicy Bypass -File tools/build_server.ps1
$project = Split-Path $PSScriptRoot
$folder = Join-Path $project 'build\servidor'
$pack = Join-Path $folder 'crownfall_servidor.pck'
New-Item -ItemType Directory -Force $folder | Out-Null
if (Test-Path $pack) { Remove-Item $pack }
$output = cmd /c "godot_console --headless --path `"$project`" --export-pack Servidor `"$pack`" 2>&1"
$code = $LASTEXITCODE
if ($code -ne 0 -or -not (Test-Path $pack) -or ($output -match 'SCRIPT ERROR|Parse Error')) {
	$output | Select-Object -Last 40
	Write-Output 'EXPORT FAILED'
	exit 1
}
Copy-Item (Join-Path $project 'server\install.sh') $folder
Write-Output "READY $folder"
