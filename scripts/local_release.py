#!/usr/bin/env python3
"""Local-first Forests of Hell signed release pipeline for Stormfather.

Build: full tests, incremental content packaging, signed APK, compact Windows
installer, isolated packaged-game playthrough, immutable local candidate.
Publish: same gates plus GitHub Releases asset upload (NO GitHub compilation).
Production signing credentials are supplied by the private PowerShell launcher,
never committed, printed or copied into release artifacts.
"""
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
import zipfile

ROOT = Path(__file__).resolve().parents[1]
GAME = ROOT / "godot"
DIST = ROOT / "dist"
LOCAL = DIST / "local-first"
SDK = Path(os.environ.get("FOH_ANDROID_SDK", str(Path.home() / "AppData/Local/Android/Sdk")))
JAVA = Path(os.environ.get("JAVA_HOME", "C:/Program Files/Eclipse Adoptium/jdk-17.0.21.10002-hotspot"))
GODOT = Path(os.environ.get("GODOT", "G:/ChatGPT Projects/Forests of Hell/Local Toolchain/Godot451/Godot_v4.5.1-stable_win64.exe"))
CERT = "e445401a6b3e1125c3096c415d6d92d068ec38f3ba6e3a4bf3cc0f701fcf587c"
PACKAGE = "com.cosmerearchives.dndroguelike"
CORE_OUTPUTS = ["unsigned.apk","aligned.apk","Android-DnD-Roguelike.apk",
    "Forests-of-Hell-PC.exe","Forests-of-Hell-PC.pck","Forests-of-Hell-Windows-x64.zip",
    "content-layout.json","content-reuse-plan.json","content-android.json","content-windows.json",
    "content-source-fingerprints.json","update.json","windows-update.json"]
TESTS = [
    "tests/final_character_weapon_smoke_cli.gd",
    "tests/artificer_cannon_attack_smoke_cli.gd",
    "tests/hub_party_local_smoke_cli.gd",
    "tests/hub_party_equipment_local_smoke_cli.gd",
    "tests/mobile_v284_ui_smoke_cli.gd",
    "tests/mobile_v284_tactical_smoke_cli.gd",
    "tests/story_v285_preflight_cli.gd",
    "tests/story_v285_portal_smoke_cli.gd",
    "tests/mobile_v288_first_person_story_cli.gd",
    "tests/mobile_draw_distance_v290_smoke_cli.gd",
    "tests/mobile_enemy_visibility_v291_smoke_cli.gd",
    "tests/hub_no_farm_v291_smoke_cli.gd",
    "tests/android_hub_memory_loading_smoke_cli.gd",
    "tests/draw_distance_pc_v290_smoke_cli.gd",
    "tests/phone_quality_v238_smoke.gd",
    "tests/android_hub_world_streaming_smoke_cli.gd",
    "tests/procedural_expedition_v292_smoke_cli.gd",
    "tests/mobile_procedural_expedition_v292_smoke_cli.gd",
    "tests/mobile_desktop_visuals_v293_smoke_cli.gd",
    "tests/procedural_tree_simplification_v294_smoke_cli.gd",
    "tests/procedural_spawn_shadows_v295_smoke_cli.gd",
    "tests/terrain_fps_pause_v296_smoke_cli.gd",
    "tests/mobile_terrain_fps_pause_v296_smoke_cli.gd",
    "tests/procedural_scenery_culling_v297_smoke_cli.gd",
    "tests/mobile_scenery_culling_v297_smoke_cli.gd",
    "tests/mobile_tree_lod_smoke_cli.gd",
    "tests/mobile_nine_chunk_culling_v297_smoke_cli.gd",
    "tests/procedural_portal_v292_smoke_cli.gd",
]

def announce(*parts):
    print("LOCAL_RELEASE", *parts, flush=True)

def version():
    settings=dict(line.strip().split("=",1) for line in (ROOT/"version.properties").read_text().splitlines() if "=" in line and not line.startswith("#"))
    name=settings["versionName"]
    code=int(settings["versionCode"])
    if not re.fullmatch(r"\d+\.\d+\.\d+",name) or code < 1:
        raise ValueError("Invalid release version")
    payload=json.loads((GAME/"release-version.json").read_text())
    if payload["versionName"] != name or payload["versionCode"] != code:
        raise ValueError("Android/Windows version metadata differ")
    return name,code

