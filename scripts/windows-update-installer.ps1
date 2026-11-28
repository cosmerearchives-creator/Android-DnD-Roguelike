param(
  [Parameter(Mandatory=$true)][string]$GameExe,
  [Parameter(Mandatory=$true)][string]$ZipFile,
  [Parameter(Mandatory=$true)][int]$GamePid,
  [int]$LockWaitSeconds = 120,
  [switch]$NoRestart,
  [switch]$NoDialogs
)
$ErrorActionPreference = 'Stop'
$folder = Split-Path -Parent $GameExe
$stage = Join-Path $env:TEMP ('ForestsOfHell-Update-' + $GamePid)
$backupDir = Join-Path $folder ('.foh-update-backup-' + $GamePid)
$log = Join-Path (Split-Path -Parent $ZipFile) 'windows-update-log.txt'
$files = @('Forests-of-Hell-PC.exe', 'Forests-of-Hell-PC.pck')
$hasBackup = $false
$success = $false
$mutex = New-Object System.Threading.Mutex($false, 'Local\ForestsOfHellWindowsUpdater')
$owned = $false

function Wait-ForUnlock([string]$path, [int]$seconds) {
  if (!(Test-Path -LiteralPath $path)) { return }
  $deadline = (Get-Date).AddSeconds($seconds)
  while ($true) {
    $stream = $null
    try {
      $stream = [System.IO.File]::Open($path, [System.IO.FileMode]::Open, [System.IO.FileAccess]::ReadWrite, [System.IO.FileShare]::None)
      return
    } catch [System.IO.IOException] {
      if ((Get-Date) -ge $deadline) { throw ('Timed out waiting for Windows to release: ' + $path + '. Close all Forests of Hell windows; if the lock persists, restart Windows before retrying. The original files have not been replaced.') }
      Start-Sleep -Milliseconds 500
    } finally {
      if ($null -ne $stream) { $stream.Dispose() }
    }
  }
}

try {
  $owned = $mutex.WaitOne(0)
  if (!$owned) { throw 'Another Forests of Hell updater is already running.' }
  if (!(Test-Path -LiteralPath $ZipFile)) { throw 'Verified update ZIP is missing.' }
  if (Test-Path -LiteralPath $backupDir) { throw ('Previous update backup folder exists: ' + $backupDir + '; refusing to overwrite it.') }
  if (Test-Path -LiteralPath $stage) { throw ('Previous update staging folder exists: ' + $stage + '; refusing to overwrite it.') }

  # Stage and validate the new release before touching installed files.
  New-Item -ItemType Directory -Path $stage | Out-Null
  Expand-Archive -LiteralPath $ZipFile -DestinationPath $stage
  foreach ($name in $files) {
    if (!(Test-Path -LiteralPath (Join-Path $stage $name))) { throw ('Missing release file: ' + $name) }
  }

  $running = Get-Process -Id $GamePid -ErrorAction SilentlyContinue
  if ($running) { $running | Wait-Process -Timeout $LockWaitSeconds -ErrorAction Stop }
  # Many Godot releases change only the PCK. Avoid touching an unchanged
  # executable even when the Windows kernel still holds its image handle.
  $updateFiles = @()
  $originallyMissing = @()
  foreach ($name in $files) {
    $source = Join-Path $stage $name
    $target = Join-Path $folder $name
    $expected = (Get-FileHash -LiteralPath $source -Algorithm SHA256).Hash
    $actual = $null
    if (Test-Path -LiteralPath $target) {
      try { $actual = (Get-FileHash -LiteralPath $target -Algorithm SHA256 -ErrorAction Stop).Hash }
      catch { $actual = $null } # A read lock means we cannot prove it is unchanged.
    } else { $originallyMissing += $name }
    if ($null -eq $actual -or $actual -ne $expected) { $updateFiles += $name }
  }
  # Check exclusive handles only for files that actually need replacement.
  foreach ($name in $updateFiles) {
    Wait-ForUnlock (Join-Path $folder $name) $LockWaitSeconds
  }
  if ($updateFiles.Count -gt 0) {
    New-Item -ItemType Directory -Path $backupDir | Out-Null
    $hasBackup = $true
    foreach ($name in $updateFiles) {
      $target = Join-Path $folder $name
      if (Test-Path -LiteralPath $target) {
        Copy-Item -LiteralPath $target -Destination (Join-Path $backupDir $name) -ErrorAction Stop
      }
    }
  }

  try {
    foreach ($name in $updateFiles) {
      $source = Join-Path $stage $name
      $target = Join-Path $folder $name
      # A second game instance can start after the original process exits.
      Wait-ForUnlock $target $LockWaitSeconds
      Copy-Item -LiteralPath $source -Destination $target -Force -ErrorAction Stop
      $expected = (Get-FileHash -LiteralPath $source -Algorithm SHA256).Hash
      $actual = (Get-FileHash -LiteralPath $target -Algorithm SHA256).Hash
      if ($actual -ne $expected) { throw ('Installed file checksum does not match release: ' + $name) }
    }
    foreach ($name in $files) {
      $expected = (Get-FileHash -LiteralPath (Join-Path $stage $name) -Algorithm SHA256).Hash
      $actual = (Get-FileHash -LiteralPath (Join-Path $folder $name) -Algorithm SHA256).Hash
      if ($actual -ne $expected) { throw ('Final installed checksum does not match release: ' + $name) }
    }
  } catch {
    $reason = $_.Exception.Message
    $rollbackErrors = @()
    foreach ($name in $files) {
      $backup = Join-Path $backupDir $name
      $target = Join-Path $folder $name
      if (Test-Path -LiteralPath $backup) {
        try {
          Wait-ForUnlock $target $LockWaitSeconds
          Copy-Item -LiteralPath $backup -Destination $target -Force -ErrorAction Stop
        } catch {
          $rollbackErrors += ($name + ': ' + $_.Exception.Message)
        }
      }
    }
    if ($rollbackErrors.Count -gt 0) {
      throw ($reason + '; rollback incomplete. Original backups retained at ' + $backupDir + '. Details: ' + ($rollbackErrors -join '; '))
    }
    throw ($reason + '; original installation restored from ' + $backupDir)
  }
  $success = $true
  ('Installed at ' + (Get-Date) + ' from ' + $ZipFile) | Set-Content -LiteralPath $log
  if (!$NoRestart) { Start-Process -FilePath $GameExe -WorkingDirectory $folder }
} catch {
  $message = 'Update failed: ' + $_.Exception.Message
  $message | Set-Content -LiteralPath $log
  if (!$NoDialogs) {
    Add-Type -AssemblyName PresentationFramework
    [System.Windows.MessageBox]::Show(($message + [Environment]::NewLine + 'See log: ' + $log), 'Forests of Hell updater') | Out-Null
  }
  exit 1
} finally {
  if ($success) {
    if (Test-Path -LiteralPath $backupDir) { Remove-Item -LiteralPath $backupDir -Recurse -Force -ErrorAction SilentlyContinue }
  }
  if (Test-Path -LiteralPath $stage) { Remove-Item -LiteralPath $stage -Recurse -Force -ErrorAction SilentlyContinue }
  if ($owned) { $mutex.ReleaseMutex() }
  $mutex.Dispose()
}
