# Installs the official Godot 4.8 export templates (Windows x86_64 only).
# Downloads about 1.3 GB, checks the SHA-512 and keeps only what this project needs.
$ErrorActionPreference = 'Stop'
$release = 'https://github.com/godotengine/godot/releases/download/4.8-stable'
$file = 'Godot_v4.8-stable_export_templates.tpz'
$target = Join-Path $env:APPDATA 'Godot\export_templates\4.8.stable'
$work = Join-Path $env:TEMP 'godot-4.8-export-templates'
$package = Join-Path $work $file

New-Item -ItemType Directory -Force $work, $target | Out-Null
curl.exe -L --fail --retry 4 -C - -o $package "$release/$file"
if ($LASTEXITCODE -ne 0) { throw 'Download failed.' }

$line = (curl.exe -sL --fail "$release/SHA512-SUMS.txt") | Where-Object { $_.EndsWith("  $file") }
$expected = ($line -split '\s+')[0]
$actual = (Get-FileHash -Algorithm SHA512 $package).Hash
if (-not $expected -or $actual -ne $expected) { throw "SHA-512 mismatch: $actual" }

Add-Type -AssemblyName System.IO.Compression.FileSystem
$zip = [IO.Compression.ZipFile]::OpenRead($package)
try {
	foreach ($entry in $zip.Entries) {
		if ($entry.Name -eq 'version.txt' -or $entry.Name -like 'windows_*_x86_64*') {
			[IO.Compression.ZipFileExtensions]::ExtractToFile($entry, (Join-Path $target $entry.Name), $true)
		}
	}
} finally {
	$zip.Dispose()
}
Remove-Item $package
Get-ChildItem $target | Select-Object Name, Length
Write-Output 'TEMPLATES INSTALLED'
