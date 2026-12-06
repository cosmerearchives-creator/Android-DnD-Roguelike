extends SceneTree
const DIAG=preload("res://world_diagnostic_mode.gd")
const TRACE=preload("res://world_startup_diagnostics.gd")
func _initialize() -> void:call_deferred("_run")
func _run() -> void:
	var previous:=DIAG.current()
	var cfg:=ConfigFile.new()
	var had_previous:=cfg.load(DIAG.STORAGE)==OK
	for mode in DIAG.OPTIONS:
		assert(DIAG.set_mode(mode))
		assert(DIAG.current()==mode)
		var scene=(load("res://world.tscn") as PackedScene).instantiate()
		root.add_child(scene)
		assert(scene.diagnostic_mode==mode)
		var frame:=0
		while scene.is_processing() and frame<700:
			await process_frame
			frame+=1
		assert(not scene.is_processing())
		assert(scene.scenery_finished)
		assert(scene.ground_cover_layer==null)
		assert(scene.terrain_layer!=null)
		assert(scene.terrain_layer.terrain_counts.size()==6)
		if DIAG.skip_enemies(mode):
			assert(scene.enemies.player==null)
		else:
			assert(scene.enemies.player==scene.player)
		if DIAG.skip_scenery(mode):
			assert(scene.mobile_scenery.size()==0)
		else:
			assert(scene.scenery_jobs.size()==420)
			assert(scene.mobile_scenery.size()>0 and scene.mobile_scenery.size()<420)
			assert(scene.chunk_nodes.size()<=9)
		print("WORLD_DIAGNOSTIC_V239_MODE_OK ",mode," resident=",scene.mobile_scenery.size()," planned=",scene.scenery_jobs.size()," cover=",0)
		scene.queue_free()
		await process_frame
	assert(DIAG.set_mode(DIAG.NORMAL))
	var menu:Control=(load("res://front_menu.tscn") as PackedScene).instantiate()
	root.add_child(menu)
	await process_frame
	menu.settings()
	(menu.content.get_node("Menu_Dev_Menu") as Button).pressed.emit()
	(menu.content.get_node("Menu_World_Diagnostics") as Button).pressed.emit()
	await process_frame
	var picker:=menu.find_child("WorldDiagnosticMode",true,false) as OptionButton
	assert(picker!=null and picker.item_count==DIAG.OPTIONS.size())
	picker.select(1)
	picker.item_selected.emit(1)
	assert(DIAG.current()==DIAG.NO_ENEMIES)
	picker.select(0)
	picker.item_selected.emit(0)
	assert(DIAG.current()==DIAG.NORMAL)
	menu.queue_free()
	await process_frame
	TRACE.session_start()
	TRACE.begin_world()
	TRACE.record_runtime(3,2,7,14,40,DIAG.NORMAL)
	TRACE.note_event("enemy instantiation begin: Hostile Adventurer")
	var summary:=TRACE.summary()
	assert(summary.contains("Last runtime sample: 3s"))
	assert(summary.contains("enemies 2 (+7 pending)"))
	assert(summary.contains("Last engine event: enemy instantiation begin"))
	TRACE.mark_clean_return()
	if had_previous:DIAG.set_mode(previous)
	else:DirAccess.remove_absolute(ProjectSettings.globalize_path(DIAG.STORAGE))
	print("WORLD_DIAGNOSTIC_V239_OK all modes and telemetry")
	quit(0)
