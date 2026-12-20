# Generates the Veyra app icon (1024x1024 PNG, opaque RGB) using System.Drawing.
# Design: a glassy violet tile with a glowing, gradient "V" mark on a deep-black aurora background.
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

# ---------- Background ----------
$rect = New-Object System.Drawing.Rectangle(0, 0, $S, $S)
$bg = New-Object System.Drawing.Drawing2D.LinearGradientBrush($rect, [System.Drawing.Color]::FromArgb(255, 4, 2, 10), [System.Drawing.Color]::FromArgb(255, 14, 6, 32), 60.0)
$g.FillRectangle($bg, $rect)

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

# Aurora glows: violet top-right, indigo bottom-left, magenta accent middle-left
Add-RadialGlow 760 200 560 ([System.Drawing.Color]::FromArgb(160, 139, 92, 246)) ([System.Drawing.Color]::FromArgb(0, 139, 92, 246))
Add-RadialGlow 200 800 520 ([System.Drawing.Color]::FromArgb(130, 76, 29, 149)) ([System.Drawing.Color]::FromArgb(0, 76, 29, 149))
Add-RadialGlow 250 250 360 ([System.Drawing.Color]::FromArgb(70, 192, 132, 252)) ([System.Drawing.Color]::FromArgb(0, 192, 132, 252))

# ---------- Helpers ----------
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

function Set-GradientStops([System.Drawing.Drawing2D.LinearGradientBrush]$brush, [System.Drawing.Color[]]$colors, [single[]]$positions) {
    $cb = New-Object System.Drawing.Drawing2D.ColorBlend
    $cb.Colors = $colors
    $cb.Positions = $positions
    $brush.InterpolationColors = $cb
}

function New-Pen([System.Drawing.Brush]$brush, [single]$width) {
    $pen = New-Object System.Drawing.Pen($brush, $width)
    $pen.LineJoin = [System.Drawing.Drawing2D.LineJoin]::Round
    $pen.StartCap = [System.Drawing.Drawing2D.LineCap]::Round
    $pen.EndCap = [System.Drawing.Drawing2D.LineCap]::Round
    return $pen
}

# ---------- Glass tile ----------
$tile = New-RoundedRect 196 196 632 632 190

# Outer glow around the tile
for ($i = 0; $i -lt 12; $i++) {
    $w = 26 + $i * 10
    $alpha = [int](16 - $i)
    $pen = New-Object System.Drawing.Pen([System.Drawing.Color]::FromArgb($alpha, 139, 92, 246), $w)
    $pen.LineJoin = [System.Drawing.Drawing2D.LineJoin]::Round
    $g.DrawPath($pen, $tile)
    $pen.Dispose()
}

# Translucent glass fill: lighter at the top-left, darker at the bottom-right
$tileBrush = New-Object System.Drawing.Drawing2D.LinearGradientBrush(
    (New-Object System.Drawing.PointF(240, 196)),
    (New-Object System.Drawing.PointF(760, 828)),
    [System.Drawing.Color]::FromArgb(120, 255, 255, 255),
    [System.Drawing.Color]::FromArgb(60, 0, 0, 0)
)
Set-GradientStops $tileBrush ([System.Drawing.Color[]]@(
    [System.Drawing.Color]::FromArgb(70, 192, 132, 252),
    [System.Drawing.Color]::FromArgb(34, 76, 29, 149),
    [System.Drawing.Color]::FromArgb(40, 24, 10, 52),
    [System.Drawing.Color]::FromArgb(90, 10, 4, 24)
)) ([single[]]@(0.0, 0.35, 0.7, 1.0))
$g.FillPath($tileBrush, $tile)

