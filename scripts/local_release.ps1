param(
    [switch]$Publish,
    [switch]$VerifyOnly,
    [string]$PreviousTag,
    [switch]$SkipPackagedGate,
    [switch]$SkipSigning
)
$ErrorActionPreference = 'Stop'
if($Publish -and $VerifyOnly){throw 'Choose Publish OR VerifyOnly'}
$root=Split-Path -Parent $PSScriptRoot
$godot='G:\ChatGPT Projects\Forests of Hell\Local Toolchain\Godot451\Godot_v4.5.1-stable_win64.exe'
$java=Get-ChildItem 'C:\Program Files\Eclipse Adoptium' -Directory -ErrorAction Stop |
  Where-Object {Test-Path (Join-Path $_.FullName 'bin\java.exe')}|Select-Object -First 1 -ExpandProperty FullName
$sdk=Join-Path $env:LOCALAPPDATA 'Android\Sdk'
$python=Join-Path $env:LOCALAPPDATA 'Programs\Python\Python311\python.exe'
foreach($file in @($godot,(Join-Path $java 'bin\java.exe'),(Join-Path $sdk 'build-tools\35.0.0\apksigner.bat'),$python)){
    if(-not (Test-Path $file)){throw "Required local build tool missing: $file"}
}
$env:GODOT=$godot
$env:JAVA_HOME=$java
$env:ANDROID_HOME=$sdk
$env:ANDROID_SDK_ROOT=$sdk
$env:PATH=(Join-Path $java 'bin')+';'+$env:PATH
$env:PATH=(Join-Path $sdk 'platform-tools')+';'+$env:PATH
Set-Location $root
$argsList=@('scripts/local_release.py')
if($Publish){$argsList+='--publish'}else{$argsList+='--verify-only'}
if($PreviousTag){$argsList+=@('--previous-tag',$PreviousTag)}
if($SkipPackagedGate){$argsList+='--skip-packaged-gate'}
if($SkipSigning){$argsList+='--skip-signing'}
Write-Output "LOCAL_RELEASE_START $(Get-Date -Format o) $(if($Publish){'PUBLISH'}else{'VERIFY'})"
& $python @argsList
$code=$LASTEXITCODE
Write-Output "LOCAL_RELEASE_EXIT=$code $(Get-Date -Format o)"
exit $code