def digest(file):
    h=hashlib.sha256()
    with Path(file).open("rb") as f:
        for chunk in iter(lambda:f.read(4*1024*1024),b""):h.update(chunk)
    return h.hexdigest()

def cmd(args, title, env, logdir, timeout=900, cwd=ROOT):
    label=title.replace(" ","_").replace("/","_")
    log=logdir/(label+".log")
    announce("BEGIN",title)
    start=time.monotonic()
    with log.open("w",encoding="utf-8",errors="replace") as out:
        try:
            result=subprocess.run([str(x) for x in args],cwd=cwd,env=env,stdout=out,stderr=subprocess.STDOUT,timeout=timeout)
        except Exception as exc:
            announce("ERROR",title,str(exc),"LOG",log)
            raise
    excerpt=log.read_text(encoding="utf-8",errors="replace")
    if result.returncode or re.search(r"SCRIPT ERROR|Parse Error|Assertion failed", excerpt):
        announce("FAILED",title,"exit",result.returncode,"LOG",log)
        print("\n".join(excerpt.splitlines()[-35:]),flush=True)
        raise RuntimeError("Stage failed: "+title)
    announce("PASS",title,"elapsed_seconds",round(time.monotonic()-start,1))
    return excerpt

def checked(exe):
    if not Path(exe).is_file():raise FileNotFoundError("Required local tool missing: "+str(exe))
    return str(exe)

def settings_ready():
    settings=Path(os.environ.get("APPDATA",str(Path.home()/"AppData/Roaming")))/"Godot/editor_settings-4.5.tres"
    settings.parent.mkdir(parents=True,exist_ok=True)
    data=settings.read_text(encoding="utf-8") if settings.exists() else '[gd_resource type="EditorSettings" format=3]\n\n[resource]\n'
    if "[resource]" not in data:raise ValueError("Unexpected Godot editor settings format")
    changes=False
    for key,value in [
        ("export/android/java_sdk_path", JAVA.as_posix()),
        ("export/android/android_sdk_path", SDK.as_posix())]:
        line=key+" = "+json.dumps(value)
        pattern=r"(?m)^"+re.escape(key)+r"\s*=.*$"
        if re.search(pattern,data):
            updated=re.sub(pattern,lambda _:line,data)
        else:
            updated=data.rstrip()+"\n"+line+"\n"
        changes|=(updated!=data)
        data=updated
    if changes:
        backup=settings.with_name("editor_settings-4.5.before-local-release.tres")
        if settings.exists() and not backup.exists():shutil.copy2(settings,backup)
        settings.write_text(data,encoding="utf-8")
        announce("GODOT_ANDROID_SDK_CONFIGURED")
    return settings

def check_inputs(env):
    if os.name!="nt":raise RuntimeError("This build runner targets Stormfather on Windows")
    checked(GODOT)
    checked(SDK/"build-tools/35.0.0/zipalign.exe")
    checked(SDK/"build-tools/35.0.0/aapt.exe")
    checked(SDK/"build-tools/35.0.0/apksigner.bat")
    checked(SDK/"platforms/android-35/android.jar")
    checked(JAVA/"bin/java.exe")
    key=Path(env.get("FOH_RELEASE_KEYSTORE",""))
    if not key.is_file():raise RuntimeError("Production signing key is not configured outside repository")
    if not env.get("FOH_ANDROID_STOREPASS"):raise RuntimeError("Private encrypted production signing credentials were not loaded")
    if subprocess.run(["gh","auth","status"],capture_output=True).returncode:
        raise RuntimeError("GitHub CLI is not authenticated")
    env.update(JAVA_HOME=str(JAVA),ANDROID_HOME=str(SDK),ANDROID_SDK_ROOT=str(SDK),
               GODOT=str(GODOT),PATH=str(JAVA/"bin")+os.pathsep+env["PATH"])
    settings_ready()

