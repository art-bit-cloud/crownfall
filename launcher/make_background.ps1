# Builds launcher/fundo.jpg from the picture that the owner chose (art/launcher/coroa_acorrentada.png).
# It is made a little smaller, so that the crown and the travellers stand between the panels, under the name and over the button.
# What is missing around it is the same picture turned over, lost in the dark.
# Usage: powershell -ExecutionPolicy Bypass -File launcher/make_background.ps1
$root = Split-Path $PSScriptRoot
Add-Type -AssemblyName System.Drawing
$W = 1680; $H = 990; $scale = 0.80; $left = 188; $top = 106
$dark = [Drawing.Color]::FromArgb(6, 4, 12); $clear = [Drawing.Color]::FromArgb(0, 6, 4, 12)
$art = [Drawing.Image]::FromFile("$root\art\launcher\coroa_acorrentada.png")
$small = New-Object Drawing.Bitmap ([int]($art.Width * $scale)), ([int]($art.Height * $scale))
$g = [Drawing.Graphics]::FromImage($small); $g.InterpolationMode = 'HighQualityBicubic'; $g.PixelOffsetMode = 'HighQuality'
$g.DrawImage($art, 0, 0, $small.Width, $small.Height); $g.Dispose()
$out = New-Object Drawing.Bitmap $W, $H
$g = [Drawing.Graphics]::FromImage($out)
$tile = New-Object Drawing.TextureBrush $small, ([Drawing.Drawing2D.WrapMode]::TileFlipXY)
$tile.TranslateTransform($left, $top); $g.FillRectangle($tile, 0, 0, $W, $H)
function Add-Dark($x, $y, $wide, $high, $angle) { # from dark to clear, that way
	$area = New-Object Drawing.Rectangle $x, $y, $wide, $high
	$wider = New-Object Drawing.Rectangle ($x - 1), ($y - 1), ($wide + 2), ($high + 2)
	$brush = New-Object Drawing.Drawing2D.LinearGradientBrush $wider, $dark, $clear, $angle
	$g.FillRectangle($brush, $area)
}
Add-Dark 0 0 $W 175 90
Add-Dark 0 0 330 $H 0
Add-Dark ($W - 330) 0 330 $H 180
Add-Dark 0 ($H - 235) $W 235 270
$codec = [Drawing.Imaging.ImageCodecInfo]::GetImageEncoders() | Where-Object { $_.MimeType -eq 'image/jpeg' }
$quality = New-Object Drawing.Imaging.EncoderParameters 1
$quality.Param[0] = New-Object Drawing.Imaging.EncoderParameter ([Drawing.Imaging.Encoder]::Quality), 92L
$out.Save("$PSScriptRoot\fundo.jpg", $codec, $quality)
