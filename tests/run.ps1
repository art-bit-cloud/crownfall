# Imports the project and runs every test. Exit code 1 on any failure.
# Godot writes SCRIPT ERROR to stderr; cmd merges it so the check below can see it.
$project = Split-Path $PSScriptRoot
$output = cmd /c "godot_console --headless --path `"$project`" --import 2>&1"
$code = $LASTEXITCODE
if ($code -eq 0) {
	$output += cmd /c "godot_console --headless --path `"$project`" -s res://tests/run.gd 2>&1"
	$code = $LASTEXITCODE
}
$output
if ($code -ne 0 -or ($output -match 'SCRIPT ERROR|Parse Error') -or -not ($output -match '\d+ tests, 0 failed')) {
	Write-Output 'TESTS FAILED'
	exit 1
}
Write-Output 'TESTS PASSED'
