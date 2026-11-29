#!/usr/bin/env python3
"""Stable content-packs: carry unchanged verified published PCKs across releases.

The key is a SHA256 over each pack's source files and import configuration,
NOT the newly exported .pck bytes. Reuse the exact original published release
URL/digest; never rewrite models, skeletons, imported textures or old packs.
"""
import hashlib,json,pathlib,sys,urllib.request,re,os,subprocess
ROOT=pathlib.Path(__file__).resolve().parents[1]
DIST=ROOT/"dist"
GAME=ROOT/"godot"
REPO="https://github.com/cosmerearchives-creator/Android-DnD-Roguelike"
API="https://api.github.com/repos/cosmerearchives-creator/Android-DnD-Roguelike/releases/tags/"
ASSETS={"glb",".png"}
def read_json(url):
    headers={"Accept":"application/vnd.github+json","User-Agent":"ForestsOfHell-Asset-Reuse"}
    if url.startswith("https://api.github.com/") and os.environ.get("GH_TOKEN"):headers["Authorization"]="Bearer "+os.environ["GH_TOKEN"]
    request=urllib.request.Request(url,headers=headers)
    with urllib.request.urlopen(request,timeout=35) as response:return json.load(response)

def fingerprint(group):
    """Hash checked-in original sources + import settings, never rebuilt PCK bytes.

    Procedurally generated root scenery exports are not included directly:
    the original checked-in Blender/exporter sources determine those files.
    """
    tracked=subprocess.check_output(["git","-C",str(ROOT),"ls-files","-z","godot/assets"]).decode().split("\0")
    paths=[]
    for name in tracked:
        if not name or name.endswith(".import"):continue
        p=ROOT/name
        if not p.is_file() or p.suffix.lower() not in {".glb",".png",".jpg",".jpeg",".webp",".svg",".tres",".res",".tscn",".gd",".json",".ogg",".mp3",".wav"}:continue
        rel=p.relative_to(GAME).as_posix()
        if rel.startswith("assets/weapons/"):
            c=p.name[0].lower()
            owner="weapons-a-g" if c<="g" else "weapons-h-p" if c<="p" else "weapons-q-z"
        elif rel.startswith("assets/weapon_animations/"):owner="weapon-animations"
        elif rel.startswith(("assets/terrain/","assets/ground_cover/","assets/campfire/")):owner="environment"
        else:owner="characters"
        if owner==group:paths.append(p)
    assert paths,group
    hash=hashlib.sha256()
    hash.update(b"forests-source-content-v2-import-settings-and-generator-v1\n")
    # Asset imports may change if Godot's version or project-level import
    # settings change. VersionCode/versionName are deliberately excluded.
    workflow=(ROOT/".github/workflows/godot-android.yml").read_text(encoding="utf-8")
    engine=re.search(r"\bV=(\d+\.\d+\.\d+)",workflow)
    assert engine, "Missing pinned Godot version in release workflow"
    hash.update(("godot-engine="+engine.group(1)+"\n").encode())
    hash.update((ROOT/"godot/project.godot").read_bytes())
    hash.update((ROOT/"scripts/prepare_content_packs_v218.py").read_bytes())
    for path in sorted(paths):
        rel=path.relative_to(GAME).as_posix()
        hash.update((rel+"\0").encode("utf-8"))
        with path.open("rb") as stream:
            while chunk:=stream.read(1024*1024):hash.update(chunk)
        meta=path.with_suffix(path.suffix+".import")
        if meta.is_file():
            text=meta.read_text(encoding="utf-8")
            settings=text.split("[params]",1)[-1] if "[params]" in text else ""
            hash.update(settings.encode("utf-8"))
    if group in ("characters","environment"):
        for name in ("godot/export_models.py","blender/create_character.py"):
            source=ROOT/name
            if source.is_file():
                hash.update(name.encode())
                hash.update(source.read_bytes())
    return hash.hexdigest(),len(paths)

