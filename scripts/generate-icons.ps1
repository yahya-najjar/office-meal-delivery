param(
  [string]$SourceImage = 'c:\Users\Yahya\Documents\food\flutter_app\assets\images\app_icon.png'
)

$ErrorActionPreference = 'Stop'
Add-Type -AssemblyName System.Drawing

$root = Split-Path -Parent $PSScriptRoot
$appDir = Join-Path $root 'flutter_app'

function New-ResizedBitmap {
  param(
    [System.Drawing.Image]$Src,
    [int]$Size,
    [double]$RoundRadiusRatio = 0.0,
    [double]$InnerScale = 1.0,
    [System.Drawing.Color]$BgColor = [System.Drawing.Color]::Transparent
  )
  $bmp = New-Object System.Drawing.Bitmap($Size, $Size, [System.Drawing.Imaging.PixelFormat]::Format32bppArgb)
  $g = [System.Drawing.Graphics]::FromImage($bmp)
  $g.SmoothingMode = [System.Drawing.Drawing2D.SmoothingMode]::HighQuality
  $g.InterpolationMode = [System.Drawing.Drawing2D.InterpolationMode]::HighQualityBicubic
  $g.PixelOffsetMode = [System.Drawing.Drawing2D.PixelOffsetMode]::HighQuality
  $g.CompositingQuality = [System.Drawing.Drawing2D.CompositingQuality]::HighQuality

  $g.Clear($BgColor)

  if ($RoundRadiusRatio -gt 0) {
    $path = New-Object System.Drawing.Drawing2D.GraphicsPath
    $r = [float]($Size * $RoundRadiusRatio)
    $d = $r * 2
    $path.AddArc(0, 0, $d, $d, 180, 90)
    $path.AddArc($Size - $d, 0, $d, $d, 270, 90)
    $path.AddArc($Size - $d, $Size - $d, $d, $d, 0, 90)
    $path.AddArc(0, $Size - $d, $d, $d, 90, 90)
    $path.CloseFigure()
    $g.SetClip($path)
    $path.Dispose()
  }

  $drawSize = [int][math]::Round($Size * $InnerScale)
  $offset = [int][math]::Round(($Size - $drawSize) / 2.0)
  $destRect = New-Object System.Drawing.Rectangle($offset, $offset, $drawSize, $drawSize)
  $g.DrawImage($Src, $destRect, 0, 0, $Src.Width, $Src.Height, [System.Drawing.GraphicsUnit]::Pixel)
  $g.Dispose()
  return $bmp
}

function Save-MultiResIco {
  param(
    [System.Drawing.Image]$Src,
    [string]$OutPath,
    [int[]]$Sizes = @(16, 24, 32, 48, 64, 128, 256)
  )
  $frames = @()
  foreach ($sz in $Sizes) {
    $bmp = New-ResizedBitmap -Src $Src -Size $sz -RoundRadiusRatio 0.20 -InnerScale 1.0
    $ms = New-Object System.IO.MemoryStream
    $bmp.Save($ms, [System.Drawing.Imaging.ImageFormat]::Png)
    $frames += [PSCustomObject]@{ Size = $sz; Bytes = $ms.ToArray() }
    $ms.Dispose()
    $bmp.Dispose()
  }

  $fs = [System.IO.File]::Create($OutPath)
  $bw = New-Object System.IO.BinaryWriter($fs)
  # ICONDIR header (6 bytes)
  $bw.Write([UInt16]0)             # Reserved
  $bw.Write([UInt16]1)             # Type = 1 (ICO)
  $bw.Write([UInt16]$frames.Count) # Count

  $offset = 6 + (16 * $frames.Count)
  foreach ($f in $frames) {
    $dim = if ($f.Size -ge 256) { [byte]0 } else { [byte]$f.Size }
    $bw.Write($dim)                # Width
    $bw.Write($dim)                # Height
    $bw.Write([byte]0)             # ColorCount
    $bw.Write([byte]0)             # Reserved
    $bw.Write([UInt16]1)           # Planes
    $bw.Write([UInt16]32)          # BitCount
    $bw.Write([UInt32]$f.Bytes.Length)
    $bw.Write([UInt32]$offset)
    $offset += $f.Bytes.Length
  }

  foreach ($f in $frames) {
    $bw.Write($f.Bytes)
  }

  $bw.Flush()
  $bw.Dispose()
  $fs.Dispose()
}

