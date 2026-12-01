# App Store saydamlik (alfa) kanali olan ekran goruntusunu kabul etmez.
# docs/magaza/ekran-goruntuleri altindaki PNG'leri 24 bit RGB olarak yeniden yazar.
$ErrorActionPreference = 'Stop'
Add-Type -AssemblyName System.Drawing

$dir = Join-Path (Split-Path -Parent $PSScriptRoot) 'docs\magaza\ekran-goruntuleri'
foreach ($file in Get-ChildItem $dir -Filter *.png) {
  $source = [System.Drawing.Image]::FromFile($file.FullName)
  $flat = New-Object System.Drawing.Bitmap($source.Width, $source.Height, [System.Drawing.Imaging.PixelFormat]::Format24bppRgb)
  $g = [System.Drawing.Graphics]::FromImage($flat)
  $g.Clear([System.Drawing.Color]::White)
  $g.DrawImage($source, 0, 0, $source.Width, $source.Height)
  $g.Dispose()
  $source.Dispose()
  $temp = "$($file.FullName).tmp"
  $flat.Save($temp, [System.Drawing.Imaging.ImageFormat]::Png)
  $flat.Dispose()
  Move-Item -Force $temp $file.FullName
}
