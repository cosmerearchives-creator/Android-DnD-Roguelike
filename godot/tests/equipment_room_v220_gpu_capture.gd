extends SceneTree
func _initialize()->void:call_deferred("_run")
func _run()->void:
	root.size=Vector2i(1600,900)
	var scene:=load("res://equipment_fitting_room.tscn") as PackedScene
	assert(scene!=null)
	var ui:=scene.instantiate()
	root.add_child(ui)
	await process_frame
	assert(ui.weapon_keys.has("dagger"))
	ui._weapon_changed(ui.weapon_keys.find("dagger"))
	ui._hand_changed(0)
	for i in 24:await process_frame
	var img:=root.get_texture().get_image()
	var path:="G:/ChatGPT Projects/Forests of Hell/Creator Review/equipment_fitting_room_v220.png"
	assert(img!=null and img.get_width()>500 and img.save_png(path)==OK)
	print("FITTING_ROOM_GPU_V220_OK",path)
	ui.queue_free()
	quit(0)