# Glass sheen: a smooth radial highlight blooming from the top-left corner, clipped to the tile
$oldClip = $g.Clip
$g.SetClip($tile)
$sheenPath = New-Object System.Drawing.Drawing2D.GraphicsPath
$sheenPath.AddEllipse(196 - 560, 196 - 560, 1120, 1120)
$sheen = New-Object System.Drawing.Drawing2D.PathGradientBrush($sheenPath)
$sheen.CenterPoint = New-Object System.Drawing.PointF(196, 196)
$sheen.CenterColor = [System.Drawing.Color]::FromArgb(92, 255, 255, 255)
$sheenSurround = [System.Drawing.Color[]]@([System.Drawing.Color]::FromArgb(0, 255, 255, 255))
$sheen.SurroundColors = $sheenSurround
$g.FillPath($sheen, $sheenPath)
$sheen.Dispose()
$sheenPath.Dispose()
$g.Clip = $oldClip

# Specular rim: bright top-left fading toward violet bottom-right
$rim = New-Object System.Drawing.Drawing2D.LinearGradientBrush(
    (New-Object System.Drawing.PointF(260, 200)),
    (New-Object System.Drawing.PointF(780, 820)),
    [System.Drawing.Color]::FromArgb(235, 255, 255, 255),
    [System.Drawing.Color]::FromArgb(120, 168, 85, 247)
)
$rimPen = New-Object System.Drawing.Pen($rim, 10)
$g.DrawPath($rimPen, $tile)
$rimPen.Dispose()
$rim.Dispose()
$tileBrush.Dispose()

# ---------- Glowing V mark ----------
$v = New-Object System.Drawing.Drawing2D.GraphicsPath
$v.AddLines([System.Drawing.PointF[]]@(
    (New-Object System.Drawing.PointF(368, 352)),
    (New-Object System.Drawing.PointF(512, 676)),
    (New-Object System.Drawing.PointF(656, 352))
))

# Wide soft glow layers
$glowWidths = @(150, 126, 104)
$glowAlphas = @(14, 22, 30)
for ($i = 0; $i -lt $glowWidths.Count; $i++) {
    $pen = New-Object System.Drawing.Pen([System.Drawing.Color]::FromArgb($glowAlphas[$i], 139, 92, 246), $glowWidths[$i])
    $pen.LineJoin = [System.Drawing.Drawing2D.LineJoin]::Round
    $pen.StartCap = [System.Drawing.Drawing2D.LineCap]::Round
    $pen.EndCap = [System.Drawing.Drawing2D.LineCap]::Round
    $g.DrawPath($pen, $v)
    $pen.Dispose()
}

# Main V stroke with a white -> lilac -> violet gradient.
# The gradient rectangle covers the full stroke including its round caps (y 306...722),
# otherwise GDI+ wraps the gradient around and tints the caps the wrong colour.
$vRect = New-Object System.Drawing.RectangleF(322, 306, 400, 416)
$vBrush = New-Object System.Drawing.Drawing2D.LinearGradientBrush(
    $vRect,
    [System.Drawing.Color]::FromArgb(255, 252, 250, 255),
    [System.Drawing.Color]::FromArgb(255, 124, 58, 237),
    90.0
)
Set-GradientStops $vBrush ([System.Drawing.Color[]]@(
    [System.Drawing.Color]::FromArgb(255, 255, 255, 255),
    [System.Drawing.Color]::FromArgb(255, 216, 180, 254),
    [System.Drawing.Color]::FromArgb(255, 147, 51, 234)
)) ([single[]]@(0.0, 0.5, 1.0))
$vPen = New-Pen $vBrush 92
$g.DrawPath($vPen, $v)
$vPen.Dispose()
$vBrush.Dispose()

# Thin gloss highlight down the middle of the stroke
$gloss = New-Object System.Drawing.SolidBrush([System.Drawing.Color]::FromArgb(110, 255, 255, 255))
$glossPen = New-Pen $gloss 18
$g.DrawPath($glossPen, $v)
$glossPen.Dispose()
$gloss.Dispose()

$v.Dispose()
$tile.Dispose()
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
