"""Render model-accurate selection thumbnails from supplied GLB meshes.
Never touch or re-export the original rig, source geometry, animation or textures.
"""
import bpy,math
from mathutils import Vector
from pathlib import Path
root=Path(r"G:\ChatGPT Projects\Forests of Hell\ForestsOfHellSource\godot")
out=root/"creator_ui/model_thumbnails"
out.mkdir(parents=True,exist_ok=True)
assets=[("hair_wavy","hair_wavy.glb"),("hair_short","hair_short.glb"),("hair_braid","hair_braid.glb"),("beard_full","beard_full.glb")]
for name,file in assets:
 bpy.ops.object.select_all(action="SELECT");bpy.ops.object.delete(use_global=False)
 bpy.ops.import_scene.gltf(filepath=str(root/"assets/appearance"/file))
 objs=[o for o in bpy.context.scene.objects if o.type=="MESH" and len(o.data.vertices)>15]
 assert objs,(name, "No valid mesh")
 points=[o.matrix_world @ Vector(corner) for o in objs for corner in o.bound_box]
 lo=Vector([min(v[i] for v in points) for i in range(3)])
 hi=Vector([max(v[i] for v in points) for i in range(3)])
 center=(lo+hi)*0.5
 span=hi-lo
 # Import orientation is unchanged; 3/4 view reveals silhouette.
 eye=center+Vector((1.35,0.55,2.2))*max(span.length,1.0)
 bpy.ops.object.camera_add(location=eye)
 cam=bpy.context.object
 cam.rotation_euler=(center-eye).to_track_quat('-Z','Y').to_euler()
 cam.data.type="ORTHO";cam.data.ortho_scale=max(span.x,span.y,span.z)*1.55
 bpy.context.scene.camera=cam
 bpy.ops.object.light_add(type="AREA",location=center+Vector((3,-1,2))*max(span.length,1.0))
 bpy.context.object.data.energy=850
 bpy.context.object.data.size=5
 bpy.context.scene.render.engine="BLENDER_EEVEE"
 bpy.context.scene.render.resolution_x=256
 bpy.context.scene.render.resolution_y=256
 bpy.context.scene.render.resolution_percentage=100
 bpy.context.scene.render.image_settings.file_format="PNG"
 bpy.context.scene.render.image_settings.color_mode="RGBA"
 bpy.context.scene.render.film_transparent=True
 bpy.context.scene.render.filepath=str(out/(name+".png"))
 bpy.ops.render.render(write_still=True)
 print("PREVIEW_3D_RENDER",name,"mesh_count",len(objs),"bounds",list(span),"file",bpy.context.scene.render.filepath)
