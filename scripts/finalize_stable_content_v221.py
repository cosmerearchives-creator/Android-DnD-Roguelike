#!/usr/bin/env python3
"""Reuse published checksums, and stage changed packs only."""
import json,hashlib,pathlib,sys
root=pathlib.Path(__file__).resolve().parents[1]
out=root/"dist"
platform=sys.argv[1]
assert platform in ("android","windows")
layout=json.loads((out/"content-layout.json").read_text(encoding="utf-8"))
reuse=json.loads((out/"content-reuse-plan.json").read_text(encoding="utf-8"))
version=dict(line.split("=",1) for line in (root/"version.properties").read_text().splitlines() if "=" in line)
tag="v"+version["versionName"]
entries=[]
for item in layout[platform+"_packs"]:
    group=item["id"]
    if group in reuse[platform]:
        entry=reuse[platform][group]
        assert entry["id"]==group
        assert str(entry["url"]).endswith("/"+entry["release"]+"/"+entry["file"])
        entries.append(entry)
        continue
    path=out/item["file"]
    assert path.is_file() and path.stat().st_size>1000,(group,path)
    sha=hashlib.file_digest(path.open("rb"),"sha256").hexdigest()
    entries.append({"id":group,"file":path.name,"release":tag,
       "url":f"https://github.com/cosmerearchives-creator/Android-DnD-Roguelike/releases/download/{tag}/{path.name}",
       "size":path.stat().st_size,"sha256":sha})
    print("NEW_PACK",platform,group,len(entries),path.stat().st_size)
payload={"schema":1,"platform":platform,"versionCode":int(version["versionCode"]),"versionName":version["versionName"],"packs":entries}
text=json.dumps(payload,sort_keys=True,indent=2)+"\n"
(out/f"content-{platform}.json").write_text(text,encoding="utf-8")
(root/"godot"/"content-manifest.json").write_text(text,encoding="utf-8")
print("STABLE_PACK_MANIFEST",platform, "download_count",sum(1 for e in entries if e["release"]==tag), "total",len(entries))
