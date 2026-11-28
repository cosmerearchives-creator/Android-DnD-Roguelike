"""Partition the user's textured GLB into three complete mesh pairs via Z source layout.
Preserves face UVs/normals/material textures and all source vertex positions except
removing the artificial reference-sheet Z offset per pair. No skeletons.
"""
import bpy,bmesh,os,json
ROOT=r"G:\ChatGPT Projects\Forests of Hell\ForestsOfHellSource\assets-source\ears"
OUT=r"G:\ChatGPT Projects\Forests of Hell\ForestsOfHellSource\godot\assets\appearance\ears"
os.makedirs(OUT,exist_ok=True)
SOURCES=[
("Aquatic - Bovine - Human Textured.glb",["Aquatic","Bovine","Human"]),
("Standard Point - Elven - Goblinoid Textured.glb",["Standard Point","Elven","Goblinoid"])]
manifest={}
for source,names in SOURCES:
 bpy.ops.object.select_all(action='SELECT');bpy.ops.object.delete(use_global=False)
 bpy.ops.import_scene.gltf(filepath=os.path.join(ROOT,source))
 ob=next(o for o in bpy.context.scene.objects if o.type=="MESH" and len(o.data.vertices)>1000)
 mesh=ob.data
 # Fixed bands use the identical -0.5..0.5 spatial source layout; each pair
 # occupies an independent Z band separated by ~0.02m.
 boundaries=(-0.135,0.145) if source.startswith("Aquatic") else (-0.19,0.19)
 face_bands=[0,0,0]; ambiguous=[]
 for poly in mesh.polygons:
  z=sum(mesh.vertices[i].co.z for i in poly.vertices)/len(poly.vertices)
  band=0 if z<boundaries[0] else 2 if z>boundaries[1] else 1
  face_bands[band]+=1
  for boundary in boundaries:
   if min(mesh.vertices[i].co.z for i in poly.vertices)<boundary<max(mesh.vertices[i].co.z for i in poly.vertices):
    ambiguous.append(poly.index)
 print("BAND_FACES",source,face_bands,"boundary_straddlers",len(ambiguous))
 if ambiguous:raise RuntimeError("Source faces cross bands; don't discard any user geometry: "+str(ambiguous[:12]))
 assert min(face_bands)>500
 original_faces=len(mesh.polygons)
 assert sum(face_bands)==original_faces
 for band,name in enumerate(names):
  part=mesh.copy();obj=bpy.data.objects.new(name,part);bpy.context.collection.objects.link(obj)
  bm=bmesh.new();bm.from_mesh(part);bm.faces.ensure_lookup_table()
  doomed=[]
  for face in bm.faces:
   z=sum(v.co.z for v in face.verts)/len(face.verts)
   actual=0 if z<boundaries[0] else 2 if z>boundaries[1] else 1
   if actual!=band:doomed.append(face)
  bmesh.ops.delete(bm,geom=doomed,context="FACES")
  bmesh.ops.delete(bm,geom=[v for v in bm.verts if not v.link_faces],context="VERTS")
  bm.to_mesh(part);bm.free();part.update()
  assert len(part.polygons)==face_bands[band]
  bounds=[(min(v.co[j] for v in part.vertices),max(v.co[j] for v in part.vertices)) for j in range(3)]
  assert bounds[0][0]<0<bounds[0][1]
  layout_z=(bounds[2][0]+bounds[2][1])/2
  for v in part.vertices:v.co.z-=layout_z
  base=name.lower().replace(" ","_")
  output=os.path.join(OUT,"ears_"+base+".glb")
  bpy.ops.object.select_all(action='DESELECT');obj.select_set(True);bpy.context.view_layer.objects.active=obj
  bpy.ops.export_scene.gltf(filepath=output,export_format="GLB",use_selection=True,export_apply=False,export_yup=True)
  for side in ("left","right"):
   smesh=part.copy()
   sobj=bpy.data.objects.new(name+"_"+side,smesh);bpy.context.collection.objects.link(sobj)
   sb=bmesh.new();sb.from_mesh(smesh)
   kill=[]
   for face in sb.faces:
    x=sum(v.co.x for v in face.verts)/len(face.verts)
    if (side=="left" and x>0) or (side=="right" and x<0):kill.append(face)
    if min(v.co.x for v in face.verts)<0<max(v.co.x for v in face.verts):raise RuntimeError("Ear face intersects separation midline")
   bmesh.ops.delete(sb,geom=kill,context="FACES")
   bmesh.ops.delete(sb,geom=[v for v in sb.verts if not v.link_faces],context="VERTS")
   sb.to_mesh(smesh);sb.free();smesh.update()
   assert len(smesh.polygons)>500,(name,side)
   path=os.path.join(OUT,"ears_"+base+"_"+side+".glb")
   bpy.ops.object.select_all(action='DESELECT');sobj.select_set(True);bpy.context.view_layer.objects.active=sobj
   bpy.ops.export_scene.gltf(filepath=path,export_format="GLB",use_selection=True,export_apply=False,export_yup=True)
   manifest.setdefault(base,{})[side+"_faces"]=len(smesh.polygons)
   bpy.data.objects.remove(sobj,do_unlink=True)
  assert manifest[base]["left_faces"]+manifest[base]["right_faces"]==len(part.polygons)

  manifest[base].update({"source":source,"file":os.path.basename(output),"faces":len(part.polygons),"vertices":len(part.vertices),"original_layout_z":layout_z,"bounds":[list(v) for v in bounds]})
  print("TEXTURED_EAR_PAIR",name,"faces",len(part.polygons),"vertices",len(part.vertices),"output",output)
  bpy.data.objects.remove(obj,do_unlink=True)
with open(os.path.join(OUT,"source_manifest.json"),"w") as f:json.dump(manifest,f,indent=2)
