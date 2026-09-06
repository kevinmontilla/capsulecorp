Add-Type -AssemblyName System.Drawing
$img = [System.Drawing.Image]::FromFile('C:\Users\kevin\.gemini\antigravity-ide\brain\8960f598-f3dd-4966-b750-830a6162f1eb\capsule_ship_interior_hd_1788617342047.jpg')
Write-Host "Width: $($img.Width), Height: $($img.Height)"
$img.Dispose()
