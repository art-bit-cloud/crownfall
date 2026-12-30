# The helm of the hero of the title, from fundo.jpg to icone.ico, in the sizes that Windows shows.
Add-Type -AssemblyName System.Drawing
$from = [Drawing.Image]::FromFile("$PSScriptRoot\fundo.jpg")
$crop = New-Object Drawing.Rectangle 1160, 322, 236, 236
$pictures = foreach ($size in 256, 128, 64, 48, 32, 16) {
	$map = New-Object Drawing.Bitmap $size, $size
	$g = [Drawing.Graphics]::FromImage($map)
	$g.InterpolationMode = 'HighQualityBicubic'; $g.SmoothingMode = 'AntiAlias'; $g.PixelOffsetMode = 'HighQuality'
	$round = New-Object Drawing.Drawing2D.GraphicsPath
	$round.AddEllipse(0, 0, $size, $size)
	$g.SetClip($round)
	$g.DrawImage($from, (New-Object Drawing.Rectangle 0, 0, $size, $size), $crop, 'Pixel')
	$g.ResetClip()
	$edge = [Math]::Max(1, $size / 24)
	$pen = New-Object Drawing.Pen ([Drawing.Color]::FromArgb(232, 166, 102)), $edge
	$g.DrawEllipse($pen, $edge / 2, $edge / 2, $size - $edge, $size - $edge)
	$g.Dispose()
	$memory = New-Object IO.MemoryStream
	$map.Save($memory, [Drawing.Imaging.ImageFormat]::Png)
	, @($size, $memory.ToArray())
}
$from.Dispose()
$out = New-Object IO.BinaryWriter ([IO.File]::Create("$PSScriptRoot\icone.ico"))
$out.Write([uint16]0); $out.Write([uint16]1); $out.Write([uint16]$pictures.Count)
$at = 6 + 16 * $pictures.Count
foreach ($p in $pictures) {
	$side = [byte]($p[0] % 256)
	$out.Write($side); $out.Write($side); $out.Write([uint16]0); $out.Write([uint16]1); $out.Write([uint16]32); $out.Write([uint32]$p[1].Length); $out.Write([uint32]$at)
	$at += $p[1].Length
}
foreach ($p in $pictures) { $out.Write([byte[]]$p[1]) }
$out.Close()
