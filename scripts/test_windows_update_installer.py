"""Windows-only safe integration regression for the embedded PC update installer.

Uses temporary dummy EXE/PCK files and a Windows exclusive file handle; never
touches the installed game or its old .update-backup files.
"""
import ctypes
from ctypes import wintypes
import os
from pathlib import Path
import subprocess
import tempfile
import zipfile

ROOT = Path(__file__).resolve().parent.parent
SCRIPT = ROOT / "scripts/windows-update-installer.ps1"
kernel32 = ctypes.WinDLL("kernel32", use_last_error=True)
kernel32.CreateFileW.argtypes = [
    wintypes.LPCWSTR, wintypes.DWORD, wintypes.DWORD, wintypes.LPVOID,
    wintypes.DWORD, wintypes.DWORD, wintypes.HANDLE
]
kernel32.CreateFileW.restype = wintypes.HANDLE
kernel32.CloseHandle.argtypes = [wintypes.HANDLE]
kernel32.CloseHandle.restype = wintypes.BOOL

with tempfile.TemporaryDirectory(prefix="FOH Windows Update Regression ") as td:
    home = Path(td)
    install = home / "Forest Install"
    install.mkdir()
    exe = install / "Forests-of-Hell-PC.exe"
    pck = install / "Forests-of-Hell-PC.pck"
    exe.write_bytes(b"old executable" * 15)
    pck.write_bytes(b"old pack" * 20)
    stale = install / "Forests-of-Hell-PC.exe.update-backup"
    stale.write_bytes(b"original pre-existing backup")
    old_exe, old_pck = exe.read_bytes(), pck.read_bytes()
    archive = home / "update.zip"
    with zipfile.ZipFile(archive, "w") as z:
        z.writestr(exe.name, b"new executable" * 15)
        z.writestr(pck.name, b"new pack" * 20)
    # Use a unique non-running PID: the test must never wait for an actual game.
    fake_pid = 770001 + os.getpid() % 10000
    args = [
        "powershell.exe", "-NoProfile", "-ExecutionPolicy", "Bypass",
        "-File", str(SCRIPT),
        "-GameExe", str(exe), "-ZipFile", str(archive), "-GamePid", str(fake_pid),
        "-LockWaitSeconds", "2", "-NoRestart", "-NoDialogs"
    ]
    handle = kernel32.CreateFileW(str(exe), 0x80000000, 0, None, 3, 0, None)
    assert handle not in (None, 0, wintypes.HANDLE(-1).value), "Could not acquire Windows-exclusive executable handle"
    try:
        locked = subprocess.run(args, capture_output=True, text=True, timeout=30)
        assert locked.returncode != 0, ("Locked executable unexpectedly replaced", locked.stdout, locked.stderr)
        log = (home / "windows-update-log.txt").read_text()
        assert "Timed out waiting" in log, log
        # Windows sharing rules also block the test from reading the locked EXE.
        assert pck.read_bytes() == old_pck
        assert stale.read_bytes() == b"original pre-existing backup"
        print("LOCKED_EXE_ROLLBACK_OK", locked.returncode)
    finally:
        kernel32.CloseHandle(handle)
    assert exe.read_bytes() == old_exe and pck.read_bytes() == old_pck
    installed = subprocess.run(args, capture_output=True, text=True, timeout=30)
    assert installed.returncode == 0, ("Unlocked install failed", installed.stdout, installed.stderr, (home / "windows-update-log.txt").read_text())
    assert exe.read_bytes() == b"new executable" * 15
    assert pck.read_bytes() == b"new pack" * 20
    assert stale.read_bytes() == b"original pre-existing backup"
    assert not (install / (".foh-update-backup-" + str(fake_pid))).exists()
    print("UNLOCKED_INSTALL_OK checksums verified, previous backup preserved")
    # A locked but unchanged EXE must be skipped while the changed PCK updates.
    pck.write_bytes(old_pck)
    same_archive = home / "same-exe.zip"
    with zipfile.ZipFile(same_archive, "w") as z:
        z.writestr(exe.name, exe.read_bytes())
        z.writestr(pck.name, b"newer pack" * 25)
    same_args = list(args)
    same_args[same_args.index(str(archive))] = str(same_archive)
    handle = kernel32.CreateFileW(str(exe), 0x80000000, 0x00000001, None, 3, 0, None)
    assert handle not in (None, 0, wintypes.HANDLE(-1).value), "Could not acquire shared-read image lock"
    try:
        same_result = subprocess.run(same_args, capture_output=True, text=True, timeout=30)
        assert same_result.returncode == 0, ("Identical locked EXE must be skipped", same_result.stdout, same_result.stderr, (home / "windows-update-log.txt").read_text())
        assert pck.read_bytes() == b"newer pack" * 25
        assert stale.read_bytes() == b"original pre-existing backup"
        print("UNCHANGED_LOCKED_EXE_SKIPPED_OK changed PCK installed")
    finally:
        kernel32.CloseHandle(handle)
    # Source audit: emitted exported GDScript must contain the current installer.
    gd = (ROOT / "godot/pc_release_updates.gd").read_text()
    script = SCRIPT.read_text()
    assert script.replace("\\", "\\\\").rstrip("\n") in gd
    print("EMBEDDED_INSTALLER_SYNC_OK")
