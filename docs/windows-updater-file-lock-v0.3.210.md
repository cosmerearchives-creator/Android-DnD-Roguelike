# Windows updater file lock — v0.3.210

## Root cause and evidence
November 28 Windows error: the updater could not replace `G:\ChatGPT Projects\Forests of Hell\Forests-of-Hell-PC.exe`, because Windows reported it in use. Waiting only on the spawning game PID was insufficient; Windows Restart Manager identified `System` PID 4 as the remaining exclusive-file handle owner. Existing `Forests-of-Hell-PC.exe.update-backup` and PCK counterpart from the failed attempt were not removed or modified.

## Repair
Source `scripts/windows-update-installer.ps1` is embedded by `scripts/sync_windows_update_installer.py` into `godot/pc_release_updates.gd`. It checks the complete ZIP contents before mutation, waits on original game PID and exclusive open of installed EXE and PCK with bounded retries; uses a named mutex to avoid concurrent new updaters; creates isolated per-attempt backups; checks SHA256 after replacement; attempts rollback and retains backups if rollback is incomplete; and logs/describes persistent kernel locks without touching System or requiring forced reboot. Game launch only after successful validation.

## Verification
`python scripts/test_windows_update_installer.py` on Windows exercises actual exclusive handle lock, safe timeout, unchanged original files, legacy-backup preservation and unlocked replacement/verification. `godot/tests/pc_update_smoke.gd` validates GDScript loader and embedded script. Real recovery using the checksum-matched v0.3.209 ZIP was deliberately stopped before replacing files due to persistent System lock. A real installed-game retry after OS releases the EXE, physical Windows gameplay and published v0.3.210 manifest/artifacts are pending; do not claim completion until checked.