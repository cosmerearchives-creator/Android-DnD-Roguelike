#!/usr/bin/env python3
"""Stormfather-owned release pipeline. GitHub stores finished artifacts, not builds.
Run through scripts/local_release.ps1 (configures the pinned Windows toolchain).
Never embeds signing credentials or publishes an unverified release.
"""
from __future__ import annotations

import argparse
import hashlib
import json
import os
from pathlib import Path
import re
import shutil
import subprocess
import sys
import tempfile
import time
import urllib.request
from zipfile import ZipFile, ZIP_DEFLATED

ROOT = Path(__file__).resolve().parents[1]
DIST = ROOT / "dist"
REPO = "cosmerearchives-creator/Android-DnD-Roguelike"
CERT_SHA = "e445401a6b3e1125c3096c415d6d92d068ec38f3ba6e3a4bf3cc0f701fcf587c"
RELEASE_BASE = "https://github.com/" + REPO + "/releases/download/"
SOURCE_FILES = ("godot/export_presets.cfg", "godot/content-manifest.json")
TESTS = (
    "tests/final_character_weapon_smoke_cli.gd",
    "tests/artificer_cannon_attack_smoke_cli.gd",
    "tests/hub_party_local_smoke_cli.gd",
    "tests/hub_party_equipment_local_smoke_cli.gd",
    "tests/mobile_v284_ui_smoke_cli.gd",
    "tests/mobile_v284_tactical_smoke_cli.gd",
    "tests/story_v285_preflight_cli.gd",
    "tests/story_v285_portal_smoke_cli.gd",
)


def log(*message):
    print("[STORMFATHER RELEASE]", *message, flush=True)


def cmd(*args, cwd=ROOT, env=None):
    display = [str(x) for x in args]
    log("RUN", " ".join(display))
    result = subprocess.run(display, cwd=cwd, env=env, check=False)
    if result.returncode:
        raise RuntimeError(f"Release gate failed (exit {result.returncode}): {display[0]} {display[1:3]}")
    return result


def output(*args):
    return subprocess.check_output([str(x) for x in args], cwd=ROOT, text=True).strip()


def read_version():
    values = dict(line.split("=", 1) for line in (ROOT / "version.properties").read_text().splitlines() if "=" in line)
    if not re.fullmatch(r"\d+\.\d+\.\d+", values["versionName"]) or not re.fullmatch(r"[1-9]\d*", values["versionCode"]):
        raise RuntimeError("Invalid release version")
    release_json = json.loads((ROOT / "godot/release-version.json").read_text())
    if int(release_json["versionCode"]) != int(values["versionCode"]) or release_json["versionName"] != values["versionName"]:
        raise RuntimeError("Godot release-version.json differs from version.properties")
    preset = (ROOT / "godot/export_presets.cfg").read_text()
    if f"version/code={values['versionCode']}" not in preset or f'version/name="{values["versionName"]}"' not in preset:
        raise RuntimeError("Android export preset version does not match version.properties")
    return values


def sha256(path):
    digest = hashlib.sha256()
    with open(path, "rb") as stream:
        for block in iter(lambda: stream.read(4 * 1024 * 1024), b""):
            digest.update(block)
    return digest.hexdigest()


def ensure_git_release_ready(tag, publish):
    if output("git", "branch", "--show-current") != "main":
        raise RuntimeError("Release must be built from main")
    if subprocess.run(["git", "diff", "HEAD", "--quiet"], cwd=ROOT).returncode != 0:
        raise RuntimeError("Commit all tracked project changes before building a release")
    if publish:
        cmd("git", "fetch", "--no-tags", "origin", "main")
        head = output("git", "rev-parse", "HEAD")
        remote = output("git", "rev-parse", "origin/main")
        if head != remote:
            raise RuntimeError("Push the source commit to origin/main before publishing")
        if subprocess.run(["gh", "release", "view", tag], cwd=ROOT, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL).returncode == 0:
            raise RuntimeError("Release " + tag + " already exists; refusing to overwrite published updates")
        cmd("gh", "auth", "status")
    log("COMMIT", output("git", "rev-parse", "--short", "HEAD"))


