extends VBoxContainer
# Windows releases use a separately checksummed ZIP, never the Android APK.
const REPO := "https://github.com/cosmerearchives-creator/Android-DnD-Roguelike"
const MANIFEST := REPO + "/releases/latest/download/windows-update.json"
const ZIP_NAME := "Forests-of-Hell-Windows-x64.zip"
const HEADERS := ["Accept: application/json", "Cache-Control: no-cache", "User-Agent: ForestsOfHell-Windows-Updater"]
var status := Label.new()
var check := Button.new()
var install := Button.new()
var progress := ProgressBar.new()
var poll := Timer.new()
var request := HTTPRequest.new()
var transfer := HTTPRequest.new()
var installed_code := 0
var expected_hash := ""
var release_tag := ""
var zip_url := ""
var update_verified := false
var zip_path := "user://windows-update.zip"

func _ready() -> void:
	if OS.has_feature("mobile") or OS.has_feature("web") or DisplayServer.get_name() == "headless":
		return
	# The developer/test launcher runs the source project through Godot.exe.
	# It has no release-version.json and must never offer a downgrade to the
	# packaged public build; only the shipped Windows executable updates itself.
	if OS.get_executable_path().get_file().to_lower() != "forests-of-hell-pc.exe":
		return
	status.text = "Checking Windows updates..."
	status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	add_child(status)
	check.text = "Check for PC update"
	add_child(check)
	check.pressed.connect(_check)
	progress.custom_minimum_size.y = 16
	progress.hide()
	add_child(progress)
	install.text = "Install downloaded update and restart"
	install.hide()
	add_child(install)
	install.pressed.connect(_install)
	request.timeout = 20.0
	request.body_size_limit = 1024 * 1024
	add_child(request)
	request.request_completed.connect(_received)
	transfer.use_threads = true
	transfer.timeout = 600.0
	add_child(transfer)
	transfer.request_completed.connect(_downloaded)
	poll.wait_time = 300.0
	add_child(poll)
	poll.timeout.connect(_check)
	var build: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://release-version.json")) if FileAccess.file_exists("res://release-version.json") else null
	if build is Dictionary:
		installed_code = int(build.get("versionCode", 0))
	# Older/manual exports may not embed metadata: still offer manual checks.
	call_deferred("_check")
	poll.start()

func _process(_delta: float) -> void:
	if transfer.get_http_client_status() == HTTPClient.STATUS_DISCONNECTED or not progress.visible:
		return
	var total := transfer.get_body_size()
	if total > 0:
		progress.indeterminate = false
		progress.value = clampf(100.0 * float(transfer.get_downloaded_bytes()) / float(total), 0.0, 100.0)
	else:
		progress.indeterminate = true

func _check() -> void:
	if request.get_http_client_status() != HTTPClient.STATUS_DISCONNECTED:
		return
	if transfer.get_http_client_status() != HTTPClient.STATUS_DISCONNECTED:
		return
	check.disabled = true
	status.text = "Checking Windows releases..."
	if request.request(MANIFEST, HEADERS) != OK:
		_finish("Unable to start Windows update check.")

func _finish(message: String) -> void:
	status.text = message
	check.disabled = false

func _received(result: int, response: int, _headers: PackedStringArray, body: PackedByteArray) -> void:
	if result != HTTPRequest.RESULT_SUCCESS or response != 200:
		_finish("PC update check unavailable (HTTP %d). You can retry." % response)
		return
	var data: Variant = JSON.parse_string(body.get_string_from_utf8())
	if not data is Dictionary:
		_finish("Windows release manifest is invalid.")
		return
	var version_name := str(data.get("versionName", ""))
	var version_format := RegEx.new()
	version_format.compile("^[0-9]+\\.[0-9]+\\.[0-9]+$")
	var code := int(data.get("versionCode", 0))
	var expected_url := REPO + "/releases/download/v" + version_name + "/" + ZIP_NAME
	var checksum := str(data.get("sha256", "")).to_lower()
	if version_format.search(version_name) == null or code <= 0 or checksum.length() != 64 or str(data.get("zipUrl", "")) != expected_url:
		_finish("Windows release failed metadata verification.")
		return
	if code <= installed_code:
		_finish("PC version is up to date (v" + version_name + ").")
		return
	expected_hash = checksum
	zip_url = expected_url
	release_tag = "v" + version_name
	if FileAccess.file_exists(zip_path) and FileAccess.get_sha256(zip_path) == expected_hash:
		_ready_to_install()
		return
	update_verified = false
	install.hide()
	progress.value = 0
	progress.indeterminate = true
	progress.show()
	status.text = "Downloading PC " + release_tag + "..."
	transfer.download_file = zip_path
	if transfer.request(zip_url, HEADERS) != OK:
		progress.hide()
		_finish("Unable to download Windows update.")

func _downloaded(result: int, response: int, _headers: PackedStringArray, _body: PackedByteArray) -> void:
	progress.hide()
	if result != HTTPRequest.RESULT_SUCCESS or response != 200 or not FileAccess.file_exists(zip_path) or FileAccess.get_sha256(zip_path) != expected_hash:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(zip_path))
		_finish("Windows update download failed checksum verification. Retry.")
		return
	_ready_to_install()

func _ready_to_install() -> void:
	update_verified = true
	install.show()
	_finish("PC " + release_tag + " downloaded and verified. Install when ready.")

func _install() -> void:
	if not update_verified or FileAccess.get_sha256(zip_path) != expected_hash:
		_finish("Downloaded ZIP has changed. Check again.")
		return
	if not OS.has_feature("windows") or OS.get_executable_path().get_file().to_lower() != "forests-of-hell-pc.exe":
		_finish("Install from a packaged Forests-of-Hell-PC.exe to update automatically.")
		return
	var script_path := ProjectSettings.globalize_path("user://foh-apply-update.ps1")
	var file := FileAccess.open(script_path, FileAccess.WRITE)
	if file == null:
		_finish("Cannot create updater script (file permissions).")
		return
	file.store_string(_installer_script())
	file.close()
	var args := PackedStringArray(["-NoProfile", "-ExecutionPolicy", "Bypass", "-File", script_path,
		"-GameExe", OS.get_executable_path(), "-ZipFile", ProjectSettings.globalize_path(zip_path),
		"-GamePid", str(OS.get_process_id())])
	var updater_pid := OS.create_process("powershell.exe", args)
	if updater_pid <= 0:
		_finish("Cannot launch Windows updater. Check Windows permissions.")
		return
	status.text = "Installing verified update after game closes..."
	get_tree().quit()

func _installer_script() -> String:
	return """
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
$mutex = New-Object System.Threading.Mutex($false, 'Local\\ForestsOfHellWindowsUpdater')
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
"""