def remote_main_sha(attempts=4,timeout=60):
    # A stalled HTTPS connection to GitHub must neither hang the release nor
    # end it on one transient failure: time-box each try and back off.
    last=""
    for attempt in range(attempts):
        try:
            result=subprocess.run(["git","ls-remote","origin","refs/heads/main"],cwd=ROOT,
                                  capture_output=True,text=True,timeout=timeout)
            if result.returncode==0 and result.stdout.split():return result.stdout.split()[0]
            last=(result.stderr or result.stdout).strip()[-300:]
        except subprocess.TimeoutExpired:
            last="timed out after %ds" % timeout
        if attempt<attempts-1:time.sleep(2**(attempt+1))
    raise RuntimeError("Could not read GitHub main after %d tries: %s" % (attempts,last))

def prep_publish_guard(name):
    branch=subprocess.check_output(["git","branch","--show-current"],cwd=ROOT,text=True).strip()
    if branch!="main":raise RuntimeError("Publishing requires main branch")
    tracked=subprocess.check_output(["git","status","--porcelain","--untracked-files=no"],cwd=ROOT,text=True).strip()
    if tracked:raise RuntimeError("Commit source changes before publishing: "+tracked[:180])
    head=subprocess.check_output(["git","rev-parse","HEAD"],cwd=ROOT,text=True).strip()
    remote=remote_main_sha()
    if head!=remote:raise RuntimeError("Commit must be pushed to GitHub main before publishing")
    tag="v"+name
    present=subprocess.run(["gh","release","view",tag],cwd=ROOT,capture_output=True,text=True)
    if present.returncode==0:raise RuntimeError("Release "+tag+" already exists; increment the version before publishing")
    return head

def isolate_case(script, env, logdir):
    with tempfile.TemporaryDirectory(prefix="foh-local-gate-") as temp:
        runenv=env.copy()
        tmp=Path(temp)
        runenv.update(APPDATA=str(tmp/"Roaming"),LOCALAPPDATA=str(tmp/"Local"),
                      XDG_DATA_HOME=str(tmp/"xdg"),
                      FOH_TEST_PC="0" if any(key in script for key in ("mobile","story_v285_","phone_quality","android_hub_world_streaming")) else "1",
                      FOH_TEST_MOBILE_STARTUP="1" if any(key in script for key in ("mobile","phone_quality","android_hub_world_streaming")) else "0",
                      FOH_TEST_MOBILE_HUB_STREAMING="1" if "mobile_draw_distance" in script or "android_hub_world_streaming" in script else "0")
        output=cmd([GODOT,"--headless","--path",GAME,"--script","res://"+script],
                   "test-"+Path(script).stem,runenv,logdir,timeout=180)
        if not re.search(r"_OK|_PASS|failures=\[\]", output):
            raise RuntimeError("Game test did not emit a passing marker: "+script)

def outputs_archive():
    DIST.mkdir(parents=True,exist_ok=True)
    previous=LOCAL/"previous-output"/str(int(time.time()))
    old_files=[DIST/f for f in CORE_OUTPUTS]+list(DIST.glob("foh-*.pck"))
    for old in old_files:
        if old.exists():
            previous.mkdir(parents=True,exist_ok=True)
            shutil.move(str(old),str(previous/old.name))
    if previous.exists():announce("PREVIOUS_STAGING_PRESERVED",previous)

