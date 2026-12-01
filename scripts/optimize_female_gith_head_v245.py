"""Derive a lightweight Female Gith runtime GLB, preserving the 29MB user source.
Blender decimates only the untextured static head geometry, not a bone map
(no skeleton exists in the source). Preserve its orientation and bounding box.
"""
import bpy
from pathlib import Path
source=Path(r"G:\ChatGPT Projects\Forests of Hell\Body Parts\HEads\Female Gith Head.glb")
destination=Path(r"G:\ChatGPT Projects\Forests of Hell\ForestsOfHellSource\godot\assets\appearance\heads\races\female_gith.glb")
assert source.is_file()
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath=str(source))
meshes=[o for o in bpy.context.scene.objects if o.type=="MESH"]
assert len(meshes)==1,("Expected one unskinned source mesh, got",len(meshes))
obj=meshes[0]
assert len(obj.data.vertices)>200000
assert not obj.parent or obj.parent.type!="ARMATURE"
before_faces=len(obj.data.polygons)
before_scale=tuple(obj.dimensions)
for o in bpy.context.selected_objects:o.select_set(False)
obj.select_set(True)
bpy.context.view_layer.objects.active=obj
mod=obj.modifiers.new("FoH_Runtime_3k_Triangles","DECIMATE")
mod.ratio=min(1.0,3000.0/before_faces)
bpy.ops.object.modifier_apply(modifier=mod.name)
after_faces=len(obj.data.polygons)
after_scale=tuple(obj.dimensions)
assert 2500<=after_faces<=3500,(before_faces,after_faces)
assert all(abs(before_scale[i]-after_scale[i])<0.02 for i in range(3)),(before_scale,after_scale)
bpy.ops.export_scene.gltf(filepath=str(destination),export_format="GLB",use_selection=True)
assert destination.is_file()
print("GITH_FEMALE_OPTIMIZED_OK before_faces=",before_faces,"after_faces=",after_faces,"source_bytes=",source.stat().st_size,"runtime_bytes=",destination.stat().st_size,"dimensions=",after_scale)
