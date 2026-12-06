extends SceneTree
const PHONE=preload("res://phone_quality.gd")
const MENU_PATH="res://front_menu.tscn"
const WORLD_PATH="res://world.tscn"

func _initialize()->void:
	call_deferred("_run")

func _fail(message:String)->void:
	printerr("PHONE_QUALITY_V238_FAILED "+message)
	quit(1)

func _run()->void:
	if not PHONE.is_phone():
		_fail("Must run simulated Android mode")
		return
	var original:ConfigFile=ConfigFile.new()
	var had_original:=original.load(PHONE.STORAGE)==OK
	var previous:=PHONE.current()
	for name in PHONE.NAMES:
		if not PHONE.save(name) or PHONE.current()!=name:
			_fail("Preset not saved: "+name)
			return
		var values:Dictionary=PHONE.values()
		if float(values.render_scale)<=0.0 or float(values.render_scale)>1.0:
			_fail("Bad 3D scale")
			return
		if float(values.ground_cover_density)<=0.0 or float(values.ground_cover_density)>1.0:
			_fail("Bad cover density")
			return
		if int(values.target_fps) not in [30,60]:
			_fail("Invalid mobile frame cap")
			return
	if PHONE.values(PHONE.PERFORMANCE).scenery_m>=PHONE.values(PHONE.BALANCED).scenery_m or PHONE.values(PHONE.BALANCED).scenery_m>=PHONE.values(PHONE.QUALITY).scenery_m:
		_fail("Scenery distances are not ordered")
		return
	if not PHONE.save(PHONE.PERFORMANCE):
		_fail("Performance mode could not be stored")
		return
	var menu=(load(MENU_PATH) as PackedScene).instantiate()
	root.add_child(menu)
	await process_frame
	menu.settings()
	(menu.content.get_node("Menu_Performance") as Button).pressed.emit()
	await process_frame
	var control:=menu.find_child("PhoneQualityPreset",true,false) as OptionButton
	if control==null or control.item_count!=5 or control.selected!=2:
		_fail("Settings selector missing or incorrect")
		return
	control.select(3)
	control.item_selected.emit(3)
	if PHONE.current()!=PHONE.BALANCED:
		_fail("Settings menu did not persist changed quality")
		return
	control.select(2)
	control.item_selected.emit(2)
	if PHONE.current()!=PHONE.PERFORMANCE:
		_fail("Settings menu could not restore Performance quality")
		return
	menu.queue_free()
	await process_frame
	# The world must obey the saved mode without affecting gameplay state.
	var world=(load(WORLD_PATH) as PackedScene).instantiate()
	root.add_child(world)
	if not is_equal_approx(world.mobile_scenery_limit_m,19.0) or world.ground_cover_layer!=null:
		_fail("World ignored Performance preset")
		return
	if world.camera.far!=30.0:
		_fail("Phone camera far plane wrong")
		return
	if not is_equal_approx(world.get_viewport().scaling_3d_scale,0.70):
		_fail("3D render scaling did not activate")
		return
	if world.enemies.mobile_visual_range!=16.0 or world.enemies.mobile_corpse_limit!=3:
		_fail("Enemy quality settings ignored")
		return
	print("PHONE_QUALITY_V238_OK chosen=",PHONE.current()," scene_m=",world.mobile_scenery_limit_m," generic_ground_types=",world.terrain_layer.terrain_counts.size())
	world.queue_free()
	await process_frame
	if had_original: PHONE.save(previous)
	else:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(PHONE.STORAGE))
	quit(0)
