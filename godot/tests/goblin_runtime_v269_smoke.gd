extends SceneTree
## Full production-import path: real 28-bone source models and original PBR
## textured Goblin heads. Separate GLTFDocument test covers unimported sources.
const AP=preload("res://character_appearance.gd")
var errors:PackedStringArray=[]

func check(ok:bool,message:String)->void:
	if not ok:errors.append(message)

func _initialize()->void:call_deferred("_run")
func _run()->void:
	for gender in ["Female","Male"]:
		var base_path:String="res://assets/%s_topology_quad.glb" % gender.to_lower()
		var loaded:=load(base_path) as PackedScene
		check(loaded!=null,"Missing original mobile body: "+base_path)
		if loaded==null:continue
		var character:=loaded.instantiate() as Node3D
		root.add_child(character)
		var rig:=AP._skeleton(character)
		check(rig!=null and rig.get_bone_count()==28,gender+" original skeleton or complete map changed")
		var names:PackedStringArray=[]
		if rig!=null:
			for n in rig.get_bone_count():names.append(rig.get_bone_name(n))
		var data:Dictionary={"gender":gender,"race":"Goblin","subrace":"","head_family":"Goblin",
			"head":0,"ears":0,"hair":0,"beard":0,"fur_enabled":false,"skin_pattern":0,
			"skin_slot":0,"skin_color":Color("#8FA34B")}
		AP.apply(character,data)
		var body:=AP._body_mesh(character)
		var attach:=character.find_child("ModularAppearance",true,false) as BoneAttachment3D
		var head:=attach.get_node_or_null("Head") as Node3D if attach!=null else null
		check(body!=null and head!=null,gender+" original body/head attachment failed")
		if body==null or head==null:
			character.queue_free()
			await process_frame
			continue
		var expected_path:String="res://assets/appearance/heads/textured/%s_goblin.glb" % gender.to_lower()
		check(str(head.get_meta("appearance_asset_path",""))==expected_path,gender+" used wrong original head")
		var body_source:=body.mesh.surface_get_material(0) as BaseMaterial3D
		var body_mat:=body.get_surface_override_material(0) as BaseMaterial3D
		var heads:Array[MeshInstance3D]=[]
		AP._collect_ear_meshes(head,heads)
		check(not heads.is_empty(),gender+" missing original goblin head mesh")
		if body_mat==null or body_source==null or heads.is_empty():
			character.queue_free()
			await process_frame
			continue
		var head_mesh:MeshInstance3D=heads[0]
		var head_source:=head_mesh.mesh.surface_get_material(0) as BaseMaterial3D
		var head_mat:=head_mesh.get_surface_override_material(0) as BaseMaterial3D
		check(head_mat!=null and head_source!=null,gender+" missing original head material")
		if head_mat==null or head_source==null:
			character.queue_free()
			await process_frame
			continue
		check(body_mat.albedo_color==Color.WHITE and head_mat.albedo_color==Color.WHITE,
			gender+" original clothing/face is double-tinted")
		check(body_mat.albedo_texture==body_source.albedo_texture and head_mat.albedo_texture==head_source.albedo_texture,
			gender+" source full-resolution albedo was replaced")
		check(body_mat.metallic_texture==body_source.metallic_texture and head_mat.metallic_texture==head_source.metallic_texture,
			gender+" supplied PBR metallic material modified")
		var body_pass:=body_mat.next_pass as ShaderMaterial
		var head_pass:=head_mat.next_pass as ShaderMaterial
		check(body_pass!=null and head_pass!=null,gender+" missing shared skin tint passes")
		if body_pass!=null and head_pass!=null:
			check(body_pass.get_shader_parameter("recolor_skin")==true,gender+" body tint inactive")
			check(head_pass.get_shader_parameter("recolor_skin")==true,gender+" head tint inactive")
			check(head_pass.get_shader_parameter("olive_head")==true,gender+" wrong Goblin facial palette mask")
			for selected in [Color("#8FA34B"),Color("#A89F48"),Color("#445421"),Color("#3366CC")]:
				data["skin_color"]=selected
				AP.update_skin_color(character,data)
				check((body_pass.get_shader_parameter("skin_tint") as Color).is_equal_approx(selected),gender+" body color not updating")
				check((head_pass.get_shader_parameter("skin_tint") as Color).is_equal_approx(selected),gender+" head color not updating")
				check(body_mat.next_pass==body_pass and head_mat.next_pass==head_pass,
					gender+" recolor created duplicate passes")
		if rig!=null:
			for n in rig.get_bone_count():
				check(rig.get_bone_name(n)==names[n],gender+" original bone map renamed")
		character.queue_free()
		await process_frame
	for e in errors:printerr("GOBLIN_RUNTIME_V269_FAILED ",e)
	print("GOBLIN_RUNTIME_V269_OK errors=",errors.size())
	quit(0 if errors.is_empty() else 1)
