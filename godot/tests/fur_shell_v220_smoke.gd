extends SceneTree
const AP=preload("res://character_appearance.gd")
const SHELL=preload("res://fur_shell_renderer.gd")
func _initialize()->void:call_deferred("_run")
func _run()->void:
	var scene:=load("res://assets/female_no_race_base.glb") as PackedScene
	assert(scene!=null)
	var actor:=scene.instantiate() as Node3D
	root.add_child(actor)
	var skeleton:=AP._skeleton(actor)
	assert(skeleton!=null and skeleton.get_bone_count()==66)
	var data:=AP.settings()
	# Verify the original non-racial body shells, regardless of a saved race
	# whose master sheet can force fur disabled.
	data["race"]=""
	data["subrace"]=""
	data["head_family"]=""
	data["hair"]=0
	data["beard"]=0
	data["ears"]=0
	data["fur_enabled"]=true
	data["fur_under_length"]=0.023
	data["fur_guard_length"]=0.055
	data["fur_under_density"]=0.85
	data["fur_guard_density"]=0.62
	AP.apply(actor,data)
	var mesh:=actor.find_child("output_unwrapped",true,false) as MeshInstance3D
	assert(mesh!=null)
	var root_layers:=mesh.get_node_or_null(SHELL.ROOT_NAME)
	assert(root_layers!=null, "Source body shell root missing")
	assert(root_layers.get_child_count()==SHELL.MAX_UNDER+SHELL.MAX_GUARD)
	# Extreme old saved values must be hard-clamped to the new compact
	# maximum, with dense outer shell speck fading in the shader.
	data["fur_under_length"]=0.09
	data["fur_under_density"]=1.0
	AP.update_fur(actor,data)
	var under:=root_layers.get_node("Undercoat_04") as MeshInstance3D
	assert(under!=null)
	var mat:=under.material_override as ShaderMaterial
	assert(is_equal_approx(float(mat.get_shader_parameter("fur_length")),0.015))
	assert(is_equal_approx(float(mat.get_shader_parameter("shell_tip_fade")),1.0))
	assert(is_equal_approx(float(mat.get_shader_parameter("shell_compaction")),1.0))

	for child in root_layers.get_children():
		var layer:=child as MeshInstance3D
		assert(layer!=null and layer.mesh==mesh.mesh)
		assert(layer.material_override is ShaderMaterial)
		assert(layer.get_node_or_null(layer.skeleton)==skeleton, "Shell must share original 66-bone Skeleton3D")
		assert(layer.skin==mesh.skin, "All original source skin binds must be retained")
	var src:BaseMaterial3D=mesh.mesh.surface_get_material(0)
	var runtime:BaseMaterial3D=mesh.get_surface_override_material(0)
	assert(src!=null and runtime!=null)
	assert(src.albedo_texture==runtime.albedo_texture and src.normal_texture==runtime.normal_texture)
	var texture:Texture2D=load(SHELL.UNDERCOAT)
	assert(texture!=null and texture.get_size()==Vector2(1254,1254))
	AP.update_fur(actor,data)
	assert(root_layers.get_child_count()==8,"Repeated fur refresh must not multiply shells")
	data["fur_enabled"]=false
	AP.update_fur(actor,data)
	assert(mesh.get_node_or_null(SHELL.ROOT_NAME)==null)
	print("FUR_SHELL_V220_OK original 66-bone rig, 8 skinned shells, 2 untouched masks, disable/refresh/PBR")
	actor.queue_free()
	quit(0)
