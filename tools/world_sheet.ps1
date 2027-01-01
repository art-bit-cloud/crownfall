param([string]$Root, [string]$Tag = 'antes')
Add-Type -AssemblyName System.Drawing
$from = "$Root/build/captures"; $to = "$Root/docs/visual_mundo/$Tag"
New-Item -ItemType Directory -Force $to | Out-Null
$jpg = [System.Drawing.Imaging.ImageCodecInfo]::GetImageEncoders() | Where-Object { $_.MimeType -eq 'image/jpeg' }
function Save-Small($image, $path, $wide, $high, $quality) {
	$small = New-Object System.Drawing.Bitmap $wide, $high
	$g = [System.Drawing.Graphics]::FromImage($small); $g.InterpolationMode = 'HighQualityBicubic'; $g.PixelOffsetMode = 'HighQuality'
	$g.DrawImage($image, 0, 0, $wide, $high); $g.Dispose()
	$set = New-Object System.Drawing.Imaging.EncoderParameters 1
	$set.Param[0] = New-Object System.Drawing.Imaging.EncoderParameter ([System.Drawing.Imaging.Encoder]::Quality), ([long]$quality)
	$small.Save($path, $jpg, $set); $small.Dispose()
}
Get-ChildItem "$from/mundo_${Tag}_*.jpg" | ForEach-Object {
	$image = [System.Drawing.Image]::FromFile($_.FullName)
	Save-Small $image "$to/$($_.BaseName.Replace("mundo_${Tag}_", '')).jpg" 1280 720 86
	$image.Dispose()
}
function New-Sheet($names, $columns, $file) {
	$w = 800; $h = 450; $gap = 10; $label = 34
	$rows = [Math]::Ceiling($names.Count / $columns)
	$sheet = New-Object System.Drawing.Bitmap ($columns * ($w + $gap) + $gap), ($rows * ($h + $label + $gap) + $gap)
	$g = [System.Drawing.Graphics]::FromImage($sheet); $g.Clear([System.Drawing.Color]::FromArgb(18, 18, 20)); $g.InterpolationMode = 'HighQualityBicubic'; $g.TextRenderingHint = 'AntiAlias'
	$font = New-Object System.Drawing.Font 'Segoe UI', 14
	$i = 0
	foreach ($name in $names) {
		$part = $name.Split('|'); $x = $gap + ($i % $columns) * ($w + $gap); $y = $gap + [Math]::Floor($i / $columns) * ($h + $label + $gap)
		$image = [System.Drawing.Image]::FromFile("$from/mundo_${Tag}_$($part[0]).jpg")
		$g.DrawImage($image, [int]$x, [int]$y, $w, $h); $image.Dispose()
		$g.DrawString($part[1], $font, [System.Drawing.Brushes]::Gainsboro, [single]($x + 4), [single]($y + $h + 4)); $i++
	}
	$g.Dispose(); Save-Small $sheet $file $sheet.Width $sheet.Height 88; $sheet.Dispose()
}
New-Sheet @('start|Entrada do vale', 'entry|Estrada na mata', 'wood|Mata fechada', 'ford|Vau do riacho', 'stream|Leito do riacho', 'ruin|Casa da Vigília', 'camp|Fogueira', 'slope|Encosta e pinheiro de perto', 'above|Vale visto de cima', 'far|Horizonte') 2 "$to/folha_lugares.jpg"
if (Test-Path "$from/mundo_${Tag}_camp_chuva.jpg") {
	New-Sheet @('camp_limpo|Limpo', 'ford_limpo|Limpo', 'camp_nevoa|Névoa', 'ford_nevoa|Névoa', 'camp_chuva|Chuva', 'ford_chuva|Chuva', 'camp_tempestade|Tempestade', 'ford_tempestade|Tempestade') 2 "$to/folha_clima.jpg"
}
Get-ChildItem $to | ForEach-Object { "{0} {1:N0} KB" -f $_.Name, ($_.Length / 1KB) }
