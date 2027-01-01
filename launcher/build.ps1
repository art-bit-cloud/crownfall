# Makes build/launcher/CrownfallLauncher.exe, empacotar.exe and testes.exe with the compiler that comes in Windows, and runs the tests.
# Usage: powershell -ExecutionPolicy Bypass -File launcher/build.ps1
$ErrorActionPreference = 'Stop'
$net = "$env:WINDIR\Microsoft.NET\Framework64\v4.0.30319"
$out = Join-Path (Split-Path $PSScriptRoot) 'build\launcher'
New-Item -ItemType Directory -Force $out | Out-Null
Set-Location $PSScriptRoot
$common = '-nologo', '-optimize+', '-platform:x64', '-codepage:65001', '-r:System.Web.Extensions.dll', '-r:System.Security.dll'
function Invoke-Csc { & "$net\csc.exe" @common @args; if ($LASTEXITCODE -ne 0) { throw 'It does not compile.' } }
Invoke-Csc '-define:PACKER' "-out:$out\empacotar.exe" Chunks.cs Packer.cs
Invoke-Csc "-out:$out\testes.exe" Chunks.cs Packer.cs Installer.cs Accounts.cs Tests.cs
Invoke-Csc "-out:$out\testes_contas.exe" Chunks.cs Installer.cs Accounts.cs AccountTests.cs
$extra = @(Get-ChildItem ..\assets\ui\crownfall_b\retratos\*.png | ForEach-Object { "-res:$($_.FullName),$($_.Name)" })
# Where the accounts are: the address and the SHA-256 of the certificate. Out of Git; without it the launcher only asks for the nick.
if (Test-Path contas.txt) { $extra += '-res:contas.txt,contas.txt' }
Invoke-Csc '-target:winexe' "-out:$out\CrownfallLauncher.exe" "-lib:$net\WPF" '-r:PresentationFramework.dll' '-r:PresentationCore.dll' '-r:WindowsBase.dll' '-r:System.Xaml.dll' `
	'-win32icon:icone.ico' '-win32manifest:app.manifest' '-res:icone.ico,icone.ico' '-res:fundo.jpg,fundo.jpg' '-res:Window.xaml,Window.xaml' '-res:..\assets\fonts\cinzel.ttf,cinzel.ttf' '-res:..\assets\fonts\alegreya.ttf,alegreya.ttf' @extra `
	Chunks.cs Installer.cs Accounts.cs PhotoPicker.cs AccountPanel.cs FriendsPanel.cs FolderPicker.cs Launcher.cs
& "$out\testes.exe"
if ($LASTEXITCODE -ne 0) { exit 1 }
Get-Item "$out\CrownfallLauncher.exe" | Select-Object FullName, Length
