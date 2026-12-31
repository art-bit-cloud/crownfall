# A sheet of pictures of build/captures, with their names. Usage: world_contact.ps1 -Names a,b,c -Out sheet.jpg [-Columns 2] [-Wide 800]
param([string]$Names, [string]$Out, [int]$Columns = 2, [int]$Wide = 800)
Add-Type -AssemblyName System.Drawing
$from = Join-Path $PSScriptRoot '../build/captures'
$list = $Names.Split(','); $tall = [int]($Wide * 9 / 16); $rows = [Math]::Ceiling($list.Count / $Columns)
$sheet = New-Object System.Drawing.Bitmap ($Columns * $Wide), ($rows * ($tall + 26))
$g = [System.Drawing.Graphics]::FromImage($sheet); $g.Clear([System.Drawing.Color]::FromArgb(18, 18, 20)); $g.InterpolationMode = 'HighQualityBicubic'
$font = New-Object System.Drawing.Font 'Segoe UI', 12; $i = 0
foreach ($name in $list) {
	$image = [System.Drawing.Image]::FromFile((Join-Path $from "$name.jpg"))
	$x = ($i % $Columns) * $Wide; $y = [Math]::Floor($i / $Columns) * ($tall + 26)
	$g.DrawImage($image, [int]$x, [int]$y, $Wide, $tall); $image.Dispose()
	$g.DrawString($name, $font, [System.Drawing.Brushes]::Gainsboro, [single]($x + 4), [single]($y + $tall + 2)); $i++
}
$g.Dispose(); $sheet.Save($Out, [System.Drawing.Imaging.ImageFormat]::Jpeg)
