# Runs the tests and exports build/Crownfall.exe. Stops at the first failure.
$project = Split-Path $PSScriptRoot
$exe = Join-Path $project 'build\Crownfall.exe'
& (Join-Path $project 'tests\run.ps1')
if ($LASTEXITCODE -ne 0) { exit 1 }
New-Item -ItemType Directory -Force (Split-Path $exe) | Out-Null
if (Test-Path $exe) { Remove-Item $exe }
$output = cmd /c "godot_console --headless --path `"$project`" --export-release Windows `"$exe`" 2>&1"
$code = $LASTEXITCODE
$output
if ($code -ne 0 -or -not (Test-Path $exe) -or ($output -match 'SCRIPT ERROR|Parse Error')) {
	Write-Output 'EXPORT FAILED'
	exit 1
}
Write-Output "EXPORTED $exe"
