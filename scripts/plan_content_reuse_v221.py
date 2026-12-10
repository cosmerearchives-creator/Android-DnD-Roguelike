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

# Preserve the exact bytes previously used for the published v0.3.239
# source fingerprints. Future changes to renderer/import settings still count.
BASELINE_PROJECT_CONFIG=(ROOT/"scripts/content_import_project_baseline_v239.cfg").read_bytes()
def project_import_fingerprint_bytes(content):
    """Return published-compatible bytes if only non-import settings changed.

    The original pack hashes included project.godot verbatim. Preserve those
    existing hashes for UI/window/autoload edits, but invalidate if actual
    importer/render settings or engine features change.
    """
    def import_settings(data):
        section=b""
        relevant=[]
        for raw in data.splitlines():
            line=raw.strip()
            if not line or line.startswith(b";"):continue
            if line.startswith(b"[") and line.endswith(b"]"):
                section=line[1:-1]
                continue
            if b"=" not in line:continue
            key,value=line.split(b"=",1)
            key=key.strip()
            # Godot 4.5 writes its versioned default feature declaration when
            # opening project.godot in the editor. The published v0.3.239
            # baseline implicitly used the same 4.5 feature set. Treat only
            # this exact default as equivalent; new/changed features still
            # invalidate all affected packs, as do renderer/import settings.
            if section==b"application" and key==b"config/features" and value.strip()==b'PackedStringArray("4.5")':
                continue
            if (section in (b"rendering",b"importer_defaults",b"filesystem")
                    or (section==b"application" and key==b"config/features")):
                relevant.append((section,key,value.strip()))
        return tuple(sorted(relevant))
    if import_settings(content)==import_settings(BASELINE_PROJECT_CONFIG):
        return BASELINE_PROJECT_CONFIG
    return content

def fingerprint(group):
    """Hash checked-in original sources + import settings, never rebuilt PCK bytes.

    Procedurally generated root scenery exports are not included directly:
    the original checked-in Blender/exporter sources determine those files.
    """
    if (ROOT/"scripts/release_scope_v281.json").exists():
        from active_release_scope import fingerprint as active_fingerprint
        return active_fingerprint(group)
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
    # Compare the committed configuration to the original asset-import
    # baseline. Godot's editor may rewrite comments/formatting in a worktree.
    # Screen orientation and viewport size never affect the exported PCKs.
    project=subprocess.check_output(["git","-C",str(ROOT),"show","HEAD:godot/project.godot"])
    hash.update(project_import_fingerprint_bytes(project))
    # Historical hashes included this export-preset generator byte-for-byte.
    # Pin that exact published input; do not hash newer installer-only choices.
    # The stored baseline is needed because GitHub Actions checks out shallow
    # history and may not have historical commit objects locally.
    legacy_exporter=(ROOT/"scripts/content_pack_exporter_baseline_v269.py").read_bytes()
    if hashlib.sha256(legacy_exporter).hexdigest()!="5615ff1655f471372f1a6ba4dd8d4370f074561899eebd6db42194c3edec9335":
        raise ValueError("Published content-exporter baseline checksum changed")
    current_exporter=(ROOT/"scripts/prepare_content_packs_v218.py").read_bytes()
    # Fail closed on *any* additional exporter changes until we establish
    # whether they alter source asset grouping/import or actual PCK contents.
    old_filter=b"    header=re.sub(r'^include_filter=.*$', 'include_filter=\"*.json\"', header,flags=re.M)"
    new_filter=(
        b"    # Runtime music loads source MP3 bytes, so compact installers must retain\n"
        b"    # them explicitly. Historical content-pack fingerprints remain unchanged.\n"
        b"    include='*.json, audio/*.mp3' if asset_files is None else '*.json'\n"
        b"    header=re.sub(r'^include_filter=.*$', 'include_filter='+json.dumps(include), header,flags=re.M)"
    )
    if legacy_exporter.count(old_filter)!=1:
        raise ValueError("Historical content exporter baseline is damaged")
    if current_exporter not in (legacy_exporter,legacy_exporter.replace(old_filter,new_filter)):
        raise ValueError("Content exporter changed beyond approved installer-only MP3 filter; review source asset compatibility")
    hash.update(legacy_exporter)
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

# The first Stormfather-published Android pack (v0.3.286) was needlessly
# regenerated: its source hash disagreed with the prior GitHub-run hash even
# though the committed input trees were identical. Verify source equivalence
# against the ORIGINAL published v0.3.282 pack before rescuing its URL.
PORTABLE_ANDROID_ANCHOR="v0.3.285"
PORTABLE_ANDROID_CONTENT_TAG="v0.3.282"
PACK_INPUT_PATHS=(
    "godot/assets", "godot/mobile_textures", "godot/generated_ground",
    "godot/mobile_texture_manifest.json",
    "godot/addons/mobile_textures/export.gd", "godot/project.godot",
    "scripts/release_scope_v281.json", "scripts/active_release_scope.py",
    "scripts/prepare_content_packs_v218.py",
)
WORKFLOW_PATH=".github/workflows/godot-android.yml"