def archived_outputs(tag):
    archive = DIST / "local-release-archive" / (tag + "-" + time.strftime("%Y%m%d-%H%M%S"))
    patterns = ["unsigned.apk", "aligned.apk", "Android-DnD-Roguelike.apk",
                "Forests-of-Hell-PC.exe", "Forests-of-Hell-PC.pck",
                "Forests-of-Hell-Windows-x64.zip", "content-android.json",
                "content-windows.json", "update.json", "windows-update.json",
                "content-source-fingerprints.json", "content-layout.json",
                "content-reuse-plan.json"]
    items = [DIST / name for name in patterns]
    items.extend(DIST.glob("foh-*.pck"))
    existing = [p for p in items if p.is_file()]
    if existing:
        archive.mkdir(parents=True, exist_ok=False)
        for file in existing:
            shutil.move(str(file), str(archive / file.name))
        log("PRESERVED_OLD_OUTPUTS", len(existing), str(archive))


def verify_source():
    cmd(sys.executable, "scripts/verify_release_provenance.py")
    for name in ("audio/menu_song.mp3", "audio/adventure_song_1.mp3"):
        if not (ROOT / "godot" / name).is_file():
            raise RuntimeError("Original soundtrack file missing: " + name)


def run_import_and_tests(godot):
    cmd(godot, "--headless", "--path", "godot", "--editor", "--import")
    env = os.environ.copy()
    env["GODOT"] = godot
    # Never let acceptance tests modify the owner's live gameplay saves.
    isolation = DIST / "_local-release-test-profile"
    (isolation / "Roaming").mkdir(parents=True, exist_ok=True)
    (isolation / "Local").mkdir(parents=True, exist_ok=True)
    env.update(APPDATA=str(isolation / "Roaming"), LOCALAPPDATA=str(isolation / "Local"))
    cmd(sys.executable, "scripts/verify_current_baseline.py", env=env)
    for test in TESTS:
        cmd(godot, "--headless", "--path", "godot", "--script", "res://" + test)
    log("SOURCE_AND_GAMEPLAY_GATES_PASSED")


def plan_content(previous_tag):
    for name in ("prepare_content_packs_v218.py", "test_project_fingerprint_stability_v242.py",
                 "test_active_release_scope.py", "plan_content_reuse_v221.py",
                 "test_stable_content_v221.py"):
        if name == "plan_content_reuse_v221.py":
            cmd(sys.executable, "scripts/" + name, previous_tag)
        else:
            cmd(sys.executable, "scripts/" + name)
    result = json.loads((DIST / "content-reuse-plan.json").read_text())
    layout = json.loads((DIST / "content-layout.json").read_text())
    log("CONTENT_REUSE", {name: len(result[name]) for name in ("android", "windows")})
    return result, layout


def export_content(godot, reuse, layout):
    env = os.environ.copy()
    env["GODOT"] = godot
    cmd(sys.executable, "scripts/export_changed_content_packs_v223.py", env=env)
    cmd(sys.executable, "scripts/finalize_stable_content_v221.py", "android")
    cmd(godot, "--headless", "--path", "godot", "--export-release", "Android", "../dist/unsigned.apk")
    apk = DIST / "unsigned.apk"
    if not apk.is_file() or not 100000 < apk.stat().st_size < 350000000:
        raise RuntimeError("Compact Android unsigned APK is missing or oversized")
    cmd(sys.executable, "scripts/finalize_stable_content_v221.py", "windows")
    cmd(godot, "--headless", "--path", "godot", "--export-release", "Windows Desktop", "../dist/Forests-of-Hell-PC.exe")
    for file in ("Forests-of-Hell-PC.exe", "Forests-of-Hell-PC.pck"):
        if not (DIST / file).is_file() or (DIST / file).stat().st_size < 100000:
            raise RuntimeError("Compact Windows export file missing: " + file)
    cmd(sys.executable, "scripts/verify_incremental_content_v223.py")
    env["FOH_PACK_DIST"] = str(DIST)
    cmd(godot, "--headless", "--path", "godot", "--script", str(ROOT / "scripts/ci_incremental_pack_mount_v223.gd"), env=env)
    log("BOTH_COMPACT_EXPORTS_PASSED")


