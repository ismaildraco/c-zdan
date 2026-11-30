# Uygulama simgesini cizer ve iOS ile Android boyutlarinda yazar.
# Simge degisince projenin kokunden calistir (yalnizca Windows):  .\tool\ikon_uret.ps1
$ErrorActionPreference = 'Stop'
Add-Type -AssemblyName System.Drawing

$root = Split-Path -Parent $PSScriptRoot

function New-Color($hex, $a = 255) {
  [System.Drawing.Color]::FromArgb($a,
    [Convert]::ToInt32($hex.Substring(0, 2), 16),
    [Convert]::ToInt32($hex.Substring(2, 2), 16),
    [Convert]::ToInt32($hex.Substring(4, 2), 16))
}

function New-Gradient($y0, $y1, $top, $bottom) {
  New-Object System.Drawing.Drawing2D.LinearGradientBrush(
    (New-Object System.Drawing.PointF(0, ($y0 - 2))),
    (New-Object System.Drawing.PointF(0, ($y1 + 2))),
    (New-Color $top), (New-Color $bottom))
}

# Kenarlari hafif ice kavisli, koseleri sivri yastik bicimi.
function New-Pillow([single]$cx, [single]$cy, [single]$w, [single]$h, [single]$p) {
  $path = New-Object System.Drawing.Drawing2D.GraphicsPath
  $l = $cx - $w; $r = $cx + $w; $t = $cy - $h; $b = $cy + $h
  $path.AddBezier($l, $t, ($cx - $w * 0.45), ($t + $p), ($cx + $w * 0.45), ($t + $p), $r, $t)
  $path.AddBezier($r, $t, ($r - $p), ($cy - $h * 0.45), ($r - $p), ($cy + $h * 0.45), $r, $b)
  $path.AddBezier($r, $b, ($cx + $w * 0.45), ($b - $p), ($cx - $w * 0.45), ($b - $p), $l, $b)
  $path.AddBezier($l, $b, ($l + $p), ($cy + $h * 0.45), ($l + $p), ($cy - $h * 0.45), $l, $t)
  $path.CloseFigure()
  , $path
}

function Add-Pillow($g, $cx, $cy, $w, $h, $p) {
  # Yumusak golge
  foreach ($i in 1..6) {
    $s = New-Pillow $cx ($cy + 6 + $i * 5) $w $h $p
    $sb = New-Object System.Drawing.SolidBrush((New-Color '000000' 13))
    $sp = New-Object System.Drawing.Pen((New-Color '000000' 8), 46)
    $sp.LineJoin = 'Round'
    $g.DrawPath($sp, $s); $g.FillPath($sb, $s)
  }
  $path = New-Pillow $cx $cy $w $h $p
  $brush = New-Gradient ($cy - $h - 26) ($cy + $h + 26) 'FBF7EC' 'E4DAC0'
  $pen = New-Object System.Drawing.Pen($brush, 44)
  $pen.LineJoin = 'Round'
  $g.DrawPath($pen, $path)
  $g.FillPath($brush, $path)
  $inner = New-Pillow $cx $cy ($w - 46) ($h - 46) ($p * 0.85)
  $seam = New-Object System.Drawing.Pen((New-Color 'C8A24A'), 11)
  $seam.LineJoin = 'Round'
  $g.DrawPath($seam, $inner)
}

# Turk lirasi isareti (U+20BA), verilen noktaya ortalanir.
function Add-Lira($g, $cx, $cy, $size) {
  $path = New-Object System.Drawing.Drawing2D.GraphicsPath
  $family = New-Object System.Drawing.FontFamily('Segoe UI')
  $path.AddString([string][char]0x20BA, $family, 1, [single]$size,
    (New-Object System.Drawing.PointF(0, 0)), [System.Drawing.StringFormat]::GenericTypographic)
  $box = $path.GetBounds()
  $m = New-Object System.Drawing.Drawing2D.Matrix
  $m.Translate(($cx - $box.X - $box.Width / 2), ($cy - $box.Y - $box.Height / 2))
  $path.Transform($m)
  $g.FillPath((New-Object System.Drawing.SolidBrush((New-Color '5C4310'))), $path)
}

function Add-Coin($g, $cx, $cy, $r, $symbol) {
  $shadow = New-Object System.Drawing.SolidBrush((New-Color '000000' 55))
  $g.FillEllipse($shadow, [single]($cx - $r), [single]($cy - $r + 16), [single](2 * $r), [single](2 * $r))
  $g.FillEllipse((New-Gradient ($cy - $r) ($cy + $r) 'F4DC95' 'B68B32'),
    [single]($cx - $r), [single]($cy - $r), [single](2 * $r), [single](2 * $r))
  $i = $r * 0.80
  $g.FillEllipse((New-Gradient ($cy - $i) ($cy + $i) 'C99F45' 'E9CB77'),
    [single]($cx - $i), [single]($cy - $i), [single](2 * $i), [single](2 * $i))
  $rim = New-Object System.Drawing.Pen((New-Color '7A5A17' 150), 6)
  $g.DrawEllipse($rim, [single]($cx - $r), [single]($cy - $r), [single](2 * $r), [single](2 * $r))
  if ($symbol) { Add-Lira $g $cx ($cy + $r * 0.37) ($r * 0.86) }
}