def validate_apk(env,logdir,name,code):
    tools=SDK/"build-tools/35.0.0"
    cmd([tools/"zipalign.exe","-P","16","-f","4",DIST/"unsigned.apk",DIST/"aligned.apk"],
        "zipalign-apk",env,logdir,180)
    cmd([tools/"apksigner.bat","sign","--ks",env["FOH_RELEASE_KEYSTORE"],"--ks-type","PKCS12",
        "--ks-pass","env:FOH_ANDROID_STOREPASS","--out",DIST/"Android-DnD-Roguelike.apk",
        DIST/"aligned.apk"],"sign-android-apk",env,logdir,180)
    cert=cmd([tools/"apksigner.bat","verify","--print-certs",DIST/"Android-DnD-Roguelike.apk"],
             "verify-production-certificate",env,logdir,180)
    if "Signer #1 certificate SHA-256 digest: "+CERT not in cert:
        raise RuntimeError("Release APK signing certificate differs from existing production app")
    package=cmd([tools/"aapt.exe","dump","badging",DIST/"Android-DnD-Roguelike.apk"],
                "verify-apk-version",env,logdir,180)
    expected=f"package: name='{PACKAGE}' versionCode='{code}' versionName='{name}'"
    if expected not in package:raise RuntimeError("Signed APK does not have expected package/version")
    size=(DIST/"Android-DnD-Roguelike.apk").stat().st_size
    if not 100_000<size<350_000_000:raise RuntimeError("Unexpected signed APK size")
    announce("PRODUCTION_APK_VERIFIED",size,"bytes",CERT)

# Godot's reimport re-extracts textures embedded in GLBs (and adds new default
# keys to .import files). When the committed extracted copies differ from what
# the committed GLBs contain, every local build rewrites them and the publish
# guard then refuses a "dirty" tree. Those rewrites are build by-products, so
# they are put back to the committed state once the exports are finished.
IMPORT_ARTIFACT=re.compile(r"(?i)^godot/.+\.(png|jpe?g|webp|tga|bmp|exr|hdr|import)$")

def tracked_changes():
    out=subprocess.check_output(["git","status","--porcelain","--untracked-files=no","-z"],cwd=ROOT)
    return {entry[3:].decode("utf-8") for entry in out.split(b"\0") if len(entry)>3}

def restore_import_artifacts(dirty_before,logdir):
    regenerated=sorted(p for p in tracked_changes()-dirty_before if IMPORT_ARTIFACT.match(p))
    if not regenerated:return
    listing=logdir/"import-regenerated-restored.txt"
    listing.write_text("\n".join(regenerated)+"\n",encoding="utf-8")
    subprocess.run(["git","checkout","--pathspec-from-file="+str(listing),"--"],cwd=ROOT,check=True)
    announce("IMPORT_REGENERATED_RESTORED",len(regenerated),"LIST",listing)

