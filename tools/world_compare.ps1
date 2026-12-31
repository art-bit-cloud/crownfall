# Puts the pictures of two tags of tools/world_baseline.sh side by side, one place in each row.
# Usage: tools/world_compare.ps1 -Before antes -After relevo -File docs/visual_mundo/relevo/folha.jpg -Views 'start|Entrada','far|Horizonte'
param([string]$Before, [string]$After, [string]$File, [string[]]$Views)
Add-Type -AssemblyName System.Drawing
$root = Split-Path $PSScriptRoot
$from = "$root/build/captures"
$w = 960; $h = 540; $gap = 10; $label = 36
$sheet = New-Object System.Drawing.Bitmap (2 * ($w + $gap) + $gap), ($Views.Count * ($h + $label + $gap) + $gap)
$g = [System.Drawing.Graphics]::FromImage($sheet)
$g.Clear([System.Drawing.Color]::FromArgb(18, 18, 20)); $g.InterpolationMode = 'HighQualityBicubic'; $g.TextRenderingHint = 'AntiAlias'
$font = New-Object System.Drawing.Font 'Segoe UI', 15
$y = $gap
foreach ($view in $Views) {
	$part = $view.Split('|'); $x = $gap
	foreach ($side in @(@($Before, 'antes'), @($After, 'depois'))) {
		$image = [System.Drawing.Image]::FromFile("$from/mundo_$($side[0])_$($part[0]).jpg")
		$g.DrawImage($image, $x, $y, $w, $h); $image.Dispose()
		$g.DrawString("$($part[1]): $($side[1])", $font, [System.Drawing.Brushes]::Gainsboro, [single]($x + 4), [single]($y + $h + 4))
		$x += $w + $gap
	}
	$y += $h + $label + $gap
}
$g.Dispose()
$path = if ([IO.Path]::IsPathRooted($File)) { $File } else { "$root/$File" }
New-Item -ItemType Directory -Force (Split-Path $path) | Out-Null
$jpg = [System.Drawing.Imaging.ImageCodecInfo]::GetImageEncoders() | Where-Object { $_.MimeType -eq 'image/jpeg' }
$set = New-Object System.Drawing.Imaging.EncoderParameters 1
$set.Param[0] = New-Object System.Drawing.Imaging.EncoderParameter ([System.Drawing.Imaging.Encoder]::Quality), ([long]86)
$sheet.Save($path, $jpg, $set); $sheet.Dispose()
"$path"
