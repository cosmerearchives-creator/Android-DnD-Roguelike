#!/usr/bin/env python3
"""Generate platform-correct Godot PCK export presets without changing source assets.
The generated preset is CI-only; original export_presets.cfg remains tracked unchanged.
"""
from pathlib import Path
import re, sys, json, collections, os
ROOT=Path(__file__).resolve().parents[1]
GAME=ROOT/"godot"
PRESET=GAME/"export_presets.cfg"
src=PRESET.read_text(encoding="utf-8")
assert src.count('[preset.0]')==1 and src.count('[preset.1]')==1
assert 'export_filter="all_resources"' in src
all_assets=sorted(f for f in (GAME/"assets").rglob("*") if f.is_file() and f.suffix.lower() in {".glb",".png",".jpg",".jpeg",".webp",".svg",".tres",".res",".tscn",".gd",".json",".ogg",".mp3",".wav"})
assert len(all_assets)>150, f"Suspiciously few assets: {len(all_assets)}"
groups:dict[str,list[Path]]=collections.defaultdict(list)
for file in all_assets:
    rel=file.relative_to(GAME).as_posix()
    if rel.startswith("assets/weapons/"):
        c=file.name[0].lower()
        group="weapons-a-g" if c<="g" else "weapons-h-p" if c<="p" else "weapons-q-z"
    elif rel.startswith("assets/weapon_animations/"):
        group="weapon-animations"
    elif rel.startswith(("assets/terrain/","assets/ground_cover/","assets/campfire/")):
        group="environment"
    else:
        group="characters"
    groups[group].append(file)
assert all(groups.get(k) for k in ["characters","environment","weapon-animations","weapons-a-g","weapons-h-p","weapons-q-z"])
# Some image sources are generated in CI for root scenery; include them after
# blender export and asset-gate verification, prior to this script.
def variants(paths):
    return 'PackedStringArray('+', '.join(json.dumps("res://"+x.relative_to(GAME).as_posix()) for x in paths)+')'
base_excludes=variants(all_assets)
# Original preset sections retain platform options and signing path defaults.
pattern=r'(?ms)^\[preset\.(0|1)\]\n(.*?)(?=^\[preset\.(?:0|1)\]|\Z)'
found={int(m.group(1)):m.group(2) for m in re.finditer(pattern,src)}
assert len(found)==2
def render(index:int,platform_index:int,name:str,export_filter:str,asset_files:list[Path]|None):
    body=found[platform_index]
    header,opts=body.split(f'[preset.{platform_index}.options]',1)
    header=re.sub(r'^name=.*$',"name="+json.dumps(name),header,flags=re.M)
    if asset_files is not None:
        header=re.sub(r'^runnable=.*$',"runnable=false",header,flags=re.M)
    header=re.sub(r'^export_filter=.*$',f'export_filter={json.dumps(export_filter)}',header,flags=re.M)
    # Runtime music loads source MP3 bytes, so compact installers must retain
    # them explicitly. Historical content-pack fingerprints remain unchanged.
    include='*.json, audio/*.mp3' if asset_files is None else '*.json'
    header=re.sub(r'^include_filter=.*$', 'include_filter='+json.dumps(include), header,flags=re.M)
    header=re.sub(r'^exclude_filter=.*$', 'exclude_filter=""', header,flags=re.M)
    header=re.sub(r'^export_path=.*$', 'export_path="../dist/'+name.replace(" ","_")+'.pck"', header,flags=re.M)
    assert 'export_filter=' in header
    header=re.sub(r'^export_files=.*\n','',header,flags=re.M)
    files_value=base_excludes if asset_files is None else variants(asset_files)
    header+='export_files='+files_value+'\n'
    return '[preset.%d]\n%s[preset.%d.options]%s' % (index,header,index,opts)
output=[]
for pi in (0,1):
    platform="Android" if pi==0 else "Windows Desktop"
    output.append(render(pi,pi,platform,"exclude",None))
for pi,platform in enumerate(("Android","Windows")):
    for id in sorted(groups):
        name="%s Pack %s" % (platform,id)
        output.append(render(len(output),pi,name,"resources",groups[id]))
PRESET.write_text('\n'.join(output),encoding="utf-8")
layout={
    "version":1,
    "groups":{k:{"count":len(v),"source_bytes":sum(x.stat().st_size for x in v)} for k,v in groups.items()},
    "android_packs":[{"id":k,"preset":f"Android Pack {k}","file":f"foh-android-{k}.pck"} for k in sorted(groups)],
    "windows_packs":[{"id":k,"preset":f"Windows Pack {k}","file":f"foh-windows-{k}.pck"} for k in sorted(groups)]
}
(ROOT/"dist").mkdir(exist_ok=True)
(ROOT/"dist"/"content-layout.json").write_text(json.dumps(layout,indent=2),encoding="utf-8")
for k,v in groups.items():
    print("CONTENT_GROUP",k,len(v),"source_MiB",round(sum(x.stat().st_size for x in v)/1048576,1))
print("PACK_PRESETS_READY",len(output),"original source assets unchanged")
