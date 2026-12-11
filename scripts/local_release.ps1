param(
    [ValidateSet('Build','Publish')]
    [string]$Mode = 'Build',
    [string]$PreviousTag = ''
)
$ErrorActionPreference = 'Stop'
$repo = Split-Path $PSScriptRoot -Parent
$private = Join-Path $env:LOCALAPPDATA 'ForestsOfHell\Release'
$secureFile = Join-Path $private 'signing-password.dpapi'
$configFile = Join-Path $private 'release-config.json'
if (!(Test-Path -LiteralPath $secureFile) -or !(Test-Path -LiteralPath $configFile)) {
    throw 'Private signing setup unavailable. Do not create replacement signing keys.'
}
$config = Get-Content -LiteralPath $configFile -Raw | ConvertFrom-Json
if (!(Test-Path -LiteralPath $config.keystore)) {
    throw 'Original production Android signing key is missing.'
}
$secure = Get-Content -LiteralPath $secureFile -Raw | ConvertTo-SecureString
$bstr = [IntPtr]::Zero
try {
    $bstr = [Runtime.InteropServices.Marshal]::SecureStringToBSTR($secure)
    $env:FOH_ANDROID_STOREPASS = [Runtime.InteropServices.Marshal]::PtrToStringBSTR($bstr)
    $env:FOH_RELEASE_KEYSTORE = [string]$config.keystore
    $env:GODOT = Join-Path (Split-Path $repo -Parent) 'Local Toolchain\Godot451\Godot_v4.5.1-stable_win64.exe'
    $env:JAVA_HOME = 'C:\Program Files\Eclipse Adoptium\jdk-17.0.21.10002-hotspot'
    $env:FOH_ANDROID_SDK = Join-Path $env:LOCALAPPDATA 'Android\Sdk'
    $env:PATH = "$($env:JAVA_HOME)\bin;$($env:PATH)"
    Push-Location $repo
    try {
        $parameters = @('--mode',$Mode.ToLowerInvariant())
        if ($PreviousTag) { $parameters += @('--previous-tag',$PreviousTag) }
        & python (Join-Path $repo 'scripts\local_release.py') @parameters
        $exit = $LASTEXITCODE
        if ($exit -ne 0) { throw "Local-first release pipeline failed (exit $exit). No release should be marked complete." }
    } finally {
        Pop-Location
    }
} finally {
    if ($bstr -ne [IntPtr]::Zero) {[Runtime.InteropServices.Marshal]::ZeroFreeBSTR($bstr)}
    Remove-Item Env:\FOH_ANDROID_STOREPASS -ErrorAction SilentlyContinue
    Remove-Item Env:\FOH_RELEASE_KEYSTORE -ErrorAction SilentlyContinue
}
