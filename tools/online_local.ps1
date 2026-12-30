# Opens a server and two small windows of the game on this computer, to try a match. Closing both windows closes the server.
# The progress is apart from the one of the real game.
# With -Bots 600, two automatic players fight in the windows for 600 seconds; -One and -Two say their classes, 0 to 6.
# Usage: powershell -ExecutionPolicy Bypass -File tools/online_local.ps1 [-Bots 600]
param([int]$Bots = 0, [int]$One = 0, [int]$Two = 4)
$project = Split-Path $PSScriptRoot -Parent
$override = Join-Path $project 'override.cfg'
if (Test-Path $override) { Write-Host 'override.cfg already exists: another try is open.'; exit 1 }
$server = $null
$games = @()
$home_before = $env:APPDATA
try {
	$env:APPDATA = "$env:TEMP\crownfall_online_server"
	New-Item -ItemType Directory -Force $env:APPDATA | Out-Null
	$server = Start-Process godot -ArgumentList '--headless', '--path', "`"$project`"", 'res://scenes/net/server.tscn' -WindowStyle Hidden -PassThru
	foreach ($i in 1, 2) {
		$left = 20 + ($i - 1) * 940
		@"
[display]

window/size/mode=0
window/size/window_width_override=900
window/size/window_height_override=506
window/size/initial_position_type=0
window/size/initial_position=Vector2i($left, 60)
"@ | Set-Content -Encoding ascii $override
		$env:APPDATA = "$env:TEMP\crownfall_online_$i"
		New-Item -ItemType Directory -Force $env:APPDATA | Out-Null
		$arguments = @('--path', "`"$project`"")
		if ($Bots -gt 0) {
			$env:HUNT = '1'
			$env:WATCH = '1'
			$arguments += @('-s', 'res://tools/play.gd', '--', 'net_walk', @('Ana', 'Bruno')[$i - 1], @($One, $Two)[$i - 1], $Bots, '127.0.0.1')
		}
		$games += Start-Process godot -ArgumentList $arguments -PassThru
		# The file is only read when the game opens.
		Start-Sleep -Seconds 5
	}
	Remove-Item $override
	Write-Host 'Endereco da partida: 127.0.0.1   Feche as duas janelas para terminar.'
	$games | Wait-Process
}
finally {
	$env:HUNT = $null
	$env:WATCH = $null
	$env:APPDATA = $home_before
	if (Test-Path $override) { Remove-Item $override }
	if ($server -and -not $server.HasExited) { Stop-Process -Id $server.Id }
}
