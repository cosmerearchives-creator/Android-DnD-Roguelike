extends SceneTree
## Android simulated: stronger opt-in preset and actual initial spawn completion
## are both covered by the loading overlay without dropping world populations.
const PHONE=preload("res://phone_quality.gd")

func _initialize()->void:
	call_deferred("_run")

func _fail(reason:String)->void:
	printerr("ULTRA_LOADING_V253_FAILED: "+reason)
	quit(1)

func _run()->void:
	if not PHONE.is_phone():
		_fail("Mobile simulation required")
		return
	var cfg:=ConfigFile.new()
	var had_previous:=cfg.load(PHONE.STORAGE)==OK
	var previous:=PHONE.current()
	if not PHONE.save(PHONE.ULTRA_PERFORMANCE):
		_fail("Cannot persist Ultra")
		return
	var ultra:=PHONE.values()
	var super_budget:=PHONE.values(PHONE.SUPER_PERFORMANCE)
	for key in ["render_scale","scenery_m","camera_far","ground_cover_density","enemy_visual_m","enemy_anim_fps"]:
		if absf(float(ultra[key])/float(super_budget[key])-0.85)>0.02:
			_fail("Budget reduction is not approximately 15 percent: "+key)
			return
	var menu:Node=(load("res://front_menu.tscn") as PackedScene).instantiate()
	root.add_child(menu)
	await process_frame
	menu.settings()
	(menu.content.get_node("Menu_Performance") as Button).pressed.emit()
	await process_frame
	var selector:=menu.find_child("PhoneQualityPreset",true,false) as OptionButton
	if not is_instance_valid(selector) or selector.item_count!=5 or selector.selected!=0:
		_fail("Ultra preset not shown as selected")
		return
	menu.queue_free()
	await process_frame
	var loading:Node=root.get_node("/root/ForestLoading")
	loading.begin()
	var world:Node3D=(load("res://world.tscn") as PackedScene).instantiate()
	root.add_child(world)
	if world.scenery_jobs.size()<400 or world.scenery_jobs.size()>420 or world.enemies.MAX_ENEMIES!=18 or world.enemies.STARTING_POPULATION!=9:
		_fail("Original enemy/scenery populations changed")
		return
	if absf(float(world.mobile_scenery_limit_m)-20.0)>0.01 or not is_equal_approx(world.camera.far,28.0) or world.ground_cover_layer!=null:
		_fail("Ultra world rendering budgets ignored")
		return
	var frame:=0
	var saw_enemies_scheduled:=false
	var seen_active_loading:=false
	var saw_render_warmup:=false
	while world.is_processing() and frame<850:
		await process_frame
		frame+=1
		if world._mobile_startup_enemies_scheduled:
			saw_enemies_scheduled=true
			if world.enemies.initial_remaining>0:
				if not loading.visible:
					_fail("Loading screen hidden before enemies finished")
					return
				seen_active_loading=true
			if world.is_processing() and world._mobile_startup_warmup_frames>0:
				if not loading.visible:
					_fail("Overlay hidden during rendering warmup")
					return
				saw_render_warmup=true
	if world.is_processing() or not saw_enemies_scheduled or not seen_active_loading or not saw_render_warmup:
		_fail("Spawn loading gate failed to finish: "+str(frame))
		return
	if world.enemies.initial_remaining!=0 or world.enemies.mobs.size()<5 or loading.visible:
		_fail("World became ready before starting enemies were instantiated")
		return
	if absf(world.get_viewport().scaling_3d_scale-0.425)>0.001 or world.enemies.mobile_enemy_anim_fps!=10.0:
		_fail("Ultra visual scaling or animation budget missing")
		return
	print("ULTRA_LOADING_V253_OK preset=Ultra frames=",frame," enemies=",world.enemies.mobs.size()," scenery=",world.scenery_jobs.size())
	world.queue_free()
	await process_frame
	if had_previous: PHONE.save(previous)
	else: DirAccess.remove_absolute(ProjectSettings.globalize_path(PHONE.STORAGE))
	quit(0)
