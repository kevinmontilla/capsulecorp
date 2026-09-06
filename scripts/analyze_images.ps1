Add-Type -AssemblyName System.Drawing

$img1Path = "C:\Users\kevin\.gemini\antigravity-ide\brain\8960f598-f3dd-4966-b750-830a6162f1eb\.user_uploaded\media_1788561329572.png"
$img2Path = "C:\Users\kevin\.gemini\antigravity-ide\brain\8960f598-f3dd-4966-b750-830a6162f1eb\.user_uploaded\media_1788561331089.png"

$b1 = [System.Drawing.Bitmap]::FromFile($img1Path)
$b2 = [System.Drawing.Bitmap]::FromFile($img2Path)

Write-Host "Image 1 (Cockpit): $($b1.Width) x $($b1.Height)"
Write-Host "Image 2 (Lower Deck): $($b2.Width) x $($b2.Height)"

# In Image 1, find where red floor starts along center column (x = 236)
$redStart1 = -1
for ($y = 0; $y -lt $b1.Height; $y++) {
    $c = $b1.GetPixel(236, $y)
    if ($c.R -gt 150 -and $c.G -lt 80 -and $c.B -lt 80) {
        $redStart1 = $y
        break
    }
}
Write-Host "Image 1 Red Floor starts at y = $redStart1"

# In Image 2, find where red floor starts and where under-floor starts
$redStart2 = -1
for ($y = 0; $y -lt $b2.Height; $y++) {
    $c = $b2.GetPixel(236, $y)
    if ($c.R -gt 150 -and $c.G -lt 80 -and $c.B -lt 80) {
        $redStart2 = $y
        break
    }
}
Write-Host "Image 2 Red Floor starts at y = $redStart2"

$b1.Dispose()
$b2.Dispose()
