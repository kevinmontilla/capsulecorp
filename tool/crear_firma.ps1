# Crea la firma del APK y la guarda en los secretos de GitHub. Se ejecuta una sola vez.
# Necesita Java (keytool) y GitHub CLI (gh) con la sesión iniciada.
$ErrorActionPreference = 'Stop'
$folder = Join-Path $HOME 'capsule-corp-firma'
$store = Join-Path $folder 'capsule.jks'
if (Test-Path $store) { throw "Ya existe una firma en $store. No la sustituyas: las copias instaladas dejarían de actualizarse." }
New-Item -ItemType Directory -Force $folder | Out-Null

$bytes = New-Object byte[] 24
[Security.Cryptography.RandomNumberGenerator]::Create().GetBytes($bytes)
$env:CAPSULE_PASS = ($bytes | ForEach-Object { $_.ToString('x2') }) -join ''
try {
    & keytool -genkeypair -keystore $store -storetype PKCS12 -alias capsule -keyalg RSA -keysize 2048 `
        -validity 10000 -dname 'CN=Capsule Corp Training' -storepass:env CAPSULE_PASS
    if ($LASTEXITCODE) { throw 'keytool ha fallado.' }
    [IO.File]::WriteAllText((Join-Path $folder 'clave.txt'), $env:CAPSULE_PASS)

    & gh secret set ANDROID_KEYSTORE_BASE64 --body ([Convert]::ToBase64String([IO.File]::ReadAllBytes($store)))
    if ($LASTEXITCODE) { throw 'No se pudo guardar la firma en GitHub.' }
    & gh secret set ANDROID_KEYSTORE_PASSWORD --body $env:CAPSULE_PASS
    if ($LASTEXITCODE) { throw 'No se pudo guardar la clave en GitHub.' }

    Write-Host "`nListo. Haz una copia de seguridad de ${folder}: sin ella no podrás actualizar la app."
    Write-Host 'Huella SHA-1, para activar el acceso con Google en Firebase:'
    & keytool -list -v -keystore $store -alias capsule -storepass:env CAPSULE_PASS | Select-String 'SHA1:'
} finally {
    Remove-Item Env:CAPSULE_PASS
}
