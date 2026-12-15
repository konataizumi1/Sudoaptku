param([switch]$Initialize)
$ErrorActionPreference = 'Stop'
$folder = Join-Path $HOME '.android/sudoaptku'
$env:SUDOAPTKU_STORE = Join-Path $folder 'release.p12'
$secret = Join-Path $folder 'password.dpapi'
if ($Initialize) {
    if ((Test-Path $env:SUDOAPTKU_STORE) -or (Test-Path $secret)) { throw 'Signing identity already exists' }
    New-Item -ItemType Directory -Force $folder | Out-Null
    $bytes = [Security.Cryptography.RandomNumberGenerator]::GetBytes(36)
    $secure = ConvertTo-SecureString ([Convert]::ToBase64String($bytes)) -AsPlainText -Force
    ConvertFrom-SecureString $secure | Set-Content $secret
}
try {
    $credential = [PSCredential]::new('sudoaptku', (Get-Content $secret | ConvertTo-SecureString))
    $env:SUDOAPTKU_PASSWORD = $credential.GetNetworkCredential().Password
    if ($Initialize) {
        keytool -genkeypair -alias sudoaptku -storetype PKCS12 -keystore $env:SUDOAPTKU_STORE -storepass:env SUDOAPTKU_PASSWORD -keyalg RSA -keysize 3072 -validity 12000 -dname 'CN=Sudoaptku'
        if ($LASTEXITCODE) { throw 'Signing key creation failed' }
    }
    if (!(Test-Path $env:SUDOAPTKU_STORE)) { throw 'Missing release key' }
    flutter build apk --release --no-pub
    if ($LASTEXITCODE) { throw 'APK build failed' }
    $apk = 'build/app/outputs/flutter-apk/app-release.apk'
    $signer = Get-ChildItem "$env:ANDROID_HOME/build-tools/*/apksigner.bat" | Sort-Object FullName -Descending | Select-Object -First 1
    & $signer.FullName verify --print-certs $apk
    if ($LASTEXITCODE) { throw 'APK verification failed' }
    New-Item -ItemType Directory -Force dist | Out-Null
    Copy-Item $apk dist/Sudoaptku-v0.2.1-android.apk
} finally {
    Remove-Item Env:SUDOAPTKU_PASSWORD -ErrorAction SilentlyContinue
}
