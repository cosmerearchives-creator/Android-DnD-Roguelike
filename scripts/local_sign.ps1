param(
    [Parameter(Mandatory=$true)][string]$ExpectedVersion,
    [Parameter(Mandatory=$true)][string]$ExpectedCode
)
$ErrorActionPreference = 'Stop'
$root = Split-Path -Parent $PSScriptRoot
$sdk = Join-Path $env:LOCALAPPDATA 'Android\Sdk\build-tools\35.0.0'
$keyDir = Join-Path $env:LOCALAPPDATA 'ForestsOfHell\SigningRecovery'
$keyPath = Join-Path $keyDir 'forests-production-signing.p12'
$credential = Join-Path $keyDir 'signing-password.dpapi'
$expectedCert = 'e445401a6b3e1125c3096c415d6d92d068ec38f3ba6e3a4bf3cc0f701fcf587c'
$unsigned = Join-Path $root 'dist\unsigned.apk'
$aligned = Join-Path $root 'dist\aligned.apk'
$signed = Join-Path $root 'dist\Android-DnD-Roguelike.apk'
foreach($file in @($keyPath,$credential,$unsigned,(Join-Path $sdk 'zipalign.exe'),(Join-Path $sdk 'apksigner.bat'),(Join-Path $sdk 'aapt.exe'))) {
    if(-not (Test-Path -LiteralPath $file)) { throw "Required local signing input unavailable: $file" }
}
$jdk = Get-ChildItem 'C:\Program Files\Eclipse Adoptium' -Directory -ErrorAction Stop |
    Where-Object {Test-Path (Join-Path $_.FullName 'bin\java.exe')} |Select-Object -First 1 -ExpandProperty FullName
if(-not $jdk) {throw 'JDK 17 missing'}
$env:JAVA_HOME=$jdk
$env:PATH=(Join-Path $jdk 'bin')+';'+$env:PATH
$secure=(Get-Content -LiteralPath $credential -Raw | ConvertTo-SecureString)
$ptr=[Runtime.InteropServices.Marshal]::SecureStringToBSTR($secure)
try {
    $env:ANDROID_SIGNING_PASSWORD=[Runtime.InteropServices.Marshal]::PtrToStringBSTR($ptr)
} finally {
    [Runtime.InteropServices.Marshal]::ZeroFreeBSTR($ptr)
}
try {
    & (Join-Path $sdk 'zipalign.exe') -P 16 -f 4 $unsigned $aligned
    if($LASTEXITCODE -ne 0){throw 'zipalign failed'}
    & (Join-Path $sdk 'apksigner.bat') sign --ks $keyPath --ks-type PKCS12 --ks-pass env:ANDROID_SIGNING_PASSWORD --out $signed $aligned
    if($LASTEXITCODE -ne 0){throw 'apksigner failed'}
    $signature = & (Join-Path $sdk 'apksigner.bat') verify --print-certs $signed
    if($LASTEXITCODE -ne 0){throw 'APK signature verification failed'}
    if(-not ($signature -contains ("Signer #1 certificate SHA-256 digest: "+$expectedCert))) {
        throw 'APK signer does not match existing production Android installs'
    }
    $badging=& (Join-Path $sdk 'aapt.exe') dump badging $signed
    if($LASTEXITCODE -ne 0){throw 'Android package metadata inspection failed'}
    $expectedMetadata="package: name='com.cosmerearchives.dndroguelike' versionCode='$ExpectedCode' versionName='$ExpectedVersion'"
    if(-not ($badging | Where-Object { $_.StartsWith($expectedMetadata) })) {
        throw 'Android package name/version mismatch'
    }
    Write-Output "LOCAL_PRODUCTION_ANDROID_SIGNING_OK version=$ExpectedVersion code=$ExpectedCode certificate=$expectedCert"
} finally {
    Remove-Item Env:ANDROID_SIGNING_PASSWORD -ErrorAction SilentlyContinue
}
