"""Audit full-res ear PBR preservation, mesh faces, and no unprovided rigs."""
from pathlib import Path
import io, hashlib, json, struct
from PIL import Image

repo=Path(r"G:\ChatGPT Projects\Forests of Hell\ForestsOfHellSource")
source=repo/"assets-source/ears"
collection=repo/"godot/assets/appearance/ears/ear_collection.glb"

def data(path):
    b=path.read_bytes()
    assert b[:4]==b"glTF"
    d=None
    binary=None
    off=12
    while off<len(b):
        size,kind=struct.unpack_from("<II",b,off)
        buf=b[off+8:off+8+size]
        if kind==0x4E4F534A:d=json.loads(buf)
        elif kind==0x004E4942:binary=buf
        off+=size+8
    assert d is not None and binary is not None
    return d,binary

def embedded_images(path):
    d,b=data(path)
    ret={}
    for im in d.get("images",[]):
        view=d["bufferViews"][im["bufferView"]]
        payload=b[view.get("byteOffset",0):view.get("byteOffset",0)+view["byteLength"]]
        dims=Image.open(io.BytesIO(payload)).size
        ret[hashlib.sha256(payload).hexdigest()]={"size":len(payload),"mime":im.get("mimeType"),"dims":dims}
    return ret

def triangle_count(d):
    n=0
    for mesh in d.get("meshes",[]):
        for prim in mesh.get("primitives",[]):
            ix=d["accessors"][prim["indices"]]
            assert ix["count"]%3==0
            n+=ix["count"]//3
    return n

src_files=sorted(source.glob("*.glb"))
assert len(src_files)==2,src_files
original_pbr={}
original_faces=0
for f in src_files:
    d,_=data(f)
    original_faces+=triangle_count(d)
    images=embedded_images(f)
    assert len(images)==3 and all(v["dims"]==(2048,2048) for v in images.values())
    original_pbr.update(images)
print("SOURCE_GLBS",[(p.name,p.stat().st_size) for p in src_files])
d,_=data(collection)
actual_images=embedded_images(collection)
assert len(actual_images)==6
assert actual_images==original_pbr,(actual_images,original_pbr)
assert len(d.get("meshes",[]))==12,len(d.get("meshes",[]))
assert len(d.get("materials",[]))==2
assert len(d.get("nodes",[]))==12
assert not d.get("skins") and not d.get("animations")
nodes=[n.get("name","") for n in d["nodes"]]
for style in ["Human","StandardPoint","Elven","Goblinoid","Aquatic","Bovine"]:
    for side in ["Left","Right"]:
        assert "Ears_"+style+"_"+side in nodes,(style,side,nodes)
assert triangle_count(d)==original_faces==20358,(triangle_count(d),original_faces)
assert collection.stat().st_size<20_000_000
print("EAR_COLLECTION_INTEGRITY_OK",
      "triangles",original_faces,"unique_PBR_images",len(actual_images),
      "maps_byte_identical",True,"textures_2048x2048",True,
      "skinned",False,"bytes",collection.stat().st_size)
