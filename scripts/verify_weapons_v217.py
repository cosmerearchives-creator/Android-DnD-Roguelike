"""CI gate: every user-provided weapon/source animation remains exact-byte intact."""
import hashlib
import json
import struct
from pathlib import Path

root=Path(__file__).resolve().parents[1]
godot=root/"godot"
manifest=json.loads((godot/"weapon_manifest.json").read_text(encoding="utf-8"))
items=manifest["items"]
assert len(items)==37
assert manifest["source_file_count"]==72
assert manifest["unique_file_count"]==70
all_rows=[row for choices in items.values() for row in choices]
assert len(all_rows)==72
assert all(row["families"] and row["family"] in row["families"] for row in all_rows)
assert len({row["source_filename"].lower() for row in all_rows})==72
asset_cache={}
def read_glb(path):
    with path.open("rb") as f:
        magic,version,length=struct.unpack("<III",f.read(12))
        assert magic==0x46546c67 and version==2 and length==path.stat().st_size,(path,magic,version,length)
        count,kind=struct.unpack("<II",f.read(8))
        assert kind==0x4E4F534A
        return json.loads(f.read(count))
for row in all_rows:
    name=row["path"]
    path=godot/name.removeprefix("res://")
    assert path.exists(),name
    if name not in asset_cache:
        sha=hashlib.sha256(path.read_bytes()).hexdigest()
        glb=read_glb(path)
        assert glb.get("meshes") and glb.get("materials")
        # The supplied Whip source intentionally has a simple PBR material
        # with no image references. Do not invent/downscale texture maps.
        images=glb.get("images",[])
        if not images:
            assert name=="res://assets/weapons/whip.glb"
            assert all(not m.get("normalTexture") and not m.get("pbrMetallicRoughness",{}).get("baseColorTexture") and not m.get("pbrMetallicRoughness",{}).get("metallicRoughnessTexture") for m in glb["materials"])
        asset_cache[name]=(sha,len(images))
    assert asset_cache[name][0]==row["sha256"],f"Source bytes modified or asset alias incorrect: {name}"
assert len(asset_cache)==70
clip_path=godot/manifest["animation_package_path"].removeprefix("res://")
assert hashlib.sha256(clip_path.read_bytes()).hexdigest()==manifest["animation_package_sha256"]
animation=read_glb(clip_path)
assert len(animation["skins"])==1
skin=animation["skins"][0]
assert len(skin["joints"])==66
assert len(animation["animations"])==19
expected={"Idle_5","Idle_8","Idle_10","Left_Slash","Right_Hand_Sword_Slash",
          "Dagger_Stab","spear_stab","Crossbow","hand_crossbow","Archery_Shot",
          "Heavy_Hammer_Swing","Punch_Combo","Punch_Combo_1"}
assert expected.issubset({clip["name"] for clip in animation["animations"]})
allowed=set(skin["joints"])
assert all(channel["target"]["node"] in allowed for clip in animation["animations"]
           for channel in clip["channels"])
for file in ["menu_song.mp3","adventure_song_1.mp3"]:
    stream=godot/"audio"/file
    assert stream.is_file() and stream.stat().st_size>3_000_000
    assert stream.open("rb").read(3)==b"ID3" or stream.open("rb").read(2)==b"\xff\xfb"
print("WEAPON_IMPORT_V217_OK 72 variants, 70 exact-byte original GLBs, 37 categories, "
      "19 original 66-joint animations, all image/material channels, original MP3s")
