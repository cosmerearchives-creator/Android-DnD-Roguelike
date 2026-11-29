"""Import exact user-supplied GLB bytes; maintain every variant and all embedded maps."""
import hashlib
import json
import re
import shutil
from pathlib import Path

root = Path(r"G:\ChatGPT Projects\Forests of Hell")
repo = root / "ForestsOfHellSource"
source = root / "Weapon Import"
dest = repo / "godot/assets/weapons"
dest.mkdir(parents=True, exist_ok=True)
families = {
    "one_handed_slash": ["longsword","shortsword","scimitar","battleaxe","handaxe","sickle"],
    "one_handed_thrust": ["rapier","dagger","shortsword"],
    "one_handed_blunt": ["mace","club","warhammer","light_hammer","morningstar","war_pick"],
    "two_handed_slash": ["greatsword","greataxe"],
    "two_handed_blunt": ["maul","greatclub"],
    "polearm_thrust": ["spear","pike","lance","trident","javelin"],
    "polearm_sweep": ["glaive","halberd","quarterstaff"],
    "bow": ["shortbow","longbow"],
    "crossbow_two": ["light_crossbow","heavy_crossbow"],
    "crossbow_one": ["hand_crossbow"],
    "flexible": ["whip","flail"],
    "thrown": ["dagger","handaxe","light_hammer","javelin","spear","dart","trident","net"],
    "specialized": ["sling","blowgun","dart","net"],
}
preferred = [
    "one_handed_thrust","one_handed_slash","one_handed_blunt",
    "two_handed_slash","two_handed_blunt","polearm_thrust","polearm_sweep",
    "bow","crossbow_two","crossbow_one","flexible","thrown","specialized",
]
# Prefer slash for shortsword's first-class melee family; thrust for dagger/rapier.
preferred_by_item={"shortsword":"one_handed_slash","dagger":"one_handed_thrust","rapier":"one_handed_thrust","net":"thrown","dart":"thrown"}
aliases = {
    "battle axe":"battleaxe","warpick":"war_pick","staff":"quarterstaff",
    "light hammer":"light_hammer","heavy croossbow":"heavy_crossbow",
    "lightr crossbow":"light_crossbow","light crossbow":"light_crossbow",
    "hand crossbow":"hand_crossbow","javalin":"javelin","blowgun dart":"dart",
}
def canonical(name):
    clean=re.sub(r"\s+\d+$","",name.lower().removesuffix(".glb")).strip()
    return aliases.get(clean,clean.replace(" ","_"))
def digest(p):
    sha=hashlib.sha256()
    with p.open("rb") as handle:
        for chunk in iter(lambda:handle.read(4*1024*1024),b""):sha.update(chunk)
    return sha.hexdigest()
items={}
by_sha={}
for src in sorted(source.glob("*.glb"),key=lambda p:p.name.lower()):
    if src.name.lower()=="animation package.glb":
        continue
    item=canonical(src.name)
    options=[family for family,names in families.items() if item in names]
    if not options:raise RuntimeError("Weapon missing spreadsheet family: "+src.name)
    key=digest(src)
    if key not in by_sha:
        filename=re.sub(r"[^a-z0-9]+","_",src.stem.lower()).strip("_")+".glb"
        target=dest/filename
        if not target.exists() or digest(target)!=key:shutil.copy2(src,target)
        if digest(target)!=key:raise RuntimeError("Byte preservation failed: "+src.name)
        by_sha[key]="res://assets/weapons/"+filename
    entry={"name":src.stem,"source_filename":src.name,"sha256":key,
        "size_bytes":src.stat().st_size,"path":by_sha[key],
        "families":options,"family":preferred_by_item.get(item,next(f for f in preferred if f in options))}
    items.setdefault(item,[]).append(entry)
for options in items.values():
    options.sort(key=lambda x:x["name"].casefold())
catalog={
    "animation_package_sha256":digest(source/"animation package.glb"),
    "animation_package_path":"res://assets/weapon_animations/animation_package.glb",
    "source_file_count":sum(len(v) for v in items.values()),
    "unique_file_count":len(by_sha),"items":items,
}
anim_dir=repo/"godot/assets/weapon_animations"
anim_dir.mkdir(parents=True,exist_ok=True)
anim_target=anim_dir/"animation_package.glb"
if not anim_target.exists() or digest(anim_target)!=catalog["animation_package_sha256"]:
    shutil.copy2(source/"animation package.glb",anim_target)
assert digest(anim_target)==catalog["animation_package_sha256"]
(repo/"godot/weapon_manifest.json").write_text(json.dumps(catalog,indent=2)+"\n",encoding="utf-8")
print("IMPORTED",catalog["source_file_count"],"named variants,",catalog["unique_file_count"],
      "unique exact-byte GLBs across",len(items),"weapon categories, plus 19 original clips.")
print("TOTAL_BYTES",sum(x.stat().st_size for x in dest.glob("*.glb"))+anim_target.stat().st_size)
