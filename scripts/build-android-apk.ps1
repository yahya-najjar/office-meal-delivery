$ErrorActionPreference = 'Stop'

$root = Split-Path -Parent $PSScriptRoot
$appDir = Join-Path $root 'flutter_app'
$distDir = Join-Path $root 'dist'
$flutter = if (Test-Path 'C:\src\flutter\bin\flutter.bat') { 'C:\src\flutter\bin\flutter.bat' } else { 'flutter' }

if (Test-Path 'C:\src\jdk-17') { $env:JAVA_HOME = 'C:\src\jdk-17' }
if (Test-Path 'C:\src\android-sdk') {
  $env:ANDROID_HOME = 'C:\src\android-sdk'
  $env:ANDROID_SDK_ROOT = 'C:\src\android-sdk'
}
$env:PATH = "C:\src\flutter\bin;C:\src\jdk-17\bin;C:\src\android-sdk\platform-tools;$env:PATH"

Set-Location $appDir

Write-Host '1) Building split Android Release APKs (arm64-v8a & armeabi-v7a)...' -ForegroundColor Cyan
& $flutter build apk --release --split-per-abi
if ($LASTEXITCODE -ne 0) { exit $LASTEXITCODE }

Write-Host '2) Building universal Android Release APK...' -ForegroundColor Cyan
& $flutter build apk --release
if ($LASTEXITCODE -ne 0) { exit $LASTEXITCODE }

New-Item -ItemType Directory -Force -Path $distDir | Out-Null
$apkOut = Join-Path $appDir 'build\app\outputs\flutter-apk'

$arm64Dst = Join-Path $distDir 'MealDelivery-Android-arm64.apk'
$armv7Dst = Join-Path $distDir 'MealDelivery-Android-armeabi-v7a.apk'
$univDst  = Join-Path $distDir 'MealDelivery-Android-universal.apk'

Copy-Item (Join-Path $apkOut 'app-arm64-v8a-release.apk') $arm64Dst -Force
Copy-Item (Join-Path $apkOut 'app-armeabi-v7a-release.apk') $armv7Dst -Force
Copy-Item (Join-Path $apkOut 'app-release.apk') $univDst -Force
Remove-Item (Join-Path $distDir 'MealDelivery-Android.apk') -ErrorAction SilentlyContinue

foreach ($f in @($arm64Dst, $armv7Dst, $univDst)) {
  $mb = [math]::Round((Get-Item $f).Length / 1MB, 2)
  Write-Host "  READY: $f ($mb MB)" -ForegroundColor Green
}
