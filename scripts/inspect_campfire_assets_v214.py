import bpy,os,sys
from pathlib import Path
import zipfile,json
src=Path(r"G:\ChatGPT Projects\Forests of Hell\Campfire Files")
out=Path(r"G:\ChatGPT Projects\Forests of Hell\ForestsOfHellSource\assets-source\campfire")
out.mkdir(parents=True,exist_ok=True)
for zipname in ["FBX.zip","Textures.zip","Blender.zip"]:
 with zipfile.ZipFile(src/zipname) as z:z.extractall(out)
for name in ["Campfire.fbx","Campfire_anim.fbx"]:
 bpy.ops.object.select_all(action="SELECT")
 bpy.ops.object.delete(use_global=False)
 for action in list(bpy.data.actions):bpy.data.actions.remove(action)
 bpy.ops.import_scene.fbx(filepath=str(out/"FBX"/name))
 print("CAMPFIRE_INPUT",name,"objects",len(bpy.context.scene.objects),"actions",len(bpy.data.actions))
 for ob in bpy.context.scene.objects:
  if ob.type=="ARMATURE":
   print("CAMPFIRE_RIG",ob.name,"BONES",[(x.name,x.parent.name if x.parent else None) for x in ob.data.bones])
  if ob.type=="MESH":
   print("CAMPFIRE_MESH",ob.name,"verts",len(ob.data.vertices),"faces",len(ob.data.polygons),
    "materials",[(m.name if m else None) for m in ob.data.materials],
    "size",[round(v,3) for v in ob.dimensions])
  if ob.animation_data:
   print("CAMPFIRE_ANIM_DATA",ob.name,"action",str(ob.animation_data.action),"nla",[(t.name,[(st.name,st.frame_start,st.frame_end) for st in t.strips]) for t in ob.animation_data.nla_tracks])
 for ac in bpy.data.actions:
  print("CAMPFIRE_ACTION",ac.name,"range",list(ac.frame_range),"slots",len(ac.slots),
  "fcurves",len(ac.fcurves) if hasattr(ac,'fcurves') else "?")
 print("CAMPFIRE_SCENE_RANGE",bpy.context.scene.frame_start,bpy.context.scene.frame_end)
