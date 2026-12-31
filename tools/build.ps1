# Runs the tests and exports build/Crownfall.exe. Stops at the first failure.
$project = Split-Path $PSScriptRoot
$exe = Join-Path $project 'build\Crownfall.exe'
& (Join-Path $project 'tests\run.ps1')
if ($LASTEXITCODE -ne 0) { exit 1 }
New-Item -ItemType Directory -Force (Split-Path $exe) | Out-Null
if (Test-Path $exe) { Remove-Item $exe }
# With a window: without one, Godot leaves the shaders out of the .exe, and each new computer has to make them in the middle of the match.
$small = Join-Path $project 'override.cfg'
if (Test-Path $small) { Write-Output 'override.cfg already exists'; exit 1 }
[IO.File]::WriteAllText($small, "[display]`n`nwindow/size/mode=0`nwindow/size/window_width_override=960`nwindow/size/window_height_override=540`nwindow/size/no_focus=true`n")
try { $output = cmd /c "godot_console --path `"$project`" --export-release Windows `"$exe`" 2>&1" } finally { Remove-Item $small }
$code = $LASTEXITCODE
$output
if ($code -ne 0 -or -not (Test-Path $exe) -or ($output -match 'SCRIPT ERROR|Parse Error')) {
	Write-Output 'EXPORT FAILED'
	exit 1
}
Write-Output "EXPORTED $exe"