# Yastigin altinda uc sikke (1024 x 1024 duzleminde).
function Add-Art($g) {
  Add-Coin $g 284 632 160 $false
  Add-Coin $g 740 632 160 $false
  Add-Coin $g 512 668 210 $true
  Add-Pillow $g 512 392 340 204 46
}

function New-Graphics($bmp) {
  $g = [System.Drawing.Graphics]::FromImage($bmp)
  $g.SmoothingMode = 'AntiAlias'
  $g.InterpolationMode = 'HighQualityBicubic'
  $g.PixelOffsetMode = 'HighQuality'
  $g
}

function Resize-Image($source, [int]$size, $format) {
  $bmp = New-Object System.Drawing.Bitmap($size, $size, $format)
  $g = New-Graphics $bmp
  $wrap = New-Object System.Drawing.Imaging.ImageAttributes
  $wrap.SetWrapMode([System.Drawing.Drawing2D.WrapMode]::TileFlipXY)
  $g.DrawImage($source, (New-Object System.Drawing.Rectangle(0, 0, $size, $size)),
    0, 0, $source.Width, $source.Height, [System.Drawing.GraphicsUnit]::Pixel, $wrap)
  $g.Dispose()
  , $bmp
}

function Save-Png($bmp, $path) {
  $bmp.Save($path, [System.Drawing.Imaging.ImageFormat]::Png)
  $bmp.Dispose()
}

$rgb = [System.Drawing.Imaging.PixelFormat]::Format24bppRgb
$rgba = [System.Drawing.Imaging.PixelFormat]::Format32bppArgb

# Tam kare simge. App Store saydamlik kanali kabul etmez, bu yuzden 24 bit.
$full = New-Object System.Drawing.Bitmap(1024, 1024, $rgb)
$g = New-Graphics $full
$g.FillRectangle((New-Gradient 0 1024 '175244' '092A22'), 0, 0, 1024, 1024)
Add-Art $g
$g.Dispose()

# iOS: boyutlar Contents.json'dan okunur.
$iosDir = Join-Path $root 'ios\Runner\Assets.xcassets\AppIcon.appiconset'
$contents = Get-Content -Raw (Join-Path $iosDir 'Contents.json') | ConvertFrom-Json
foreach ($entry in $contents.images) {
  $points = [double]::Parse($entry.size.Split('x')[0], [Globalization.CultureInfo]::InvariantCulture)
  $scale = [int]$entry.scale.TrimEnd('x')
  Save-Png (Resize-Image $full ([int]($points * $scale)) $rgb) (Join-Path $iosDir $entry.filename)
}

# Android 8 ve sonrasi uyarlanabilir simge: saydam on katman. Cizim, her maskede
# gorunen orta daireye sigacak kadar kucultulur.
$front = New-Object System.Drawing.Bitmap(1024, 1024, $rgba)
$g = New-Graphics $front
$g.TranslateTransform(512, 512)
$g.ScaleTransform(0.60, 0.60)
$g.TranslateTransform(-512, -522)
Add-Art $g
$g.Dispose()

# Eski Android: koseleri yuvarlatilmis kare.
$legacy = New-Object System.Drawing.Bitmap(1024, 1024, $rgba)
$g = New-Graphics $legacy
$d = 320
$round = New-Object System.Drawing.Drawing2D.GraphicsPath
$round.AddArc(0, 0, $d, $d, 180, 90)
$round.AddArc((1024 - $d), 0, $d, $d, 270, 90)
$round.AddArc((1024 - $d), (1024 - $d), $d, $d, 0, 90)
$round.AddArc(0, (1024 - $d), $d, $d, 90, 90)
$round.CloseFigure()
$g.FillPath((New-Object System.Drawing.TextureBrush($full)), $round)
$g.Dispose()

$densities = @{ mdpi = 1.0; hdpi = 1.5; xhdpi = 2.0; xxhdpi = 3.0; xxxhdpi = 4.0 }
foreach ($name in $densities.Keys) {
  $dir = Join-Path $root "android\app\src\main\res\mipmap-$name"
  $f = $densities[$name]
  Save-Png (Resize-Image $legacy ([int](48 * $f)) $rgba) (Join-Path $dir 'ic_launcher.png')
  Save-Png (Resize-Image $front ([int](108 * $f)) $rgba) (Join-Path $dir 'ic_launcher_foreground.png')
}

$full.Dispose(); $front.Dispose(); $legacy.Dispose()
