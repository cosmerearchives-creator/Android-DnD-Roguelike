#!/usr/bin/env python3
"""Fail closed if original Aasimar rig/animation data or new art provenance changes."""
from pathlib import Path
import hashlib
import json
import struct

ROOT=Path(__file__).resolve().parents[1]
SOURCE=ROOT/"godot/assets/origin_preview_local/unknown_aasimar_source.glb"
MODEL=ROOT/"godot/assets/origin_preview_local/unknown_aasimar_duskbound.glb"
SWORD=ROOT/"godot/assets/final_character_weapons/duskbound_oathblade.glb"
EXPECTED_SOURCE_SHA="aba199e5f73ad8e025d9651903f3116b426e0f42827fe64efb41ed059175260a"

def read(path):
    raw=path.read_bytes()
    assert raw[:4]==b"glTF"
    length=struct.unpack_from("<I",raw,12)[0]
    doc=json.loads(raw[20:20+length])
    start=28+length
    binary=raw[start:start+struct.unpack_from("<I",raw,20+length)[0]]
    return doc,binary
def accessor_bytes(doc,binary,aid):
    a=doc["accessors"][aid]
    assert "sparse" not in a
    v=doc["bufferViews"][a["bufferView"]]
    stride=v.get("byteStride",0)
    assert stride==0, "Unexpected interleaved original bone/animation accessor"
    components={"SCALAR":1,"VEC2":2,"VEC3":3,"VEC4":4,"MAT4":16}[a["type"]]
    width={5126:4,5125:4,5123:2,5121:1}[a["componentType"]]
    offset=v.get("byteOffset",0)+a.get("byteOffset",0)
    return binary[offset:offset+a["count"]*components*width]

def main():
    assert hashlib.sha256(SOURCE.read_bytes()).hexdigest()==EXPECTED_SOURCE_SHA
    src,srcbin=read(SOURCE)
    dst,dstbin=read(MODEL)
    sword,swordbin=read(SWORD)
    assert dst["nodes"]==src["nodes"], "Original skeleton node transforms or mapping altered"
    assert len(src["skins"])==len(dst["skins"])==1
    assert len(src["skins"][0]["joints"])==len(dst["skins"][0]["joints"])==28
    for a,b in zip(src["skins"],dst["skins"]):
        assert a["joints"]==b["joints"], "Original full bone map changed"
        assert accessor_bytes(src,srcbin,a["inverseBindMatrices"])==accessor_bytes(dst,dstbin,b["inverseBindMatrices"]), "Original inverse bind data changed"
    assert len(src["animations"])==len(dst["animations"])==5
    for a,b in zip(src["animations"],dst["animations"]):
        assert a["name"]==b["name"]
        assert len(a["channels"])==len(b["channels"])==56
        assert a["channels"]==b["channels"], "Original animation target channels were altered"
        assert len(a["samplers"])==len(b["samplers"])
        for x,y in zip(a["samplers"],b["samplers"]):
            assert x.get("interpolation","LINEAR")==y.get("interpolation","LINEAR")
            for attr in ("input","output"):
                assert accessor_bytes(src,srcbin,x[attr])==accessor_bytes(dst,dstbin,y[attr]), "Original animation keyframe bytes changed"
    assert not dst.get("images") and not dst.get("textures"), "Original character texture dependency leaked"
    assert all(mat.get("pbrMetallicRoughness") for mat in dst["materials"])
    triangles=sum(dst["accessors"][p["indices"]]["count"]//3 for p in dst["meshes"][0]["primitives"])
    sword_triangles=sum(sword["accessors"][p["indices"]]["count"]//3 for p in sword["meshes"][0]["primitives"])
    assert 2000<=triangles<=5000 and 200<=sword_triangles<=600
    assert len(sword.get("skins",[]))==0 and len(sword.get("animations",[]))==0
    assert not sword.get("images") and not sword.get("textures")
    for imported in [MODEL,SWORD]:
        assert Path(str(imported)+".import").is_file()
    character_import=Path(str(MODEL)+".import").read_text(encoding="utf-8-sig")
    source_import=Path(str(SOURCE)+".import").read_text(encoding="utf-8-sig")
    assert character_import.split("[params]",1)[-1]==source_import.split("[params]",1)[-1], "Import flags differ from original rig"
    print(f"DUSKBOUND_AASIMAR_PROVENANCE_PASS source_sha={EXPECTED_SOURCE_SHA} bones=28 clips=5 tracks_per_clip=56 imported_flags_match=true original_texture_maps_unchanged=true character_triangles={triangles} sword_triangles={sword_triangles}")
if __name__=="__main__":
    main()
