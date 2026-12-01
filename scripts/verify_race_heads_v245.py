"""CI integrity gate for the 12 head families and mesh-free death animation."""
from pathlib import Path
import json
import struct

ROOT=Path(__file__).resolve().parents[1]
HEADS=ROOT/"godot/assets/appearance/heads/races"
DEATH=ROOT/"godot/assets/animations/death_falling_down_source.glb"
FAMILIES=("dwarf","elf","feline","firbolg","gith","gnome",
          "goblin","human","lupine","orc","sea_elf","ursine")

def parse(path):
    blob=path.read_bytes()
    assert blob[:4]==b"glTF",f"{path}: not GLB"
    assert struct.unpack_from("<I",blob,4)[0]==2
    assert struct.unpack_from("<I",blob,8)[0]==len(blob)
    size,kind=struct.unpack_from("<II",blob,12)
    assert kind==0x4E4F534A
    return json.loads(blob[20:20+size])

assert HEADS.is_dir()
expected={f"{gender}_{family}.glb"
          for family in FAMILIES for gender in ("male","female")}
expected.remove("female_goblin.glb")  # Preserve existing integrated GLB.
actual={f.name for f in HEADS.glob("*.glb")}
assert actual==expected,(sorted(expected-actual),sorted(actual-expected))
assert (ROOT/"godot/assets/appearance/heads/female_goblin_head_only.glb").is_file()
total_faces=0
for name in sorted(actual):
    path=HEADS/name
    raw=parse(path)
    assert not raw.get("skins") and not raw.get("animations"),name
    faces=0
    for mesh in raw.get("meshes",[]):
        for primitive in mesh.get("primitives",[]):
            assert primitive.get("mode",4)==4
            idx=primitive.get("indices")
            assert idx is not None
            count=raw["accessors"][idx]["count"]
            assert count%3==0
            faces+=count//3
    assert 2500<=faces<=3500,(name,faces)
    assert path.stat().st_size<250_000,(name,path.stat().st_size)
    total_faces+=faces

data=parse(DEATH)
assert DEATH.stat().st_size<1_000_000
assert len(data["meshes"])==1
assert len(data["skins"])==1 and len(data["skins"][0]["joints"])==66
assert len(data["animations"])==1 and data["animations"][0]["name"]=="falling_down"
assert len(data["animations"][0]["channels"])==192
assert not data.get("images") and not data.get("textures") and not data.get("materials")
assert data["accessors"][0]["count"]==3  # Tiny invisible marker, not body mesh.
assert len(data["buffers"])==1
print(f"RACE_HEAD_ASSET_V245_OK {len(actual)} new GLBs+existing female Goblin, {total_faces} imported triangles; death skeleton 66/192 channels without model/texture")
