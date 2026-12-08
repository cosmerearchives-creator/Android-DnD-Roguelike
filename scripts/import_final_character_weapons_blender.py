import bpy, os, zipfile, json, hashlib, shutil, sys
from pathlib import Path
from mathutils import Vector
ROOT=Path(r"G:\ChatGPT Projects\Forests of Hell\ForestsOfHellSource")
SRC=ROOT/"assets-source"/"final_character_weapons_2026_12_07"
DEST=ROOT/"godot"/"assets"/"final_character_weapons"
DEST.mkdir(exist_ok=True,parents=True)
ITEMS=[
 ("Paladin Greatsword.zip","voidreaver_greatsword"),
 ("Rogue Bow.zip","azuremoon_bow"),
 ("Cleric Mace.zip","sunforged_scepter"),
 ("Cleric Shield.zip","sunforged_aegis"),
 ("Hand Canon Female Sea Elf.zip","azure_starforged_cannon"),
]
report=[]
for archive,basename in ITEMS:
    archive_path=SRC/archive
    target=DEST/basename
    target.mkdir(exist_ok=True)
    with zipfile.ZipFile(archive_path) as z:
        for entry in z.infolist():
            if entry.is_dir():continue
            output=target/Path(entry.filename).name
            if not output.exists():output.write_bytes(z.read(entry))
    fbx=next(target.glob("*.fbx"))
    pngs=list(target.glob("*.png"))
    bpy.ops.object.select_all(action='SELECT')
    bpy.ops.object.delete(use_global=False)
    bpy.ops.import_scene.fbx(filepath=str(fbx),use_anim=True)
    meshes=[ob for ob in bpy.context.scene.objects if ob.type=='MESH']
    arms=[ob for ob in bpy.context.scene.objects if ob.type=='ARMATURE']
    assert meshes,archive+" has no mesh"
    def pick(suffix):
        if suffix=="color":return next((x for x in pngs if x.name.endswith("_texture.png")),None)
        return next((x for x in pngs if x.name.endswith("_"+suffix+".png")),None)
    found={k:pick(k) for k in ["color","normal","metallic","roughness"]}
    if any(v is None for v in found.values()):raise RuntimeError("Missing maps: "+archive)
    img={k:bpy.data.images.load(str(p),check_existing=True) for k,p in found.items()}
    img["color"].colorspace_settings.name='sRGB'
    for k in ("normal","metallic","roughness"):img[k].colorspace_settings.name="Non-Color"
    mat=bpy.data.materials.new(basename+"_source_pbr")
    mat.use_nodes=True
    nodes=mat.node_tree.nodes
    bsdf=nodes.get("Principled BSDF")
    links=mat.node_tree.links
    for k in ["color","normal","metallic","roughness"]:
        n=nodes.new("ShaderNodeTexImage");n.image=img[k];n.label=k
        if k=="color":links.new(n.outputs["Color"],bsdf.inputs["Base Color"])
        elif k=="metallic":links.new(n.outputs["Color"],bsdf.inputs["Metallic"])
        elif k=="roughness":links.new(n.outputs["Color"],bsdf.inputs["Roughness"])
        else:
            normal=nodes.new("ShaderNodeNormalMap")
            links.new(n.outputs["Color"],normal.inputs["Color"])
            links.new(normal.outputs["Normal"],bsdf.inputs["Normal"])
    for mesh in meshes:
        mesh.data.materials.clear()
        mesh.data.materials.append(mat)
    out=DEST/(basename+".glb")
    bpy.ops.export_scene.gltf(filepath=str(out),export_format="GLB",export_image_format="AUTO",export_materials="EXPORT",export_animations=True,export_apply=False,export_yup=True)
    data=out.read_bytes()
    row={"archive":archive,"model":basename,"glb":out.name,"sha256":hashlib.sha256(data).hexdigest(),"bytes":len(data),"mesh_count":len(meshes),"armatures":len(arms),"materials":list(mat.name for mat in bpy.data.materials),"maps":{k:{"filename":v.name,"sha256":hashlib.sha256(v.read_bytes()).hexdigest()} for k,v in found.items()}}
    report.append(row)
    print("IMPORT_OK",basename,"meshes",len(meshes),"armatures",len(arms),"bytes",len(data),flush=True)
(DEST/"import_report.json").write_text(json.dumps(report,indent=2))
print("IMPORT_COMPLETE",len(report),flush=True)