def run_build(env,name,code,logdir,previous_tag=""):
    orig_files=[GAME/"export_presets.cfg", GAME/"content-manifest.json"]
    original={p:p.read_bytes() if p.exists() else None for p in orig_files}
    # Only files that were unmodified before the build may be restored after it.
    dirty_before=tracked_changes()
    outputs_archive()
    try:
        # The locally tracked editor preset can lag version.properties. Pin
        # export metadata for this candidate, restoring the preset afterward.
        preset=GAME/"export_presets.cfg"
        source=preset.read_text(encoding="utf-8")
        current_code=re.search(r"(?m)^version/code=\d+$",source)
        current_name=re.search(r'(?m)^version/name="[^"]+"$',source)
        if not current_code or not current_name:
            raise RuntimeError("Android export preset lacks version metadata")
        source=source[:current_code.start()]+f"version/code={code}"+source[current_code.end():]
        source=re.sub(r'(?m)^version/name="[^"]+"$',f'version/name="{name}"',source,count=1)
        preset.write_text(source,encoding="utf-8")
        cmd([sys.executable,"scripts/verify_release_provenance.py"],"approved-asset-provenance",env,logdir,90)
        cmd([sys.executable,"scripts/verify_current_baseline.py"],"current-baseline-all",env,logdir,900)
        cmd([sys.executable,"scripts/test_portable_pack_migration.py"],"portable-pack-reuse-negative-tests",env,logdir,90)
        for test in TESTS:isolate_case(test,env,logdir)
        # Imports persist on Stormfather, unlike a fresh GitHub runner.
        cmd([GODOT,"--headless","--path",GAME,"--editor","--import"],"cached-asset-import",env,logdir,1000)
        cmd([sys.executable,"scripts/prepare_content_packs_v218.py"],"prepare-compact-presets",env,logdir,90)
        for script in ("test_project_fingerprint_stability_v242.py","test_active_release_scope.py",
                       "plan_content_reuse_v221.py","test_stable_content_v221.py",
                       "export_changed_content_packs_v223.py"):
            script_args=[sys.executable,"scripts/"+script]
            if script=="plan_content_reuse_v221.py" and previous_tag:script_args.append(previous_tag)
            cmd(script_args,Path(script).stem,env,logdir,900)
        cmd([sys.executable,"scripts/finalize_stable_content_v221.py","android"],
            "finalize-android-manifest",env,logdir,90)
        cmd([GODOT,"--headless","--path",GAME,"--export-release","Android","../dist/unsigned.apk"],
            "export-compact-android",env,logdir,900)
        if not (DIST/"unsigned.apk").is_file():raise RuntimeError("Unsigned Android export absent")
        cmd([sys.executable,"scripts/finalize_stable_content_v221.py","windows"],
            "finalize-windows-manifest",env,logdir,90)
        cmd([GODOT,"--headless","--path",GAME,"--export-release","Windows Desktop","../dist/Forests-of-Hell-PC.exe"],
            "export-compact-windows",env,logdir,900)
        executable=DIST/"Forests-of-Hell-PC.exe"
        pack=DIST/"Forests-of-Hell-PC.pck"
        if not executable.is_file() or not pack.is_file():raise RuntimeError("Compact Windows export incomplete")
        with zipfile.ZipFile(DIST/"Forests-of-Hell-Windows-x64.zip","w",zipfile.ZIP_DEFLATED,compresslevel=6) as archive:
            archive.write(executable,arcname=executable.name)
            archive.write(pack,arcname=pack.name)
        with zipfile.ZipFile(DIST/"Forests-of-Hell-Windows-x64.zip") as archive:
            if archive.testzip() is not None:raise RuntimeError("Windows ZIP integrity check failed")
        cmd([sys.executable,"scripts/prepare-windows-release.py"],"windows-update-manifest",env,logdir,90)
        cmd([GODOT,"--headless","--main-pack",pack,"--script",
             GAME/"tests/music_v217_smoke.gd"],"compact-music-playback",env,logdir,180)
        cmd([sys.executable,"scripts/verify_incremental_content_v223.py"],
            "incremental-pack-sha-gate",env,logdir,150)
        increnv=env.copy()
        increnv["FOH_PACK_DIST"]=str(DIST)
        cmd([GODOT,"--headless","--path",GAME,"--script",
             ROOT/"scripts/ci_incremental_pack_mount_v223.gd"],
            "incremental-pack-mount",increnv,logdir,180)
        cmd([sys.executable,"scripts/verify_compact_release.py"],
            "installed-game-quest-playthrough",increnv,logdir,900)
        validate_apk(env,logdir,name,code)
        cmd([sys.executable,"scripts/prepare-release.py",DIST/"Android-DnD-Roguelike.apk"],
            "android-update-manifest",env,logdir,90)
        cmd([executable,"--headless","--quit-after","3"],"local-windows-executable-launch",env,logdir,120)
        candidate=LOCAL/("v"+name)
        candidate.mkdir(parents=True,exist_ok=True)
        all_names=["Android-DnD-Roguelike.apk","Forests-of-Hell-Windows-x64.zip",
                   "update.json","windows-update.json","content-android.json",
                   "content-windows.json","content-source-fingerprints.json"]
        # The packaged-game gate may download historical reused packs locally.
        # Never re-upload those packs: their manifest URLs/digests are canonical.
        layout=json.loads((DIST/"content-layout.json").read_text(encoding="utf-8"))
        reuse=json.loads((DIST/"content-reuse-plan.json").read_text(encoding="utf-8"))
        for platform in ("android","windows"):
            for entry in layout[platform+"_packs"]:
                if entry["id"] not in reuse[platform]:
                    extra=DIST/entry["file"]
                    if not extra.is_file():raise RuntimeError("Changed content pack is missing: "+str(extra))
                    all_names.append(extra.name)
        metadata={"versionName":name,"versionCode":code,
                  "head":subprocess.check_output(["git","rev-parse","HEAD"],cwd=ROOT,text=True).strip(),
                  "assets":{}}
        for n in all_names:
            src=DIST/n
            if not src.is_file():raise RuntimeError("Required release artifact missing: "+n)
            dst=candidate/n
            shutil.copy2(src,dst)
            if dst.stat().st_size!=src.stat().st_size:raise RuntimeError("Candidate copy truncated: "+n)
            metadata["assets"][n]={"bytes":dst.stat().st_size,"sha256":digest(dst)}
        (candidate/"local-build-verification.json").write_text(json.dumps(metadata,indent=2)+"\n")
        announce("CANDIDATE_READY",candidate,"assets",len(all_names))
        return candidate,metadata,all_names
    finally:
        # Never leave the CI-specific compact presets in the developer's project.
        for file,previous in original.items():
            if previous is None:
                if file.exists():file.unlink()
            else:file.write_bytes(previous)
        announce("EDITOR_PRESETS_RESTORED")
        restore_import_artifacts(dirty_before,logdir)

