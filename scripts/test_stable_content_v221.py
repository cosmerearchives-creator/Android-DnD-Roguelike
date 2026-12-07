#!/usr/bin/env python3
"""Release gate: no 2GB re-download for a source-identical v0.3.221 update."""
from pathlib import Path
import json,re
root=Path(__file__).resolve().parents[1]
dist=root/"dist"
version=dict(line.split("=",1) for line in (root/"version.properties").read_text().splitlines() if "=" in line)
layout=json.loads((dist/"content-layout.json").read_text(encoding="utf-8"))
reused=json.loads((dist/"content-reuse-plan.json").read_text(encoding="utf-8"))
sigs=json.loads((dist/"content-source-fingerprints.json").read_text(encoding="utf-8"))
assert sigs["schema"]==1 and set(sigs["groups"])==set(layout["groups"]) and sigs["groups"]
assert all(re.fullmatch(r"[a-f0-9]{64}",row["sha256"]) for row in sigs["groups"].values())
for platform in ("android","windows"):
    expected={item["id"] for item in layout[platform+"_packs"]}
    assert expected==set(layout["groups"])
    assert set(reused[platform]).issubset(expected)
    for group,entry in reused[platform].items():
        assert entry["id"]==group
        assert entry["release"].startswith("v")
        assert entry["url"]=="https://github.com/cosmerearchives-creator/Android-DnD-Roguelike/releases/download/"+entry["release"]+"/"+entry["file"]
        assert re.fullmatch(r"[a-f0-9]{64}",entry["sha256"])
        assert entry["size"]>1000
    print("STABLE_CONTENT_REUSE",platform,"reused",len(reused[platform]),"of",len(expected))
if version["versionName"] in ("0.3.242","0.3.243","0.3.244"):
    # Recovery release must point back to previously verified source-identical
    # packs, rather than ask every existing Android user for another 2.06 GB.
    for platform in ("android","windows"):
        assert len(reused[platform])==6, (
            "Refusing to republish 2 GB for a source-identical asset update: "+
            platform+" reused "+str(len(reused[platform]))+"/6")
        assert all(v["release"] in ("v0.3.227","v0.3.228") for v in reused[platform].values()),(
            "v0.3.242 through v0.3.244 must reuse original verified PCKs")
    print("NO_REDOWNLOAD_V242_V244_GATE_OK 12 original hosted PCKs")
if version["versionName"] in ("0.3.272","0.3.273","0.3.274","0.3.275"):
    # Repair the accidental v0.3.271 invalidation of every original pack.
    # Fail the release before any export if users would redownload even one.
    # All six source asset groups and their original import settings are
    # unchanged since the verified v0.3.269 release.
    import importlib.util
    spec=importlib.util.spec_from_file_location("stable_reuse",root/"scripts/plan_content_reuse_v221.py")
    module=importlib.util.module_from_spec(spec)
    spec.loader.exec_module(module)
    anchor=module.prior_release("v0.3.269")
    for platform in ("android","windows"):
        expected=module.prior_manifest(anchor,platform)
        expected_by_id={str(e["id"]):e for e in expected["packs"]}
        assert len(reused[platform])==len(expected_by_id)==6,(
            "NO_REDOWNLOAD_RELEASE_BLOCKED: "+platform+" reused "+
            str(len(reused[platform]))+"/6 original packs")
        for group,entry in reused[platform].items():
            old=expected_by_id[group]
            assert all(entry[key]==old[key] for key in ("id","release","file","url","sha256","size")),(
                "NO_REDOWNLOAD_RELEASE_BLOCKED: cached "+group+" changed identity")
    print("NO_REDOWNLOAD_V272_V273_GATE_OK both platforms retain exact 12 published pack IDs/URLs/SHA256/sizes")

if version["versionName"]=="0.3.221":
    # First migration must point to the 0.3.220 binaries already cached by
    # existing players; accidentally rebuilding all would be a release blocker.
    for platform in ("android","windows"):
        assert len(reused[platform])==6,"v0.3.221 must reuse ALL unchanged published packs"
        assert all(item["release"]=="v0.3.220" for item in reused[platform].values())
    print("NO_REDOWNLOAD_V221_GATE_OK 12 unchanged hosted asset packs")
print("STABLE_CONTENT_SOURCE_VERSION_GATE_OK")
