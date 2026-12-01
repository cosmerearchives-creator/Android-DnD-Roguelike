extends SceneTree
const PHONE = preload("res://phone_quality.gd")
const MENU_PATH = "res://front_menu.tscn"
const WORLD_PATH = "res://world.tscn"

func _initialize() -> void:
	call_deferred("_run")

func _fail(reason:String) -> void:
	printerr("SUPER_PERFORMANCE_V252_FAILED: " + reason)
	quit(1)

func _run() -> void:
	if not PHONE.is_phone():
		_fail("Requires simulated Android mode")
		return
	var old := ConfigFile.new()
	var had_old := old.load(PHONE.STORAGE) == OK
	var original := PHONE.current()
	if not PHONE.save(PHONE.SUPER_PERFORMANCE):
		_fail("Cannot save preset")
		return
	var settings := PHONE.values()
	if PHONE.current() != PHONE.SUPER_PERFORMANCE or settings.render_scale != 0.50 or settings.ground_cover_density != 0.14 or settings.enemy_anim_fps != 12.0:
		_fail("Preset budgets incorrect")
		return
	var menu := (load(MENU_PATH) as PackedScene).instantiate()
	root.add_child(menu)
	await process_frame
	menu.queue_free()
	await process_frame
	var world := (load(WORLD_PATH) as PackedScene).instantiate()
	root.add_child(world)
	await process_frame
	if not is_equal_approx(world.get_viewport().scaling_3d_scale,0.5) or not is_equal_approx(world.ground_cover_layer.runtime_density,0.14):
		_fail("World does not apply rendering and foliage budget")
		return
	if world.enemies.mobile_visual_range != 13.0 or world.enemies.mobile_enemy_anim_fps != 12.0 or world.enemies.mobile_corpse_limit != 2:
		_fail("Enemy visual budget not applied")
		return
	if not is_equal_approx(world.mobile_scenery_limit_m,12.0) or not is_equal_approx(world.camera.far,23.0):
		_fail("Camera/scenery budget not applied")
		return
	if world.enemies.MAX_ENEMIES != 18 or world.enemies.STARTING_POPULATION != 9 or world.scenery_jobs.size() < 100:
		_fail("Original enemy/scenery population missing")
		return
	world.queue_free()
	await process_frame
	if had_old:
		PHONE.save(original)
	else:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(PHONE.STORAGE))
	print("SUPER_PERFORMANCE_V252_OK preserved enemies, scenery and mobile-only budgets")
	quit(0)
