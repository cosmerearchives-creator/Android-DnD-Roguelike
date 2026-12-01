"""Retain all Mixamo bone transforms and animation keys, replace attached model with a tiny invisible marker."""
import copy, json, struct
from pathlib import Path

src=Path(r"G:\ChatGPT Projects\Forests of Hell\Body Parts\HEads\death animation.glb")
dst=Path(r"G:\ChatGPT Projects\Forests of Hell\ForestsOfHellSource\godot\assets\animations\death_falling_down_source.glb")
raw=src.read_bytes()
assert raw[:4]==b"glTF", "Source is not a GLB"
json_len,json_type=struct.unpack_from("<II",raw,12)
assert json_type==0x4E4F534A
source=json.loads(raw[20:20+json_len].rstrip(b" \x00").decode("utf-8"))
binary_header=20+json_len
binary_len,binary_type=struct.unpack_from("<II",raw,binary_header)
assert binary_type==0x004E4942
binary=raw[binary_header+8:binary_header+8+binary_len]
assert len(source["skins"])==1 and len(source["meshes"])==1 and len(source["animations"])==1
assert source["animations"][0]["name"]=="falling_down"
assert len(source["skins"][0]["joints"])==66
assert len(source["buffers"])==1
assert all("sparse" not in a for a in source["accessors"])
assert len(source["accessors"])>=7
assert source["skins"][0]["inverseBindMatrices"]==6
old_views=source["bufferViews"]
new=copy.deepcopy(source)
new_views=[]
new_binary=bytearray()
remap={}

def store(payload:bytes, template:dict)->int:
    while len(new_binary)%4:new_binary.append(0)
    offset=len(new_binary)
    new_binary.extend(payload)
    view={k:v for k,v in template.items() if k not in ("byteOffset","byteLength","buffer")}
    view.update({"buffer":0,"byteOffset":offset,"byteLength":len(payload)})
    new_views.append(view)
    return len(new_views)-1

def keep_view(old_index:int)->int:
    if old_index in remap:return remap[old_index]
    view=old_views[old_index]
    start=view.get("byteOffset",0)
    end=start+view["byteLength"]
    assert end<=len(binary)
    remap[old_index]=store(binary[start:end],view)
    return remap[old_index]

for idx in range(6,len(new["accessors"])):
    acc=new["accessors"][idx]
    if "bufferView" in acc:
        acc["bufferView"]=keep_view(acc["bufferView"])
    if "sparse" in acc:raise ValueError(f"Sparse accessor {idx} unexpected")

positions=struct.pack("<9f",-.001,0,0,.001,0,0,0,.001,0)
normals=struct.pack("<9f",*( [0.0,0.0,1.0]*3 ))
uvs=struct.pack("<6f",*( [0.0,0.0]*3 ))
joints=struct.pack("<12H",*( [0,0,0,0]*3 ))
weights=struct.pack("<12f",*( [1.0,0,0,0]*3 ))
indices=struct.pack("<3H",0,1,2)
def accessor(i,payload,component,shape,count,minimum=None,maximum=None):
    view=store(payload,{})
    result={"bufferView":view,"componentType":component,"count":count,"type":shape}
    if minimum is not None:result["min"]=minimum
    if maximum is not None:result["max"]=maximum
    new["accessors"][i]=result
accessor(0,positions,5126,"VEC3",3,[-.001,0,0],[.001,.001,0])
accessor(1,normals,5126,"VEC3",3)
accessor(2,uvs,5126,"VEC2",3)
accessor(3,joints,5123,"VEC4",3)
accessor(4,weights,5126,"VEC4",3)
accessor(5,indices,5123,"SCALAR",3,[0],[2])
new["meshes"]=[{"name":"animation_only_marker","primitives":[{"attributes":{
    "POSITION":0,"NORMAL":1,"TEXCOORD_0":2,"JOINTS_0":3,"WEIGHTS_0":4},
    "indices":5,"mode":4}]}]
for node in new["nodes"]:
    if "mesh" in node:
        node["mesh"]=0
        node["skin"]=0
for key in ("materials","textures","images","samplers","extensionsUsed","extensionsRequired"):
    new.pop(key,None)
new["bufferViews"]=new_views
while len(new_binary)%4:new_binary.append(0)
new["buffers"]=[{"byteLength":len(new_binary)}]
j=json.dumps(new,separators=(",",":"),ensure_ascii=False).encode("utf-8")
while len(j)%4:j+=b" "
full=struct.pack("<4sII",b"glTF",2,12+8+len(j)+8+len(new_binary))
full+=struct.pack("<II",len(j),0x4E4F534A)+j
full+=struct.pack("<II",len(new_binary),0x004E4942)+new_binary
dst.write_bytes(full)
print("Death animation-only source",src.stat().st_size,"->",dst.stat().st_size,
      "bones",len(new["skins"][0]["joints"]),"channels",len(new["animations"][0]["channels"]),
      "original mesh removed; animation and bone data byte-preserved")
