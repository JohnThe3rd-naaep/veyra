# Generates the Violet app icon (1024x1024 PNG) using System.Drawing.
# Usage: powershell -ExecutionPolicy Bypass -File scripts/make-icon.ps1
Add-Type -AssemblyName System.Drawing

$S = 1024
$out = Join-Path $PSScriptRoot "..\Sources\Assets.xcassets\AppIcon.appiconset\AppIcon-1024.png"
$out = [System.IO.Path]::GetFullPath($out)

$bmp = New-Object System.Drawing.Bitmap($S, $S, [System.Drawing.Imaging.PixelFormat]::Format32bppArgb)
$g = [System.Drawing.Graphics]::FromImage($bmp)
$g.SmoothingMode = [System.Drawing.Drawing2D.SmoothingMode]::AntiAlias
$g.PixelOffsetMode = [System.Drawing.Drawing2D.PixelOffsetMode]::HighQuality
$g.CompositingQuality = [System.Drawing.Drawing2D.CompositingQuality]::HighQuality

# Base: deep black to dark violet gradient
$rect = New-Object System.Drawing.Rectangle(0, 0, $S, $S)
$bg = New-Object System.Drawing.Drawing2D.LinearGradientBrush($rect, [System.Drawing.Color]::FromArgb(255, 5, 3, 10), [System.Drawing.Color]::FromArgb(255, 18, 7, 38), 55.0)
$g.FillRectangle($bg, $rect)

# Soft deep-purple glow using a true radial path gradient
$glowPath = New-Object System.Drawing.Drawing2D.GraphicsPath
$glowPath.AddEllipse(512 - 500, 480 - 500, 1000, 1000)
$glowBrush = New-Object System.Drawing.Drawing2D.PathGradientBrush($glowPath)
$glowBrush.CenterPoint = New-Object System.Drawing.PointF(512, 480)
$glowBrush.CenterColor = [System.Drawing.Color]::FromArgb(135, 109, 40, 217)
$surround = [System.Drawing.Color[]]@([System.Drawing.Color]::FromArgb(0, 109, 40, 217))
$glowBrush.SurroundColors = $surround
$g.FillPath($glowBrush, $glowPath)
$glowBrush.Dispose()
$glowPath.Dispose()

# Rounded square frame
function New-RoundedRect([single]$x, [single]$y, [single]$w, [single]$h, [single]$r) {
    $p = New-Object System.Drawing.Drawing2D.GraphicsPath
    $d = $r * 2
    $p.AddArc($x, $y, $d, $d, 180, 90)
    $p.AddArc($x + $w - $d, $y, $d, $d, 270, 90)
    $p.AddArc($x + $w - $d, $y + $h - $d, $d, $d, 0, 90)
    $p.AddArc($x, $y + $h - $d, $d, $d, 90, 90)
    $p.CloseFigure()
    return $p
}

$frame = New-RoundedRect 210 210 604 604 150
for ($i = 0; $i -lt 10; $i++) {
    $w = 44 + $i * 14
    $alpha = [int](26 - $i * 2)
    $pen = New-Object System.Drawing.Pen([System.Drawing.Color]::FromArgb($alpha, 168, 85, 247), $w)
    $pen.LineJoin = [System.Drawing.Drawing2D.LineJoin]::Round
    $g.DrawPath($pen, $frame)
    $pen.Dispose()
}
$pen = New-Object System.Drawing.Pen([System.Drawing.Color]::FromArgb(255, 192, 132, 252), 14)
$g.DrawPath($pen, $frame)
$pen.Dispose()

# Play triangle
$tri = New-Object System.Drawing.Drawing2D.GraphicsPath
$tri.AddPolygon([System.Drawing.PointF[]]@(
    (New-Object System.Drawing.PointF(432, 360)),
    (New-Object System.Drawing.PointF(432, 664)),
    (New-Object System.Drawing.PointF(692, 512))
))
$tri.CloseFigure()

for ($i = 0; $i -lt 12; $i++) {
    $w = 58 + $i * 13
    $alpha = [int](18 - $i)
    $pen = New-Object System.Drawing.Pen([System.Drawing.Color]::FromArgb($alpha, 192, 132, 252), $w)
    $pen.LineJoin = [System.Drawing.Drawing2D.LineJoin]::Round
    $g.DrawPath($pen, $tri)
    $pen.Dispose()
}

$white = [System.Drawing.Color]::FromArgb(255, 250, 248, 255)
$fill = New-Object System.Drawing.SolidBrush($white)
$g.FillPath($fill, $tri)
$fill.Dispose()
$pen = New-Object System.Drawing.Pen($white, 28)
$pen.LineJoin = [System.Drawing.Drawing2D.LineJoin]::Round
$g.DrawPath($pen, $tri)
$pen.Dispose()

$tri.Dispose()
$frame.Dispose()
$bg.Dispose()

$g.Dispose()

# Flatten onto an opaque background in a 24-bit RGB bitmap (app icons must not have an alpha channel).
$flat = New-Object System.Drawing.Bitmap($S, $S, [System.Drawing.Imaging.PixelFormat]::Format24bppRgb)
$fg = [System.Drawing.Graphics]::FromImage($flat)
$fg.Clear([System.Drawing.Color]::FromArgb(255, 5, 3, 10))
$fg.DrawImage($bmp, 0, 0, $S, $S)
$fg.Dispose()
$bmp.Dispose()

$flat.Save($out, [System.Drawing.Imaging.ImageFormat]::Png)
$flat.Dispose()
Write-Host "Icon written to $out"