def same_committed_pack_inputs(source_commit,root=ROOT,check_worktree=True):
    """Fail closed unless tracked source assets and import/export rules match.

    check_worktree=False compares commits only: during a build Godot's reimport
    rewrites extracted textures in the worktree, which are not source edits.
    """
    if not re.fullmatch(r"[a-f0-9]{40}",source_commit):return False
    git=["git","-C",str(root)]
    if subprocess.run(git+["cat-file","-e",source_commit+"^{commit}"],
                      stdout=subprocess.DEVNULL,stderr=subprocess.DEVNULL).returncode!=0:
        return False
    # Reject worktree edits too: only a published, checked-in source tree is safe.
    dirty=subprocess.check_output(git+["status","--porcelain","--untracked-files=no","--",*PACK_INPUT_PATHS],text=True)
    if check_worktree and dirty.strip():return False
    changed=subprocess.run(git+["diff","--quiet",source_commit,"HEAD","--",*PACK_INPUT_PATHS],
                           stdout=subprocess.DEVNULL,stderr=subprocess.DEVNULL)
    if changed.returncode!=0:return False
    try:
        old_workflow=subprocess.check_output(git+["show",source_commit+":"+WORKFLOW_PATH],text=True)
        new_workflow=(root/WORKFLOW_PATH).read_text(encoding="utf-8-sig")
    except (OSError,subprocess.CalledProcessError):
        return False
    pinned=r"\bV=(\d+\.\d+\.\d+)"
    old_version=re.search(pinned,old_workflow)
    new_version=re.search(pinned,new_workflow)
    return bool(old_version and new_version and old_version.group(1)==new_version.group(1))

# How far back to look for an already-published pack with identical sources.
# One odd build must not force a re-download in it AND in the build after it.
LOOKBACK_RELEASES=12

def older_releases(previous_tag):
    """Published releases older than previous_tag, newest first."""
    listed=read_json(API.removesuffix("/tags/")+"?per_page="+str(LOOKBACK_RELEASES+4))
    published=[r for r in listed if not r.get("draft") and not r.get("prerelease")]
    tags=[r["tag_name"] for r in published]
    if previous_tag not in tags:return []
    start=tags.index(previous_tag)+1
    return published[start:start+LOOKBACK_RELEASES]

def find_matching_pack(group,sha256,candidates):
    """First (newest) candidate whose published source fingerprint is identical.

    candidates yields (packs_by_id, fingerprints_by_group) pairs.
    """
    for by_id,sigs in candidates:
        if group in by_id and sigs.get(group,{}).get("sha256")==sha256:
            return by_id[group]
    return None

