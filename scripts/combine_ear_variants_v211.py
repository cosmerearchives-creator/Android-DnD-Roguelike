"""Combine six textured ear pairs into one scene with two shared PBR materials.
All original 2048x2048 JPEG/PNG image payloads survive bitwise; no mesh
remodeling, skinning, compression, downsampling or skeleton generation.
"""
from pathlib import Path
import bpy
root=Path(r"G:\ChatGPT Projects\Forests of Hell\ForestsOfHellSource")
assets=root/"godot/assets/appearance/ears"
styles=[
("aquatic","set_a"),("bovine","set_a"),("human","set_a"),
("standard_point","set_b"),("elven","set_b"),("goblinoid","set_b")
]
bpy.ops.object.select_all(action="SELECT")
bpy.ops.object.delete(use_global=False)
templates={}
for stem,group in styles:
 for side in ("left","right"):
  filename=assets/("ears_"+stem+"_"+side+".glb")
  assert filename.is_file(),filename
  before={o.as_pointer() for o in bpy.context.scene.objects}
  bpy.ops.import_scene.gltf(filepath=str(filename))
  imported=[o for o in bpy.context.scene.objects if o.as_pointer() not in before and o.type=="MESH"]
  assert len(imported)==1,(stem,side,len(imported))
  ob=imported[0]
  ob.name="Ears_"+stem.title().replace("_","")+"_"+side.title()
  ob.data.name=ob.name+"_Geometry"
  if group not in templates:
   assert len(ob.data.materials)==1 and ob.data.materials[0]
   templates[group]=ob.data.materials[0]
  else:
   ob.data.materials[0]=templates[group]
  assert len(ob.data.polygons)>500
  print("COLLECTION_COMPONENT",ob.name,len(ob.data.vertices),len(ob.data.polygons))
bpy.ops.object.select_all(action="DESELECT")
objects=[o for o in bpy.context.scene.objects if o.type=="MESH"]
for ob in objects:ob.select_set(True)
assert len(objects)==12
target=assets/"ear_collection.glb"
bpy.ops.export_scene.gltf(
 filepath=str(target),export_format="GLB",use_selection=True,
 export_apply=False,export_yup=True)
print("EAR_COLLECTION",target,target.stat().st_size,"objects",len(objects),"shared_materials",len(templates))
