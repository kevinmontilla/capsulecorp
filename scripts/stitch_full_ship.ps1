Add-Type -AssemblyName System.Drawing

$topImg = [System.Drawing.Bitmap]::FromFile("C:\Users\kevin\.gemini\antigravity-ide\brain\8960f598-f3dd-4966-b750-830a6162f1eb\capsule_ship_interior_hd_1788617342047.jpg")
$botImg = [System.Drawing.Bitmap]::FromFile("C:\Users\kevin\.gemini\antigravity-ide\brain\8960f598-f3dd-4966-b750-830a6162f1eb\capsule_subterranean_core_1788617421975.jpg")

$w = 1536
$topH = [int]($topImg.Height * ($w / $topImg.Width)) # 2752
$botH = [int]($botImg.Height * ($w / $botImg.Width)) # 2752
$overlap = 200 # 200px blend

$totalH = $topH + $botH - $overlap # 5304px

$full = New-Object System.Drawing.Bitmap($w, $totalH, [System.Drawing.Imaging.PixelFormat]::Format32bppArgb)
$g = [System.Drawing.Graphics]::FromImage($full)
$g.InterpolationMode = [System.Drawing.Drawing2D.InterpolationMode]::HighQualityBicubic
$g.SmoothingMode = [System.Drawing.Drawing2D.SmoothingMode]::HighQuality

# Draw Top
$g.DrawImage($topImg, 0, 0, $w, $topH)

# Draw Bot below top with blend
# To blend smoothly, draw bottom image
$g.DrawImage($botImg, 0, ($topH - $overlap), $w, $botH)

# In the overlap region, we can apply a subtle dark vignette / gradient to make transition 100% natural
$brush = New-Object System.Drawing.Drawing2D.LinearGradientBrush(
    (New-Object System.Drawing.Point(0, ($topH - $overlap))),
    (New-Object System.Drawing.Point(0, $topH)),
    [System.Drawing.Color]::FromArgb(0, 11, 23, 29),
    [System.Drawing.Color]::FromArgb(200, 11, 23, 29)
)
$g.FillRectangle($brush, 0, ($topH - $overlap), $w, $overlap)
$brush.Dispose()

$g.Dispose()
$topImg.Dispose()
$botImg.Dispose()

$destPath = "c:\Users\kevin\Documents\DEV\CAPSULECORP\assets\images\ship_cockpit.png"
$full.Save($destPath, [System.Drawing.Imaging.ImageFormat]::Png)
$full.Dispose()

Write-Host "Created seamless continuous ship interior at $destPath ($w x $totalH)"
