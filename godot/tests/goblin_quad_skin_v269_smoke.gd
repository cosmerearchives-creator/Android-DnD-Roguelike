extends SceneTree
## Verify the exact supplied 28-bone mobile body and textured Goblin GLB
## without generating/replacing any skeleton or baking new textures.
const AP=preload("res://character_appearance.gd")
func _initialize()->void:call_deferred("_run")

func _read_glb(path:String)->Node3D:
	var gltf:=GLTFDocument.new()
	var state:=GLTFState.new()
	var err:Error=gltf.append_from_file(ProjectSettings.globalize_path(path),state)
	assert(err==OK,"Invalid supplied GLB "+path+" code "+str(err))
	var result:=gltf.generate_scene(state)
	assert(result!=null,"No scene imported for "+path)
	return result

func _run()->void:
	var body_root:Node3D=_read_glb("res://assets/female_topology_quad.glb")
	root.add_child(body_root)
	var rig:Skeleton3D=AP._skeleton(body_root)
	assert(rig!=null and rig.get_bone_count()==28,"The original 28-bone mobile skeleton must remain intact")
	var mesh:=body_root.find_child("Mesh0",true,false) as MeshInstance3D
	assert(mesh!=null and mesh.mesh!=null)
	var src:=mesh.mesh.surface_get_material(0) as BaseMaterial3D
	assert(src!=null and src.albedo_texture!=null)
	var body_original:Texture2D=src.albedo_texture
	AP._tint_hair_meshes(mesh,Color.WHITE)
	var data:Dictionary={"skin_color":Color("#8FA34B"),"skin_pattern":0,"fur_enabled":false}
	AP._pattern_on_mesh(mesh,data,false,AP.QUAD_FEMALE_SKIN_REFERENCE,false,true)
	var override:=mesh.get_surface_override_material(0) as BaseMaterial3D
	assert(override!=null and override.albedo_color==Color.WHITE and override.albedo_texture==body_original)
	var body_pass:=override.next_pass as ShaderMaterial
	assert(body_pass!=null and (body_pass.get_shader_parameter("skin_tint") as Color)==data["skin_color"])
	assert((body_pass.get_shader_parameter("skin_reference") as Color)==AP.QUAD_FEMALE_SKIN_REFERENCE)
	var goblin_root:Node3D=_read_glb("res://assets/appearance/heads/textured/female_goblin.glb")
	root.add_child(goblin_root)
	var all_meshes:Array[MeshInstance3D]=[]
	AP._collect_ear_meshes(goblin_root,all_meshes)
	assert(not all_meshes.is_empty(),"Supplied textured female Goblin head mesh missing")
	var verified:int=0
	for head_mesh in all_meshes:
		if head_mesh.mesh==null:continue
		for i in range(head_mesh.mesh.get_surface_count()):
			var hsrc:=head_mesh.mesh.surface_get_material(i) as BaseMaterial3D
			if hsrc==null or hsrc.albedo_texture==null:continue
			AP._tint_hair_meshes(head_mesh,Color.WHITE)
			AP._pattern_on_mesh(head_mesh,data,false,AP.QUAD_GOBLIN_SKIN_REFERENCE,true,true)
			var hmat:=head_mesh.get_surface_override_material(i) as BaseMaterial3D
			var overlay:=hmat.next_pass as ShaderMaterial
			assert(hmat.albedo_texture==hsrc.albedo_texture and hmat.albedo_color==Color.WHITE)
			assert(overlay!=null and (overlay.get_shader_parameter("skin_tint") as Color)==data["skin_color"])
			assert(overlay.get_shader_parameter("olive_head") == true)
			assert(overlay.get_shader_parameter("skin_reference")==AP.QUAD_GOBLIN_SKIN_REFERENCE)
			verified+=1
	assert(verified>0,"No original textured Goblin surfaces found")
	var bone_names:PackedStringArray=[]
	for bone in range(rig.get_bone_count()):bone_names.append(rig.get_bone_name(bone))
	data["skin_color"]=Color("#445421")
	AP._pattern_on_mesh(mesh,data,false,AP.QUAD_FEMALE_SKIN_REFERENCE,false,true)
	for head_mesh in all_meshes:AP._pattern_on_mesh(head_mesh,data,false,AP.QUAD_GOBLIN_SKIN_REFERENCE,true,true)
	assert((body_pass.get_shader_parameter("skin_tint") as Color)==data["skin_color"])
	for bone in range(rig.get_bone_count()):assert(rig.get_bone_name(bone)==bone_names[bone])
	goblin_root.queue_free()
	body_root.queue_free()
	await process_frame
	print("GOBLIN_QUAD_SKIN_V269_OK: supplied 28-bone body + original textured head, original PBR, shared picked color")
	quit(0)
