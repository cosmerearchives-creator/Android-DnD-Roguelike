extends SceneTree
const A=preload("res://character_appearance.gd")
func _initialize()->void:call_deferred("_run")
func _run()->void:
	var normal:Texture2D=load(A.FUR_NORMAL_MAP)
	assert(normal!=null and normal.get_width()==2048 and normal.get_height()==2048)
	var model:Node3D=(load("res://assets/female_no_race_base.glb") as PackedScene).instantiate()
	root.add_child(model)
	var opts:Dictionary=A.settings()
	# Fur is race-driven: select a valid fur-bearing race before applying.
	opts["race"]="Bugbear"
	opts["subrace"]=""
	opts["head_family"]="Orc"
	opts["skin_pattern"]=0
	opts["hair"]=0
	opts["beard"]=0
	opts["ears"]=0
	opts["fur_enabled"]=true
	opts["fur_depth"]=0.65
	A.apply(model,opts)
	var mesh:MeshInstance3D=model.find_child("output_unwrapped",true,false) as MeshInstance3D
	assert(mesh!=null)
	var original:BaseMaterial3D=mesh.mesh.surface_get_material(0)
	var runtime:BaseMaterial3D=mesh.get_surface_override_material(0)
	assert(original!=null and runtime!=null)
	assert(runtime.albedo_texture==original.albedo_texture)
	assert(runtime.normal_texture==original.normal_texture)
	var over:ShaderMaterial=runtime.next_pass as ShaderMaterial
	assert(over!=null)
	assert((over.get_shader_parameter("fur_normal_texture") as Texture2D).get_width()==2048)
	assert(is_equal_approx(float(over.get_shader_parameter("fur_depth")),0.65))
	opts["fur_depth"]=1.2
	A.update_fur(model,opts)
	assert(is_equal_approx(float(over.get_shader_parameter("fur_depth")),1.2))
	opts["fur_enabled"]=false
	A.update_fur(model,opts)
	assert(runtime.next_pass==null)
	var scene:Control=(load("res://creator_workshop.tscn") as PackedScene).instantiate()
	root.add_child(scene)
	await process_frame
	scene._show_category("Skin Tone")
	assert(scene.controls.get_node_or_null("SkinFurDepthSlider")!=null)
	print("FUR_NORMAL_V219_OK 2048x2048 source map, existing original PBR intact, adjustable depth and creator UI")
	scene.queue_free()
	model.queue_free()
	quit(0)