$src = [System.Drawing.Image]::FromFile($SourceImage)
try {
  $emeraldBg = [System.Drawing.Color]::FromArgb(255, 6, 66, 57)

  # 1) Windows multi-resolution ICO
  $winIco = Join-Path $appDir 'windows\runner\resources\app_icon.ico'
  Save-MultiResIco -Src $src -OutPath $winIco
  Write-Host "Wrote Windows ICO: $winIco" -ForegroundColor Green

  # 2) Android legacy mipmaps (slightly rounded square for older launchers)
  $androidMipmaps = @{
    'mipmap-mdpi'    = 48
    'mipmap-hdpi'    = 72
    'mipmap-xhdpi'   = 96
    'mipmap-xxhdpi'  = 144
    'mipmap-xxxhdpi' = 192
  }
  foreach ($entry in $androidMipmaps.GetEnumerator()) {
    $out = Join-Path $appDir "android\app\src\main\res\$($entry.Key)\ic_launcher.png"
    $bmp = New-ResizedBitmap -Src $src -Size $entry.Value -RoundRadiusRatio 0.18 -InnerScale 1.0
    $bmp.Save($out, [System.Drawing.Imaging.ImageFormat]::Png)
    $bmp.Dispose()
  }

  # 3) Android 8+ Adaptive Icon: seamless radial emerald background + cleanly circular-clipped golden medallion foreground
  $anydpiDir = Join-Path $appDir 'android\app\src\main\res\mipmap-anydpi-v26'
  $drawableDir = Join-Path $appDir 'android\app\src\main\res\drawable-nodpi'
  New-Item -ItemType Directory -Force -Path $anydpiDir, $drawableDir | Out-Null

  # Smooth radial emerald gradient background (432x432)
  $bgBmp = New-Object System.Drawing.Bitmap(432, 432, [System.Drawing.Imaging.PixelFormat]::Format32bppArgb)
  $bgG = [System.Drawing.Graphics]::FromImage($bgBmp)
  $bgG.SmoothingMode = [System.Drawing.Drawing2D.SmoothingMode]::HighQuality
  $bgBrush = New-Object System.Drawing.Drawing2D.LinearGradientBrush(
    (New-Object System.Drawing.Point(0, 0)),
    (New-Object System.Drawing.Point(432, 432)),
    [System.Drawing.Color]::FromArgb(255, 12, 79, 68),
    [System.Drawing.Color]::FromArgb(255, 3, 27, 23)
  )
  $bgG.FillRectangle($bgBrush, 0, 0, 432, 432)
  $bgBrush.Dispose()
  $bgG.Dispose()
  $bgBmp.Save((Join-Path $drawableDir 'ic_launcher_background.png'), [System.Drawing.Imaging.ImageFormat]::Png)
  $bgBmp.Dispose()

  # Circular medallion foreground clipped tightly to the gold ring (outer ring sits at ~13% inset in source image)
  $fgSize = 432
  $fgBmp = New-Object System.Drawing.Bitmap($fgSize, $fgSize, [System.Drawing.Imaging.PixelFormat]::Format32bppArgb)
  $fgG = [System.Drawing.Graphics]::FromImage($fgBmp)
  $fgG.SmoothingMode = [System.Drawing.Drawing2D.SmoothingMode]::HighQuality
  $fgG.InterpolationMode = [System.Drawing.Drawing2D.InterpolationMode]::HighQualityBicubic
  $fgG.Clear([System.Drawing.Color]::Transparent)

  # Crop source slightly around the gold circle (12.5% margin -> 75% center square) and draw as a crisp 286px circle (66% safe zone)
  $srcCropMargin = [int][math]::Round($src.Width * 0.13)
  $srcCropSize = $src.Width - (2 * $srcCropMargin)
  $medallionSize = 284
  $medallionOffset = [int](($fgSize - $medallionSize) / 2)

  $circlePath = New-Object System.Drawing.Drawing2D.GraphicsPath
  $circlePath.AddEllipse($medallionOffset, $medallionOffset, $medallionSize, $medallionSize)
  $fgG.SetClip($circlePath)
  $fgG.DrawImage(
    $src,
    (New-Object System.Drawing.Rectangle($medallionOffset, $medallionOffset, $medallionSize, $medallionSize)),
    $srcCropMargin, $srcCropMargin, $srcCropSize, $srcCropSize,
    [System.Drawing.GraphicsUnit]::Pixel
  )
  $circlePath.Dispose()
  $fgG.Dispose()
  $fgBmp.Save((Join-Path $drawableDir 'ic_launcher_foreground.png'), [System.Drawing.Imaging.ImageFormat]::Png)
  $fgBmp.Dispose()

  Set-Content -Path (Join-Path $anydpiDir 'ic_launcher.xml') -Encoding UTF8 -Value @'
<?xml version="1.0" encoding="utf-8"?>
<adaptive-icon xmlns:android="http://schemas.android.com/apk/res/android">
    <background android:drawable="@drawable/ic_launcher_background" />
    <foreground android:drawable="@drawable/ic_launcher_foreground" />
</adaptive-icon>
'@
  Write-Host 'Wrote Android mipmaps + seamless Adaptive Icon' -ForegroundColor Green

  # 4) Web favicon & PWA icons
  $fav = New-ResizedBitmap -Src $src -Size 64 -RoundRadiusRatio 0.20 -InnerScale 1.0
  $fav.Save((Join-Path $appDir 'web\favicon.png'), [System.Drawing.Imaging.ImageFormat]::Png)
  $fav.Dispose()

  foreach ($sz in @(192, 512)) {
    $iconBmp = New-ResizedBitmap -Src $src -Size $sz -RoundRadiusRatio 0.18 -InnerScale 1.0
    $iconBmp.Save((Join-Path $appDir "web\icons\Icon-$sz.png"), [System.Drawing.Imaging.ImageFormat]::Png)
    $iconBmp.Dispose()

    $maskBmp = New-ResizedBitmap -Src $src -Size $sz -RoundRadiusRatio 0.0 -InnerScale 1.0
    $maskBmp.Save((Join-Path $appDir "web\icons\Icon-maskable-$sz.png"), [System.Drawing.Imaging.ImageFormat]::Png)
    $maskBmp.Dispose()
  }
  Write-Host 'Wrote Web favicon & PWA icons' -ForegroundColor Green
} finally {
  $src.Dispose()
}
