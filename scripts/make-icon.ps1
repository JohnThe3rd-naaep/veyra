# Generates the Veyra app icon (1024x1024 PNG, opaque 24-bit RGB) using System.Drawing.
# Design: minimal luminous "V" monogram on a deep near-black canvas with soft violet light.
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

# ---------- Helpers ----------
function Add-RadialGlow([single]$cx, [single]$cy, [single]$radius, [System.Drawing.Color]$center, [System.Drawing.Color]$edge) {
    $path = New-Object System.Drawing.Drawing2D.GraphicsPath
    $path.AddEllipse($cx - $radius, $cy - $radius, $radius * 2, $radius * 2)
    $brush = New-Object System.Drawing.Drawing2D.PathGradientBrush($path)
    $brush.CenterPoint = New-Object System.Drawing.PointF($cx, $cy)
    $brush.CenterColor = $center
    $surround = [System.Drawing.Color[]]@($edge)
    $brush.SurroundColors = $surround
    $script:g.FillPath($brush, $path)
    $brush.Dispose()
    $path.Dispose()
}

function Set-GradientStops([System.Drawing.Drawing2D.LinearGradientBrush]$brush, [System.Drawing.Color[]]$colors, [single[]]$positions) {
    $cb = New-Object System.Drawing.Drawing2D.ColorBlend
    $cb.Colors = $colors
    $cb.Positions = $positions
    $brush.InterpolationColors = $cb
}

function New-RoundPen([single]$width, [System.Drawing.Color]$color) {
    $pen = New-Object System.Drawing.Pen($color, $width)
    $pen.LineJoin = [System.Drawing.Drawing2D.LineJoin]::Round
    $pen.StartCap = [System.Drawing.Drawing2D.LineCap]::Round
    $pen.EndCap = [System.Drawing.Drawing2D.LineCap]::Round
    return $pen
}

# ---------- Background ----------
$rect = New-Object System.Drawing.Rectangle(0, 0, $S, $S)
$bg = New-Object System.Drawing.Drawing2D.LinearGradientBrush(
    $rect,
    [System.Drawing.Color]::FromArgb(255, 4, 3, 8),
    [System.Drawing.Color]::FromArgb(255, 10, 8, 20),
    60.0
)
$g.FillRectangle($bg, $rect)
$bg.Dispose()

# Deep violet light: a focused glow behind the V with a faint spill toward the corners
Add-RadialGlow 512 560 640 ([System.Drawing.Color]::FromArgb(46, 74, 46, 196)) ([System.Drawing.Color]::FromArgb(0, 74, 46, 196))
Add-RadialGlow 512 545 470 ([System.Drawing.Color]::FromArgb(86, 98, 62, 235)) ([System.Drawing.Color]::FromArgb(0, 98, 62, 235))
Add-RadialGlow 800 130 420 ([System.Drawing.Color]::FromArgb(44, 124, 92, 255)) ([System.Drawing.Color]::FromArgb(0, 124, 92, 255))
Add-RadialGlow 170 910 380 ([System.Drawing.Color]::FromArgb(34, 58, 36, 140)) ([System.Drawing.Color]::FromArgb(0, 58, 36, 140))

# Subtle orbiting halo behind the mark
$haloPen = New-Object System.Drawing.Pen([System.Drawing.Color]::FromArgb(34, 183, 162, 255), 6)
$g.DrawEllipse($haloPen, 138, 138, 748, 748)
$haloPen.Dispose()
$haloPen2 = New-Object System.Drawing.Pen([System.Drawing.Color]::FromArgb(16, 183, 162, 255), 2)
$g.DrawEllipse($haloPen2, 104, 104, 816, 816)
$haloPen2.Dispose()

# ---------- V monogram ----------
$v = New-Object System.Drawing.Drawing2D.GraphicsPath
$v.AddLines([System.Drawing.PointF[]]@(
    (New-Object System.Drawing.PointF(348, 330)),
    (New-Object System.Drawing.PointF(512, 684)),
    (New-Object System.Drawing.PointF(676, 330))
))

# Soft shadow / depth behind the stroke
$shadowPen = New-RoundPen 128 ([System.Drawing.Color]::FromArgb(38, 18, 8, 46))
$shadowMatrix = New-Object System.Drawing.Drawing2D.Matrix
$shadowMatrix.Translate(0, 12)
$vShadow = $v.Clone()
$vShadow.Transform($shadowMatrix)
$g.DrawPath($shadowPen, $vShadow)
$shadowPen.Dispose(); $shadowMatrix.Dispose(); $vShadow.Dispose()

# Wide outer glow: many thin low-alpha layers so the falloff is smooth (no banding)
$glowLayers = 22
for ($i = 0; $i -lt $glowLayers; $i++) {
    $w = 300 - ($i * 8)
    $alpha = 2 + [int](2.0 * $i / ($glowLayers - 1))
    $pen = New-RoundPen $w ([System.Drawing.Color]::FromArgb($alpha, 139, 110, 255))
    $g.DrawPath($pen, $v)
    $pen.Dispose()
}

