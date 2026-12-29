# Puts the pictures of tools/group_film.gd in one sheet. Usage: sheet.ps1 -Part guard -First 0 -Count 12 -Out folha.jpg [-Step 1] [-Crop x,y,w,h] [-Columns 4] [-Width 640]
param([string]$Part, [int]$First = 0, [int]$Count = 12, [string]$Out, [int]$Step = 1, [string]$Crop = '0,0,960,540', [int]$Columns = 4, [int]$Width = 480)
Add-Type -AssemblyName System.Drawing
$base = Join-Path (Split-Path $PSScriptRoot) 'build\captures'
$c = $Crop -split ',' | ForEach-Object { [int]$_ }
$h = [int]($Width * $c[3] / $c[2])
$rows = [int][Math]::Ceiling($Count / $Columns)
$sheet = New-Object Drawing.Bitmap ($Width * $Columns), ($h * $rows)
$g = [Drawing.Graphics]::FromImage($sheet)
$font = New-Object Drawing.Font 'Segoe UI', 14
for ($i = 0; $i -lt $Count; $i++) {
	$file = Join-Path $base ('gf_{0}_{1:000}.png' -f $Part, ($First + $i * $Step))
	if (-not (Test-Path $file)) { continue }
	$image = [Drawing.Image]::FromFile($file)
	$to = New-Object Drawing.Rectangle (($i % $Columns) * $Width), ([Math]::Floor($i / $Columns) * $h), $Width, $h
	$g.DrawImage($image, $to, $c[0], $c[1], $c[2], $c[3], 'Pixel')
	$image.Dispose()
	$g.DrawString("$($First + $i * $Step)", $font, [Drawing.Brushes]::White, $to.X + 4, $to.Y + 2)
}
$sheet.Save($Out, [Drawing.Imaging.ImageFormat]::Jpeg)
