# Puts pictures of tools/atmosphere_shots.gd side by side: one column for each tag, one row for each view.
# Usage: contact_sheet.ps1 -Tags atual,sem_filtro -Views trail,camp -Out folha.jpg [-Width 960]
param([string]$Tags, [string]$Views, [string]$Out, [int]$Width = 960, [string]$Labels = '')
Add-Type -AssemblyName System.Drawing
$base = Join-Path (Split-Path $PSScriptRoot) 'build\atmosfera'
$tagList = $Tags -split ','; $viewList = $Views -split ','
$labelList = if ($Labels) { $Labels -split ',' } else { $tagList }
$h = [int]($Width * 9 / 16)
$sheet = New-Object Drawing.Bitmap ($Width * $tagList.Count), ($h * $viewList.Count)
$g = [Drawing.Graphics]::FromImage($sheet)
$g.InterpolationMode = 'HighQualityBicubic'
$font = New-Object Drawing.Font 'Segoe UI', ([Math]::Max(11, $Width / 48))
for ($r = 0; $r -lt $viewList.Count; $r++) {
	for ($c = 0; $c -lt $tagList.Count; $c++) {
		$image = [Drawing.Image]::FromFile((Join-Path $base "$($tagList[$c])\$($viewList[$r]).png"))
		$g.DrawImage($image, $c * $Width, $r * $h, $Width, $h)
		$image.Dispose()
		$text = "$($labelList[$c])"
		$g.DrawString($text, $font, [Drawing.Brushes]::Black, $c * $Width + 10, $r * $h + 8)
		$g.DrawString($text, $font, [Drawing.Brushes]::White, $c * $Width + 8, $r * $h + 6)
	}
}
$codec = [Drawing.Imaging.ImageCodecInfo]::GetImageEncoders() | Where-Object MimeType -eq 'image/jpeg'
$p = New-Object Drawing.Imaging.EncoderParameters 1
$p.Param[0] = New-Object Drawing.Imaging.EncoderParameter ([Drawing.Imaging.Encoder]::Quality), ([long]90)
$sheet.Save((Join-Path $base $Out), $codec, $p)
