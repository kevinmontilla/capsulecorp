Add-Type -AssemblyName System.Drawing

$topPath = "C:\Users\kevin\.gemini\antigravity-ide\brain\8960f598-f3dd-4966-b750-830a6162f1eb\capsule_ship_interior_hd_1788617342047.jpg"
$botPath = "C:\Users\kevin\.gemini\antigravity-ide\brain\8960f598-f3dd-4966-b750-830a6162f1eb\capsule_subterranean_core_1788617421975.jpg"

$top = [System.Drawing.Bitmap]::FromFile($topPath)
$bot = [System.Drawing.Bitmap]::FromFile($botPath)

Write-Host "Top size: $($top.Width) x $($top.Height)"
Write-Host "Bot size: $($bot.Width) x $($bot.Height)"

# We want an ultra-tall continuous background:
# Target width: 1536
# Top height: 2752
# Bottom height: 2000
$targetW = 1536
$topH = [int]($top.Height * ($targetW / $top.Width))
$botH = [int]($bot.Height * ($targetW / $bot.Width))

Write-Host "Scaled Top: $targetW x $topH"
Write-Host "Scaled Bot: $targetW x $botH"

$top.Dispose()
$bot.Dispose()