def publish(name,candidate,metadata,names,env,logdir):
    sha=prep_publish_guard(name)
    if metadata["head"]!=sha:raise RuntimeError("Candidate and current commit differ")
    tag="v"+name
    assets=[str(candidate/n) for n in names]
    cmd(["gh","release","create",tag,*assets,"--target",sha,"--title","Forests of Hell "+tag,
         "--notes","Stormfather-built, tested and production-signed Android/Windows release. "
         "Content packs are checked for reuse by source fingerprint and SHA; no GitHub rebuild is required.",
         "--latest"],"github-release-upload",env,logdir,1200)
    capture=subprocess.check_output(["gh","release","view",tag,"--json","assets,isDraft,isPrerelease,url"],
                                    cwd=ROOT,text=True,env=env)
    remote=json.loads(capture)
    if remote["isDraft"] or remote["isPrerelease"]:raise RuntimeError("Release was not published stable")
    hosted={a["name"]:a for a in remote["assets"]}
    for n in names:
        if n not in hosted or hosted[n]["size"]!=metadata["assets"][n]["bytes"]:
            raise RuntimeError("Hosted release file missing or wrong size: "+n)
    with tempfile.TemporaryDirectory(prefix="foh-hosted-manifests-") as t:
        cmd(["gh","release","download",tag,"-p","update.json","-p","windows-update.json","-D",t],
            "verify-hosted-manifests",env,logdir,120)
        for n in ("update.json","windows-update.json"):
            if digest(Path(t)/n)!=metadata["assets"][n]["sha256"]:
                raise RuntimeError("Hosted manifest does not match locally verified manifest: "+n)
    announce("PUBLISHED_VERIFIED",remote["url"],"assets",len(names))

def main():
    parser=argparse.ArgumentParser(description="Stormfather local-first signed game release")
    parser.add_argument("--mode",choices=("build","publish"),default="build")
    parser.add_argument("--previous-tag",default="",help="Prior published pack tag when rechecking an already published version")
    args=parser.parse_args()
    name,code=version()
    logdir=LOCAL/"logs"/("v"+name+"-"+str(int(time.time())))
    logdir.mkdir(parents=True,exist_ok=True)
    env=os.environ.copy()
    announce("START",args.mode,"version",name,"code",code)
    check_inputs(env)
    if args.mode=="publish":prep_publish_guard(name)
    try:
        # Token is used only in memory for the existing authenticated reuse planner.
        token=subprocess.check_output(["gh","auth","token"],cwd=ROOT,text=True).strip()
        env["GH_TOKEN"]=token
        candidate,meta,names=run_build(env,name,code,logdir,args.previous_tag)
        if args.mode=="publish":publish(name,candidate,meta,names,env,logdir)
        else:announce("LOCAL_BUILD_VERIFIED_UNPUBLISHED","version",name)
        announce("SUCCESS",args.mode,"LOGS",logdir)
    finally:
        env.pop("GH_TOKEN",None)
        env.pop("FOH_ANDROID_STOREPASS",None)

if __name__=="__main__":
    main()