def _unchanged_from_first_release(group,source_commit):
    """One-time migration for v0.3.220 which predates fingerprints."""
    if not re.fullmatch("[a-f0-9]{40}",source_commit):return False
    paths={
        "weapons-a-g":["godot/assets/weapons"],
        "weapons-h-p":["godot/assets/weapons"],
        "weapons-q-z":["godot/assets/weapons"],
        "weapon-animations":["godot/assets/weapon_animations"],
        "environment":["godot/assets/terrain","godot/assets/ground_cover","godot/assets/campfire"],
        "characters":["godot/assets/appearance","godot/assets/female_no_race_base.glb","godot/assets"],
    }.get(group,[])
    # The v0.3.220 baseline had no fingerprints. Verify the ENTIRE contents
    # of godot/assets including masks, bone maps, material imports.
    # Conservative: changes to any content group force rebuilding all six
    # for this first migration; later group hashes permit selective updates.
    paths=["godot/assets","godot/export_models.py","blender/create_character.py",
           "godot/export_presets.cfg","godot/project.godot",
           "scripts/prepare_content_packs_v218.py"]
    # GitHub actions/checkout defaults to shallow depth=1. Fetch the exact
    # old release commit for a meaningful immutable git tree comparison.
    object_name=source_commit+'^{commit}'
    if subprocess.run(['git','-C',str(ROOT),'cat-file','-e',object_name],
                      stdout=subprocess.DEVNULL,stderr=subprocess.DEVNULL).returncode!=0:
        subprocess.run(['git','-C',str(ROOT),'fetch','--no-tags','--depth=1',
                        'origin',source_commit],check=True)
    check=subprocess.run(['git','-C',str(ROOT),'diff','--quiet',source_commit,'HEAD','--',*paths],
                         stdout=subprocess.DEVNULL,stderr=subprocess.DEVNULL)
    if check.returncode!=0:
        changed=subprocess.check_output(['git','-C',str(ROOT),'diff','--name-only',source_commit,'HEAD','--',*paths],text=True)
        print('MIGRATION_TRACKED_DIFF',group,repr(changed[:2000]),flush=True)
    return check.returncode==0

def prior_release(version):
    return read_json(API+version)

def prior_manifest(release,platform):
    name="content-"+platform+".json"
    match=next((x for x in release["assets"] if x["name"]==name),None)
    assert match,name
    return read_json(f"{REPO}/releases/download/{release['tag_name']}/{name}")

def build(previous_tag):
    release=prior_release(previous_tag)
    old={p:prior_manifest(release,p) for p in ("android","windows")}
    layout=json.loads((DIST/"content-layout.json").read_text(encoding="utf-8"))
    sigs={}
    for group in layout["groups"]:
        digest,count=fingerprint(group)
        sigs[group]={"sha256":digest,"count":count}
    old_sigs={}
    # Prefer the last source-fingerprints carried in the stable release.
    match=next((x for x in release["assets"] if x["name"]=="content-source-fingerprints.json"),None)
    if match:
        old_sigs=read_json(f"{REPO}/releases/download/{previous_tag}/content-source-fingerprints.json").get("groups",{})
    reuse={}
    source_commit=str(release.get("target_commitish",""))
    prior_verification={}
    def ensure_verified_old(entry):
        ref=str(entry["release"])
        if ref not in prior_verification:prior_verification[ref]=prior_release(ref)
        published=prior_verification[ref]
        asset=next((asset for asset in published["assets"] if asset["name"]==entry["file"]),None)
        if asset is None or int(asset["size"])!=int(entry["size"]) or asset.get("digest")!="sha256:"+entry["sha256"]:
            raise ValueError("Historical content asset checksum/size missing or mismatch: "+ref+"/"+entry["file"])

    for platform in ("android","windows"):
        by_id={str(row["id"]):row for row in old[platform]["packs"]}
        reuse[platform]={}
        for row in layout[platform+"_packs"]:
            group=row["id"]
            a=old_sigs.get(group,{})
            if group in by_id and ((a.get("sha256")==sigs[group]["sha256"]) or (not old_sigs and _unchanged_from_first_release(group,source_commit))):
                old_entry=by_id[group]
                assert old_entry["url"]==f"{REPO}/releases/download/{old_entry['release']}/{old_entry['file']}"
                assert re.fullmatch("[a-f0-9]{64}",old_entry["sha256"])
                # Confirm the original hosted binary really matches its claimed
                # digest, even when carried from an older GitHub release.
                ensure_verified_old(old_entry)
                reuse[platform][group]=old_entry
                print("PACK_REUSED",platform,group,old_entry["release"],old_entry["sha256"][:16],flush=True)
            else:
                print("PACK_CHANGED",platform,group,"source",sigs[group]["sha256"][:16],flush=True)
    (DIST/"content-reuse-plan.json").write_text(json.dumps(reuse,indent=2,sort_keys=True)+"\n",encoding="utf-8")
    (DIST/"content-source-fingerprints.json").write_text(json.dumps({"schema":1,"groups":sigs},indent=2,sort_keys=True)+"\n",encoding="utf-8")
    return reuse

if __name__=="__main__":
    prior=sys.argv[1] if len(sys.argv)>1 else read_json("https://api.github.com/repos/cosmerearchives-creator/Android-DnD-Roguelike/releases/latest")["tag_name"]
    current=dict(line.strip().split("=",1) for line in (ROOT/"version.properties").read_text().splitlines() if "=" in line)
    assert prior!="v"+current["versionName"], "Cannot reuse assets from release being built"
    print("PRIOR_VERIFIED_RELEASE",prior,flush=True)
    build(prior)
