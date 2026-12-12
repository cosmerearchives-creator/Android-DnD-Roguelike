#!/usr/bin/env python3
"""Build a production-signed Android APK for testing on a phone over the local
network, without publishing anything.

It runs only the Android build stages of the normal pipeline (no tests, no
Windows export, no GitHub release) and then serves the APK from this PC. The APK is stamped as the next patch version (code + 1) so it installs
over the installed game with its saved data. Content packs that are unchanged
since the last release are reused from the phone; if a pack changed, the build
says so, because the phone can only download packs that are on GitHub.
"""
import argparse, json, os, re, shutil, socket, subprocess, sys, threading
from http.server import SimpleHTTPRequestHandler, ThreadingHTTPServer
from pathlib import Path
import local_release as L

def lan_address():
    probe = socket.socket(socket.AF_INET, socket.SOCK_DGRAM)
    try:
        probe.connect(("10.255.255.255", 1))
        return probe.getsockname()[0]
    except OSError:
        return "127.0.0.1"
    finally:
        probe.close()

def build(env, name, code, logdir, previous_tag):
    preset = L.GAME / "export_presets.cfg"
    manifest = L.GAME / "content-manifest.json"
    props = L.ROOT / "version.properties"
    stamp = L.GAME / "release-version.json"
    original = {p: p.read_bytes() if p.exists() else None for p in (preset, manifest, props, stamp)}
    dirty_before = L.tracked_changes()
    L.outputs_archive()
    try:
        # The pack planner only reuses packs from an earlier release than the one
        # being built, so the build is stamped as the next version while it runs.
        props.write_text(re.sub(r"(?m)^versionName=.*$", f"versionName={name}",
                         re.sub(r"(?m)^versionCode=.*$", f"versionCode={code}", props.read_text())))
        meta = json.loads(stamp.read_text())
        meta["versionName"], meta["versionCode"] = name, code
        stamp.write_text(json.dumps(meta, indent=2) + "\n")
        source = preset.read_text(encoding="utf-8")
        source = re.sub(r"(?m)^version/code=\d+$", f"version/code={code}", source, count=1)
        source = re.sub(r'(?m)^version/name="[^"]+"$', f'version/name="{name}"', source, count=1)
        preset.write_text(source, encoding="utf-8")
        L.cmd([L.GODOT, "--headless", "--path", L.GAME, "--editor", "--import"], "cached-asset-import", env, logdir, 1000)
        L.cmd([sys.executable, "scripts/prepare_content_packs_v218.py"], "prepare-compact-presets", env, logdir, 90)
        for script in ("plan_content_reuse_v221.py", "export_changed_content_packs_v223.py"):
            args = [sys.executable, "scripts/" + script]
            if script.startswith("plan_") and previous_tag:
                args.append(previous_tag)
            L.cmd(args, Path(script).stem, env, logdir, 900)
        L.cmd([sys.executable, "scripts/finalize_stable_content_v221.py", "android"], "finalize-android-manifest", env, logdir, 90)
        L.cmd([L.GODOT, "--headless", "--path", L.GAME, "--export-release", "Android", "../dist/unsigned.apk"],
              "export-compact-android", env, logdir, 900)
        if not (L.DIST / "unsigned.apk").is_file():
            raise RuntimeError("Unsigned Android export absent")
        L.validate_apk(env, logdir, name, code)
        layout = json.loads((L.DIST / "content-layout.json").read_text(encoding="utf-8"))
        reuse = json.loads((L.DIST / "content-reuse-plan.json").read_text(encoding="utf-8"))
        return [e["file"] for e in layout["android_packs"] if e["id"] not in reuse["android"]]
    finally:
        for file, previous in original.items():
            if previous is None:
                if file.exists():
                    file.unlink()
            else:
                file.write_bytes(previous)
        L.announce("EDITOR_PRESETS_RESTORED")
        L.restore_import_artifacts(dirty_before, logdir)

def serve(port):
    site = L.DIST / "lan"
    if site.exists():
        shutil.rmtree(site)
    site.mkdir(parents=True)
    shutil.copy2(L.DIST / "Android-DnD-Roguelike.apk", site / "Forests-of-Hell.apk")
    (site / "index.html").write_text(
        "<!doctype html><meta name=viewport content='width=device-width,initial-scale=1'>"
        "<body style='font:22px sans-serif;padding:24px'><h2>Forests of Hell test build</h2>"
        "<p><a href='Forests-of-Hell.apk'>Download the APK</a></p>"
        "<p>Open the downloaded file and tap Install.</p></body>", encoding="utf-8")
    class Handler(SimpleHTTPRequestHandler):
        def __init__(self, *a, **k):
            super().__init__(*a, directory=str(site), **k)
        def end_headers(self):
            self.send_header("Cache-Control", "no-store")
            super().end_headers()
    server = ThreadingHTTPServer(("0.0.0.0", port), Handler)
    url = f"http://{lan_address()}:{port}/"
    L.announce("LAN_BUILD_READY", url)
    print(f"\nOn your phone (same Wi-Fi), open:  {url}\nPress Ctrl+C here to stop sharing.\n", flush=True)
    try:
        server.serve_forever()
    except KeyboardInterrupt:
        pass

def main():
    parser = argparse.ArgumentParser(description="Signed LAN test build, nothing published")
    parser.add_argument("--port", type=int, default=8765)
    parser.add_argument("--previous-tag", default="")
    parser.add_argument("--serve-only", action="store_true", help="Serve the last built APK again")
    args = parser.parse_args()
    if args.serve_only:
        serve(args.port)
        return
    released_name, release_code = L.version()
    major, minor, patch = released_name.split(".")
    name = f"{major}.{minor}.{int(patch) + 1}"
    code = release_code + 1
    logdir = L.LOCAL / "logs" / ("lan-v" + name + "-" + str(int(__import__("time").time())))
    logdir.mkdir(parents=True, exist_ok=True)
    env = os.environ.copy()
    L.check_inputs(env)
    try:
        env["GH_TOKEN"] = subprocess.check_output(["gh", "auth", "token"], cwd=L.ROOT, text=True).strip()
        changed = build(env, name, code, logdir, args.previous_tag)
    finally:
        env.pop("GH_TOKEN", None)
        env.pop("FOH_ANDROID_STOREPASS", None)
    if changed:
        print("\nWARNING: these content packs changed and are not on GitHub, so the phone cannot download them:\n  "
              + "\n  ".join(changed), flush=True)
    serve(args.port)

if __name__ == "__main__":
    main()