def fetch_pack(url, destination, size, digest):
    if not url.startswith(RELEASE_BASE + "v") or not re.fullmatch(r"[a-f0-9]{64}", digest):
        raise RuntimeError("Unsafe content-pack URL or digest")
    if destination.is_file() and destination.stat().st_size == size and sha256(destination) == digest:
        return
    destination.parent.mkdir(parents=True, exist_ok=True)
    temp = destination.with_suffix(".downloading")
    log("CACHE_DOWNLOAD", url.rsplit("/", 1)[-1], "size", size)
    request = urllib.request.Request(url, headers={"User-Agent": "ForestsOfHell-LocalRelease-VerifiedContent"})
    with urllib.request.urlopen(request, timeout=90) as response, temp.open("wb") as out:
        h = hashlib.sha256()
        downloaded = 0
        for chunk in iter(lambda: response.read(4 * 1024 * 1024), b""):
            out.write(chunk)
            h.update(chunk)
            downloaded += len(chunk)
            if downloaded > size:
                raise RuntimeError("Pack download exceeds published size")
    if downloaded != size or h.hexdigest() != digest:
        temp.unlink(missing_ok=True)
        raise RuntimeError("Downloaded pack SHA/size mismatch")
    os.replace(temp, destination)


def packaged_game_gate(godot, reuse, layout):
    cache = DIST / "_verified-pack-cache"
    links = []
    try:
        for entry in layout["windows_packs"]:
            group = entry["id"]
            if group not in reuse["windows"]:
                continue
            published = reuse["windows"][group]
            destination = DIST / published["file"]
            if destination.exists():
                raise RuntimeError("Unexpected pack at staging path: " + str(destination))
            cached = cache / (published["sha256"] + ".pck")
            fetch_pack(published["url"], cached, int(published["size"]), published["sha256"])
            os.link(cached, destination)
            links.append(destination)
        env = os.environ.copy()
        env["GODOT"] = godot
        cmd(sys.executable, "scripts/verify_compact_release.py", env=env)
    finally:
        for path in links:
            path.unlink(missing_ok=True)
    log("PACKAGED_GAMEPLAY_VERIFIED")


def package_windows():
    exe = DIST / "Forests-of-Hell-PC.exe"
    pack = DIST / "Forests-of-Hell-PC.pck"
    archive = DIST / "Forests-of-Hell-Windows-x64.zip"
    with ZipFile(archive, "w", ZIP_DEFLATED, compresslevel=6) as out:
        out.write(exe, exe.name)
        out.write(pack, pack.name)
    if archive.stat().st_size < 100000:
        raise RuntimeError("Windows ZIP is unexpectedly small")
    cmd(sys.executable, "scripts/prepare-windows-release.py")
    log("WINDOWS_PACKAGE", archive.stat().st_size)


def sign_android(version, code):
    signer = ROOT / "scripts/local_sign.ps1"
    if not signer.is_file():
        raise RuntimeError("Local signer script missing")
    cmd("powershell.exe", "-NoProfile", "-ExecutionPolicy", "Bypass", "-File",
        str(signer), "-ExpectedVersion", version, "-ExpectedCode", code)
    cmd(sys.executable, "scripts/prepare-release.py", str(DIST / "Android-DnD-Roguelike.apk"))
    manifest = json.loads((DIST / "update.json").read_text())
    if manifest["sha256"] != sha256(DIST / "Android-DnD-Roguelike.apk"):
        raise RuntimeError("Signed APK manifest SHA mismatch")
    log("ANDROID_PRODUCTION_SIGNED", version, code)