# Main stroke: white -> soft lilac -> electric violet (gradient rect covers the round caps)
$vRect = New-Object System.Drawing.RectangleF(280, 250, 464, 520)
$vBrush = New-Object System.Drawing.Drawing2D.LinearGradientBrush(
    $vRect,
    [System.Drawing.Color]::FromArgb(255, 255, 255, 255),
    [System.Drawing.Color]::FromArgb(255, 124, 92, 255),
    90.0
)
Set-GradientStops $vBrush ([System.Drawing.Color[]]@(
    [System.Drawing.Color]::FromArgb(255, 255, 255, 255),
    [System.Drawing.Color]::FromArgb(255, 236, 228, 255),
    [System.Drawing.Color]::FromArgb(255, 190, 168, 255),
    [System.Drawing.Color]::FromArgb(255, 132, 100, 255),
    [System.Drawing.Color]::FromArgb(255, 104, 70, 245)
)) ([single[]]@(0.0, 0.28, 0.55, 0.82, 1.0))
$vPen = New-Object System.Drawing.Pen($vBrush, 112)
$vPen.LineJoin = [System.Drawing.Drawing2D.LineJoin]::Round
$vPen.StartCap = [System.Drawing.Drawing2D.LineCap]::Round
$vPen.EndCap = [System.Drawing.Drawing2D.LineCap]::Round
$g.DrawPath($vPen, $v)
$vPen.Dispose()

# Inner highlight ribbon (soft white light along the upper middle of the stroke)
$vHighlight = New-Object System.Drawing.Drawing2D.GraphicsPath
$vHighlight.AddLines([System.Drawing.PointF[]]@(
    (New-Object System.Drawing.PointF(360, 336)),
    (New-Object System.Drawing.PointF(512, 664)),
    (New-Object System.Drawing.PointF(664, 336))
))
$hRect = New-Object System.Drawing.RectangleF(300, 290, 424, 440)
$hBrush = New-Object System.Drawing.Drawing2D.LinearGradientBrush(
    $hRect,
    [System.Drawing.Color]::FromArgb(150, 255, 255, 255),
    [System.Drawing.Color]::FromArgb(0, 255, 255, 255),
    90.0
)
$hPen = New-Object System.Drawing.Pen($hBrush, 22)
$hPen.LineJoin = [System.Drawing.Drawing2D.LineJoin]::Round
$hPen.StartCap = [System.Drawing.Drawing2D.LineCap]::Round
$hPen.EndCap = [System.Drawing.Drawing2D.LineCap]::Round
$g.DrawPath($hPen, $vHighlight)
$hPen.Dispose(); $hBrush.Dispose(); $vHighlight.Dispose()

# Crisp inner edge line for definition
$edgePen = New-RoundPen 98 ([System.Drawing.Color]::FromArgb(26, 255, 255, 255))
$g.DrawPath($edgePen, $v)
$edgePen.Dispose()

$v.Dispose()
$vBrush.Dispose()

# Small four-point sparkle above the right tip
$sparkle = New-Object System.Drawing.Drawing2D.GraphicsPath
$sparkle.AddPolygon([System.Drawing.PointF[]]@(
    (New-Object System.Drawing.PointF(716, 246)),
    (New-Object System.Drawing.PointF(726, 276)),
    (New-Object System.Drawing.PointF(756, 286)),
    (New-Object System.Drawing.PointF(726, 296)),
    (New-Object System.Drawing.PointF(716, 326)),
    (New-Object System.Drawing.PointF(706, 296)),
    (New-Object System.Drawing.PointF(676, 286)),
    (New-Object System.Drawing.PointF(706, 276))
))
Add-RadialGlow 716 286 70 ([System.Drawing.Color]::FromArgb(120, 200, 180, 255)) ([System.Drawing.Color]::FromArgb(0, 200, 180, 255))
$sparkleBrush = New-Object System.Drawing.SolidBrush([System.Drawing.Color]::FromArgb(245, 244, 240, 255))
$g.FillPath($sparkleBrush, $sparkle)
$sparkleBrush.Dispose()
$sparkle.Dispose()

$g.Dispose()

# Flatten onto an opaque background in a 24-bit RGB bitmap (app icons must not have an alpha channel).
$flat = New-Object System.Drawing.Bitmap($S, $S, [System.Drawing.Imaging.PixelFormat]::Format24bppRgb)
$fg = [System.Drawing.Graphics]::FromImage($flat)
$fg.Clear([System.Drawing.Color]::FromArgb(255, 7, 6, 11))
$fg.InterpolationMode = [System.Drawing.Drawing2D.InterpolationMode]::HighQualityBicubic
$fg.DrawImage($bmp, 0, 0, $S, $S)
$fg.Dispose()
$bmp.Dispose()

$flat.Save($out, [System.Drawing.Imaging.ImageFormat]::Png)
$flat.Dispose()
Write-Host "Icon written to $out"
