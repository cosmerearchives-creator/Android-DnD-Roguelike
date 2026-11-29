#!/usr/bin/env python3
"""Embed exact per-platform pack manifest and publish same checksum metadata."""
import json, hashlib, pathlib, sys
root=pathlib.Path(__file__).resolve().parents[1]
platform=sys.argv[1] if len(sys.argv)>1 else ""
assert platform in ("android","windows"), "Usage: ... android|windows"
out=root/"dist"
layout=json.loads((out/"content-layout.json").read_text(encoding="utf-8"))
version=dict(line.strip().split("=",1) for line in (root/"version.properties").read_text().splitlines() if "=" in line)
tag="v"+version["versionName"]
result={"schema":1,"platform":platform,"versionCode":int(version["versionCode"]),"versionName":version["versionName"],"packs":[]}
for item in layout[platform+"_packs"]:
    path=out/item["file"]
    assert path.is_file() and path.stat().st_size>1000,(item,path)
    size=path.stat().st_size
    assert size<2_000_000_000, f"GitHub release pack >=2GB limit: {path} {size}"
    hasher=hashlib.sha256()
    with path.open("rb") as f:
        for chunk in iter(lambda:f.read(4*1024*1024),b""):
            hasher.update(chunk)
    result["packs"].append({"id":item["id"],"file":path.name,"release":tag,"url":f"https://github.com/cosmerearchives-creator/Android-DnD-Roguelike/releases/download/{tag}/{path.name}","size":size,"sha256":hasher.hexdigest()})
    print("PACK_SIGNED_FOR_MANIFEST",platform,path.name,size,hasher.hexdigest()[:16])
payload=json.dumps(result,sort_keys=True,indent=2)+"\n"
(out/f"content-{platform}.json").write_text(payload,encoding="utf-8")
(root/"godot"/"content-manifest.json").write_text(payload,encoding="utf-8")
print("CONTENT_MANIFEST_READY",platform,"packs",len(result["packs"]),"bytes",sum(x["size"] for x in result["packs"]))