def publish(tag, reuse, layout):
    head = output("git", "rev-parse", "HEAD")
    files = [DIST / name for name in (
        "Android-DnD-Roguelike.apk", "Forests-of-Hell-Windows-x64.zip",
        "update.json", "windows-update.json", "content-android.json",
        "content-windows.json", "content-source-fingerprints.json",
    )]
    for platform in ("android", "windows"):
        for entry in layout[platform + "_packs"]:
            if entry["id"] not in reuse[platform]:
                files.append(DIST / entry["file"])
    for path in files:
        if not path.is_file() or path.stat().st_size <= 10:
            raise RuntimeError("Release asset missing: " + str(path))
    cmd("gh", "release", "create", tag, *files, "--repo", REPO, "--target", head,
        "--title", "Forests of Hell " + tag,
        "--notes", "Locally built, validated and production-signed on Stormfather. "
        "Original source assets preserved; content packs reuse previously published, checksum-verified originals.",
        "--latest")
    info = json.loads(output("gh", "release", "view", tag, "--repo", REPO, "--json", "tagName,isDraft,isPrerelease,assets,url"))
    expected = {p.name: p.stat().st_size for p in files}
    actual = {asset["name"]: asset["size"] for asset in info["assets"]}
    if info["tagName"] != tag or info["isDraft"] or info["isPrerelease"] or any(actual.get(k) != v for k, v in expected.items()):
        raise RuntimeError("Published release assets do not match local files")
    manifest = json.loads((DIST / "update.json").read_text())
    request = urllib.request.Request(
        "https://github.com/" + REPO + "/releases/latest/download/update.json?localrelease=" + str(int(time.time())),
        headers={"Cache-Control": "no-cache", "User-Agent": "ForestsOfHell-LocalRelease"})
    with urllib.request.urlopen(request, timeout=35) as response:
        remote = json.load(response)
    if remote != manifest:
        raise RuntimeError("Latest release update manifest does not match signed APK")
    log("PUBLISHED_AND_VERIFIED", info["url"])


def main():
    parser = argparse.ArgumentParser()
    mode = parser.add_mutually_exclusive_group(required=True)
    mode.add_argument("--verify-only", action="store_true", help="Build and test without publishing")
    mode.add_argument("--publish", action="store_true", help="Build, sign, verify, then upload release")
    parser.add_argument("--previous-tag", help="Prior published content tag for a local recheck")
    parser.add_argument("--skip-packaged-gate", action="store_true", help="Only allowed for non-publishing test runs")
    parser.add_argument("--skip-signing", action="store_true", help="Only allowed for non-publishing test runs")
    args = parser.parse_args()
    if args.publish and (args.skip_packaged_gate or args.skip_signing):
        parser.error("Publishing cannot bypass signing or packaged-game tests")
    vals = read_version()
    tag = "v" + vals["versionName"]
    DIST.mkdir(parents=True, exist_ok=True)
    godot = os.environ.get("GODOT", "")
    if not godot or not Path(godot).is_file():
        raise RuntimeError("Pinned Godot executable not configured; run scripts/local_release.ps1")
    previous = args.previous_tag or json.loads(
        output("gh", "api", "repos/" + REPO + "/releases/latest"))["tag_name"]
    if previous == tag:
        raise RuntimeError("Specify --previous-tag when rechecking an already published version")
    ensure_git_release_ready(tag, args.publish)
    log("START", tag, "against", previous, "MODE", "PUBLISH" if args.publish else "VERIFY_ONLY")
    tracked = {name: ((ROOT / name).read_bytes() if (ROOT / name).exists() else None) for name in SOURCE_FILES}
    try:
        verify_source()
        run_import_and_tests(godot)
        archived_outputs(tag)
        reuse, layout = plan_content(previous)
        export_content(godot, reuse, layout)
        if not args.skip_packaged_gate:
            packaged_game_gate(godot, reuse, layout)
        package_windows()
        if not args.skip_signing:
            sign_android(vals["versionName"], vals["versionCode"])
        if args.publish:
            publish(tag, reuse, layout)
        log("FINISHED_OK", tag, "PUBLISHED" if args.publish else "UNPUBLISHED_TEST")
    finally:
        for name, content in tracked.items():
            dest = ROOT / name
            if content is None:
                dest.unlink(missing_ok=True)
            elif dest.read_bytes() != content:
                dest.write_bytes(content)
        log("SOURCE_EXPORT_SETTINGS_RESTORED")


if __name__ == "__main__":
    try:
        main()
    except (Exception, KeyboardInterrupt) as exc:
        log("FAILED", repr(exc))
        sys.exit(1)
