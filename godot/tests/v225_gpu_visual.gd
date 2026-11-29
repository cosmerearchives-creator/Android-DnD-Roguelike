extends SceneTree
const APPEARANCE=preload("res://character_appearance.gd")
const SHARED=preload("res://humanoid_shared_animations.gd")
const OUT="G:/ChatGPT Projects/Forests of Hell/Workflow Pipeline QA/"
func _initialize()->void:call_deferred("_run")
func _capture(label:String,viewport:Viewport)->void:
	for i in range(15):await process_frame
	assert(viewport.get_texture().get_image().save_png(OUT+label+".png")==OK)
	print("V225_GPU_CAPTURE ",label)
func _run()->void:
	root.size=Vector2i(1600,900)
	var room=(load("res://equipment_fitting_room.tscn") as PackedScene).instantiate()
	root.add_child(room)
	await process_frame
	room._toggle_grip_points()
	room.camera.size=1.65
	room.camera.position=Vector3(0.15,1.15,3.4)
	room.camera.look_at(Vector3(0.15,1.15,0))
	await _capture("v225_female_grip_canvas",root)
	room.body_picker.select(1)
	room._change_body_preview(1)
	if not room.grip_canvas_mode:room._toggle_grip_points()
	await _capture("v225_male_grip_canvas",root)
	room.queue_free()
	for i in range(10):await process_frame
	var container=SubViewport.new()
	container.name="MalePatternPreview"
	container.size=Vector2i(1600,900)
	container.own_world_3d=true
	container.render_target_update_mode=SubViewport.UPDATE_ALWAYS
	root.add_child(container)
	var model=(load("res://assets/male_no_race_base.glb") as PackedScene).instantiate() as Node3D
	container.add_child(model)
	var settings=APPEARANCE.settings()
	APPEARANCE.switch_gender(settings,"Male")
	settings["ears"]=1
	settings["skin_pattern"]=1
	settings["skin_pattern_color"]=Color("#35221b")
	settings["skin_pattern_scale"]=2.0
	settings["skin_pattern_coverage"]=0.66
	settings["fur_enabled"]=false
	APPEARANCE.apply(model,settings)
	var ambient=WorldEnvironment.new()
	ambient.environment=Environment.new()
	ambient.environment.background_mode=Environment.BG_COLOR
	ambient.environment.background_color=Color("#262d31")
	ambient.environment.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	ambient.environment.ambient_light_color=Color.WHITE
	ambient.environment.ambient_light_energy=1.0
	container.add_child(ambient)
	var light=DirectionalLight3D.new()
	light.rotation_degrees=Vector3(-35,-25,0)
	light.light_energy=1.35
	container.add_child(light)
	var camera=Camera3D.new()
	camera.projection=Camera3D.PROJECTION_ORTHOGONAL
	camera.size=2.4
	camera.position=Vector3(0,1.2,4)
	container.add_child(camera)
	camera.look_at(Vector3(0,1.0,0))
	camera.current=true
	await _capture("v225_male_pattern_ears",container)
	settings["fur_enabled"]=true
	settings["fur_under_density"]=0.6
	settings["fur_guard_density"]=0.45
	APPEARANCE.update_fur(model,settings)
	await _capture("v225_male_fur_pattern_ears",container)
	print("V225_REAL_GPU_VISUAL_OK")
	quit(0)
