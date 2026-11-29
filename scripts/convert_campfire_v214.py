"""Export supplied 29-object animated FBX to Godot glTF, retaining all tracks.
Uses original HD maps without any mesh/skeleton reconstruction. The untouched
original FBX, blend and textures are also kept outside runtime in assets-source.
"""
from pathlib import Path
import bpy,math,os
src=Path(r"G:\ChatGPT Projects\Forests of Hell\ForestsOfHellSource\assets-source\campfire")
dest=Path(r"G:\ChatGPT Projects\Forests of Hell\ForestsOfHellSource\godot\assets\campfire")
dest.mkdir(parents=True,exist_ok=True)
bpy.ops.object.select_all(action="SELECT")
bpy.ops.object.delete(use_global=False)
bpy.ops.import_scene.fbx(filepath=str(src/"FBX/Campfire_anim.fbx"))
objs=list(bpy.context.scene.objects)
mesh_objs=[o for o in objs if o.type=="MESH"]
assert len(mesh_objs)==30
assert not [o for o in objs if o.type=="ARMATURE"],"Unexpected new rig - investigate"
actions=[o for o in objs if o.animation_data and o.animation_data.action]
assert len(actions)==29
hd=src/"Textures/HD"
for f in hd.iterdir():
 if f.is_file():
  target=dest/f.name
  if not target.exists() or target.read_bytes()!=f.read_bytes():target.write_bytes(f.read_bytes())
def image(name):
 im=bpy.data.images.load(str(dest/name),check_existing=True)
 im.pack()
 return im
def mat_pbr():
 mat=bpy.data.materials.new("Original Campfire Base PBR")
 mat.use_nodes=True
 nd=mat.node_tree.nodes
 bsdf=nd.get("Principled BSDF")
 bsdf.inputs["Roughness"].default_value=0.85
 bsdf.inputs["Metallic"].default_value=0.0
 base=nd.new("ShaderNodeTexImage")
 base.image=image("Campfire_MAT_BaseColor_00.jpg")
 mat.node_tree.links.new(base.outputs["Color"],bsdf.inputs["Base Color"])
 norm=nd.new("ShaderNodeTexImage")
 norm.image=image("Campfire_MAT_Normal_JL.jpg")
 norm.image.colorspace_settings.name="Non-Color"
 node=nd.new("ShaderNodeNormalMap")
 mat.node_tree.links.new(norm.outputs["Color"],node.inputs["Color"])
 mat.node_tree.links.new(node.outputs["Normal"],bsdf.inputs["Normal"])
 # glTF packs metallic+roughness on export. Original separate HD maps remain
 # byte-identical in project and will be used in Godot material override.
 return mat
def mat_fire():
 mat=bpy.data.materials.new("Original Fire Card Alpha Emission")
 mat.use_nodes=True
 mat.surface_render_method='BLENDED'
 mat.use_nodes=True
 mat.use_backface_culling=False
 bsdf=mat.node_tree.nodes.get("Principled BSDF")
 tex=mat.node_tree.nodes.new("ShaderNodeTexImage")
 tex.image=image("Campfire_fire_MAT_BaseColor_Alpha.png")
 mat.node_tree.links.new(tex.outputs["Color"],bsdf.inputs["Base Color"])
 mat.node_tree.links.new(tex.outputs["Alpha"],bsdf.inputs["Alpha"])
 mat.node_tree.links.new(tex.outputs["Color"],bsdf.inputs["Emission Color"])
 bsdf.inputs["Emission Strength"].default_value=1.7
 bsdf.inputs["Roughness"].default_value=1
 return mat
firewood=mat_pbr();fire=mat_fire()
for ob in mesh_objs:
 mat=firewood if ob.name=="Campfire" else fire
 ob.data.materials.clear()
 ob.data.materials.append(mat)
 # Keep the full 2..121 FBX transform animation unmodified.
 if ob.animation_data and ob.animation_data.action:
  act=ob.animation_data.action
  ob.animation_data.action=None
  track=ob.animation_data.nla_tracks.new()
  track.name="CampfireLoop"
  strip=track.strips.new("CampfireLoop",2,act)
  strip.repeat=1.0
  strip.blend_type='REPLACE'
  strip.extrapolation='HOLD_FORWARD'
scene=bpy.context.scene
scene.frame_start=2
scene.frame_end=121
scene.render.fps=30
bpy.ops.object.select_all(action="DESELECT")
for ob in mesh_objs:ob.select_set(True)
bpy.context.view_layer.objects.active=mesh_objs[0]
filepath=str(dest/"campfire_animated.glb")
bpy.ops.export_scene.gltf(filepath=filepath,export_format="GLB",use_selection=True,
 export_animations=True,export_animation_mode="NLA_TRACKS",
 export_frame_range=True,export_force_sampling=True,
 export_yup=True,export_skins=True)
print("CAMPFIRE_EXPORTED",filepath,"bytes",Path(filepath).stat().st_size,
"mesh_nodes",len(mesh_objs),"animated_meshes",len(actions),"no_new_rig",True)
