Add-Type -AssemblyName System.Drawing

$src = [System.Drawing.Bitmap]::FromFile("c:\Users\kevin\Documents\DEV\CAPSULECORP\assets\images\ship_cockpit.png")

$jpegCodec = [System.Drawing.Imaging.ImageCodecInfo]::GetImageEncoders() | Where-Object { $_.MimeType -eq "image/jpeg" }
$encoderParams = New-Object System.Drawing.Imaging.EncoderParameters(1)
$encoderParams.Param[0] = New-Object System.Drawing.Imaging.EncoderParameter([System.Drawing.Imaging.Encoder]::Quality, 92)

$destPath = "c:\Users\kevin\Documents\DEV\CAPSULECORP\assets\images\ship_cockpit.jpg"
$src.Save($destPath, $jpegCodec, $encoderParams)

$src.Dispose()
$encoderParams.Dispose()

$s = (Get-Item $destPath).Length / 1MB
Write-Host "Created JPEG at $destPath - $([math]::Round($s, 2)) MB"