def refuse_unexplained_rebuild(group,previous_tag,previous_commit,root=ROOT):
    """Stop a release that would make players re-download unchanged content."""
    if os.environ.get("FOH_ALLOW_PACK_REBUILD")=="1":return
    if not same_committed_pack_inputs(previous_commit,root,check_worktree=False):return
    raise SystemExit(
        "NO_REDOWNLOAD_RELEASE_BLOCKED: the '"+group+"' pack looks changed, but no model, "
        "texture or import setting was edited since "+previous_tag+". Godot most likely "
        "re-extracted textures differently on this PC; compare this build's "
        "import-regenerated-restored.txt (or git status on godot/assets) with the previous "
        "build's list, then rebuild. Set FOH_ALLOW_PACK_REBUILD=1 only to publish a new pack on purpose.")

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
    # A packaging-only change invalidated every source hash in v0.3.271
    # because the historical fingerprint included the whole export preset
    # generator. The original GLBs, rigs, textures and import settings did NOT
    # change. For this repair, compare with a verified pre-regression release,
    # but ONLY reuse when the entire per-group published fingerprint matches.
    # This also retains the previously approved v0.3.241 recovery.
    rescue_anchor={"v0.3.241":"v0.3.239","v0.3.271":"v0.3.269"}.get(previous_tag,"")
    rescue_old={}
    rescue_sigs={}
    rescue_commit=""
    if rescue_anchor:
        rescue_release=prior_release(rescue_anchor)
        rescue_old={p:prior_manifest(rescue_release,p) for p in ("android","windows")}
        rescue_asset=next((x for x in rescue_release["assets"] if x["name"]=="content-source-fingerprints.json"),None)
        assert rescue_asset,"Missing source fingerprints on verified anchor "+rescue_anchor
        rescue_sigs=read_json(f"{REPO}/releases/download/{rescue_anchor}/content-source-fingerprints.json").get("groups",{})
        rescue_commit=str(rescue_release.get("target_commitish",""))
        assert set(rescue_sigs)==set(layout["groups"]), "Incomplete verified recovery fingerprints"
        print("RECOVER_ORIGINAL_PUBLISHED_CONTENT",rescue_anchor,flush=True)
    # Cross-host fingerprint migration: the v0.3.285 Android manifest points
    # to the published v0.3.282 character pack. Prefer it over v0.3.286's
    # redundant replacement only if all committed asset/import inputs, the
    # Godot engine pin, and the approved pack member count still match.
    portable_android={}
    if "characters" in sigs:
        anchor=prior_release(PORTABLE_ANDROID_ANCHOR)
        original_pack=prior_release(PORTABLE_ANDROID_CONTENT_TAG)
        original_commit=str(original_pack.get("target_commitish",""))
        anchor_signature=read_json(f"{REPO}/releases/download/{PORTABLE_ANDROID_ANCHOR}/content-source-fingerprints.json").get("groups",{}).get("characters",{})
        android_rows={str(row["id"]):row for row in prior_manifest(anchor,"android")["packs"]}
        candidate=android_rows.get("characters",{})
        if (candidate.get("release")==PORTABLE_ANDROID_CONTENT_TAG
                and int(anchor_signature.get("count",-1))==int(sigs["characters"]["count"])
                and same_committed_pack_inputs(original_commit)):
            portable_android["characters"]=candidate
            print("PACK_SOURCE_EQUIVALENT", "android", "characters",
                  PORTABLE_ANDROID_CONTENT_TAG, "tracked_input_tree_and_engine_match",flush=True)
        else:
            print("PACK_SOURCE_EQUIVALENCE_UNPROVEN", "android", "characters",flush=True)
    reuse={}
    source_commit=str(release.get("target_commitish",""))
    history=[]
    def earlier_candidates(platform):
        """Fetch older manifests only when the newest release does not match."""
        if not history:history.append(older_releases(previous_tag))
        for older in history[0]:
            names={a["name"] for a in older["assets"]}
            if not {"content-source-fingerprints.json","content-"+platform+".json"}<=names:continue
            tag=older["tag_name"]
            older_sigs=read_json(f"{REPO}/releases/download/{tag}/content-source-fingerprints.json").get("groups",{})
            yield {str(row["id"]):row for row in prior_manifest(older,platform)["packs"]},older_sigs
    prior_verification={}
    def ensure_verified_old(entry):
        ref=str(entry["release"])
        if ref not in prior_verification:prior_verification[ref]=prior_release(ref)
        published=prior_verification[ref]
        asset=next((asset for asset in published["assets"] if asset["name"]==entry["file"]),None)
        if asset is None or int(asset["size"])!=int(entry["size"]) or asset.get("digest")!="sha256:"+entry["sha256"]:
            raise ValueError("Historical content asset checksum/size missing or mismatch: "+ref+"/"+entry["file"])

    for platform in ("android","windows"):
        previous_ids={str(row["id"]):row for row in old[platform]["packs"]}
        candidates=[(previous_ids,old_sigs,source_commit)]
        if rescue_old:
            recovered_ids={str(row["id"]):row for row in rescue_old[platform]["packs"]}
            candidates.append((recovered_ids,rescue_sigs,rescue_commit))
        reuse[platform]={}
        for row in layout[platform+"_packs"]:
            group=row["id"]
            matching=portable_android.get(group) if platform=="android" else None
            if matching is None:
                for by_id,candidate_sigs,candidate_commit in candidates:
                    a=candidate_sigs.get(group,{})
                    if group not in by_id:
                        continue
                    if (a.get("sha256")==sigs[group]["sha256"]) or (not candidate_sigs and _unchanged_from_first_release(group,candidate_commit)):
                        matching=by_id[group]
                        break
            if matching is None:
                matching=find_matching_pack(group,sigs[group]["sha256"],earlier_candidates(platform))
            if matching is None and group in old_sigs:
                refuse_unexplained_rebuild(group,previous_tag,source_commit)
            if matching is not None:
                assert matching["url"]==f"{REPO}/releases/download/{matching['release']}/{matching['file']}"
                assert re.fullmatch("[a-f0-9]{64}",matching["sha256"])
                # Validate hosted SHA and size rather than trusting metadata.
                ensure_verified_old(matching)
                reuse[platform][group]=matching
                print("PACK_REUSED",platform,group,matching["release"],matching["sha256"][:16],flush=True)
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
