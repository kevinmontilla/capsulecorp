Add-Type -AssemblyName System.Drawing

function Upscale-Image($srcPath, $destPath, $w, $h) {
    $src = [System.Drawing.Bitmap]::FromFile($srcPath)
    $dest = New-Object System.Drawing.Bitmap($w, $h, [System.Drawing.Imaging.PixelFormat]::Format32bppArgb)
    $g = [System.Drawing.Graphics]::FromImage($dest)
    $g.InterpolationMode = [System.Drawing.Drawing2D.InterpolationMode]::HighQualityBicubic
    $g.SmoothingMode = [System.Drawing.Drawing2D.SmoothingMode]::HighQuality
    $g.PixelOffsetMode = [System.Drawing.Drawing2D.PixelOffsetMode]::HighQuality
    $g.CompositingQuality = [System.Drawing.Drawing2D.CompositingQuality]::HighQuality

    $g.DrawImage($src, 0, 0, $w, $h)
    $g.Dispose()
    $src.Dispose()

    $dest.Save($destPath, [System.Drawing.Imaging.ImageFormat]::Png)
    $dest.Dispose()
    Write-Host "Created $destPath ($w x $h)"
}

Upscale-Image "C:\Users\kevin\.gemini\antigravity-ide\brain\8960f598-f3dd-4966-b750-830a6162f1eb\capsule_ship_interior_hd_1788617342047.jpg" "c:\Users\kevin\Documents\DEV\CAPSULECORP\assets\images\ship_cockpit.png" 1536 2752

Upscale-Image "C:\Users\kevin\.gemini\antigravity-ide\brain\8960f598-f3dd-4966-b750-830a6162f1eb\capsule_subterranean_core_1788617421975.jpg" "c:\Users\kevin\Documents\DEV\CAPSULECORP\assets\images\ship_lower_deck.png" 1536 2752
