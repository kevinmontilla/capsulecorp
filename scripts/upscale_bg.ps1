Add-Type -AssemblyName System.Drawing

$srcPath = "C:\Users\kevin\.gemini\antigravity-ide\brain\8960f598-f3dd-4966-b750-830a6162f1eb\capsule_ship_interior_hd_1788617342047.jpg"
$destPath = "c:\Users\kevin\Documents\DEV\CAPSULECORP\assets\images\ship_cockpit.png"

$src = [System.Drawing.Bitmap]::FromFile($srcPath)
$newW = $src.Width * 2
$newH = $src.Height * 2

$dest = New-Object System.Drawing.Bitmap($newW, $newH, [System.Drawing.Imaging.PixelFormat]::Format32bppArgb)
$g = [System.Drawing.Graphics]::FromImage($dest)
$g.InterpolationMode = [System.Drawing.Drawing2D.InterpolationMode]::HighQualityBicubic
$g.SmoothingMode = [System.Drawing.Drawing2D.SmoothingMode]::HighQuality
$g.PixelOffsetMode = [System.Drawing.Drawing2D.PixelOffsetMode]::HighQuality
$g.CompositingQuality = [System.Drawing.Drawing2D.CompositingQuality]::HighQuality

$g.DrawImage($src, 0, 0, $newW, $newH)
$g.Dispose()
$src.Dispose()

$dest.Save($destPath, [System.Drawing.Imaging.ImageFormat]::Png)
$dest.Dispose()

Write-Host "Saved upscaled background to $destPath ($newW x $newH)"
