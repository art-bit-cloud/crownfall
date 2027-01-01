# Opens two servers of accounts on this computer, one plain and one with a certificate made now, and tries the launcher side on them.
# Usage: powershell -ExecutionPolicy Bypass -File launcher/test_accounts.ps1 -Python C:\somewhere\python.exe      (after launcher/build.ps1)
param([string]$Python = 'python', [string]$OpenSsl = "$env:ProgramFiles\Git\mingw64\bin\openssl.exe")
$project = Split-Path $PSScriptRoot
$work = Join-Path ([IO.Path]::GetTempPath()) ("crownfall_contas_" + [guid]::NewGuid().ToString('N'))
New-Item -ItemType Directory $work | Out-Null
$servers = @()
$code = 1
try {
	cmd /c "`"$OpenSsl`" req -x509 -newkey rsa:2048 -nodes -days 2 -subj /CN=crownfall -keyout `"$work\key.pem`" -out `"$work\cert.pem`" 2>nul"
	$seal = ((cmd /c "`"$OpenSsl`" x509 -in `"$work\cert.pem`" -noout -fingerprint -sha256") -split '=')[1] -replace ':', ''
	foreach ($one in @(@('24571', ''), @('24572', "--cert=`"$work\cert.pem`" --key=`"$work\key.pem`""))) {
		$servers += Start-Process $Python "-B `"$project\server\accounts.py`" --folder=`"$work\dados$($one[0])`" --port=$($one[0]) $($one[1])" -PassThru -WindowStyle Hidden
	}
	foreach ($port in 24571, 24572) {
		for ($i = 0; $i -lt 50; $i++) { try { (New-Object Net.Sockets.TcpClient('127.0.0.1', $port)).Close(); break } catch { Start-Sleep -Milliseconds 100 } }
	}
	& "$project\build\launcher\testes_contas.exe" http://127.0.0.1:24571 https://127.0.0.1:24572 $seal "$work\pc"
	$code = $LASTEXITCODE
}
finally {
	$servers | Where-Object { $_ -and -not $_.HasExited } | ForEach-Object { $_.Kill(); $_.WaitForExit() }
	Remove-Item -Recurse -Force $work
}
exit $code
