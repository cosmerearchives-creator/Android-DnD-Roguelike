extends SceneTree
const AP=preload("res://character_appearance.gd")
func _initialize() -> void:call_deferred("_run")
func _run() -> void:
	root.size=Vector2i(1673,940)
	var prior:Dictionary=AP.settings()
	var ui=(load("res://creator_workshop.tscn") as PackedScene).instantiate()
	root.add_child(ui)
	for i in range(4):await process_frame
	AP.select_ears(ui.appearance,2)
	ui.appearance["ear_rotation"]=Vector3.ZERO
	ui.appearance["ear_offset"]=Vector3.ZERO
	ui._update_appearance()
	ui._show_category("Ears")
	for i in range(4):await process_frame
	await RenderingServer.frame_post_draw
	var folder="G:/ChatGPT Projects/Forests of Hell/Creator Review/"
	var result:=root.get_texture().get_image().save_png(folder+"ears_v212_rotation_controls.png")
	print("EAR_ROTATION_SCREENSHOT ",result)
	ui._rotate(PI/2)
	ui._adjust_camera_height(55)
	ui._nudge_ear_rotation(1,30.0)
	for i in range(4):await process_frame
	await RenderingServer.frame_post_draw
	result=root.get_texture().get_image().save_png(folder+"ears_v212_side_camera.png")
	print("EAR_SIDE_CAMERA_SCREENSHOT ",result)
	AP.save(prior)
	quit(0)
