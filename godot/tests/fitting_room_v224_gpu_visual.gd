extends SceneTree
const OUTPUT="G:/ChatGPT Projects/Forests of Hell/Workflow Pipeline QA/"
func _initialize()->void:call_deferred("_run")
func _run()->void:
	root.size=Vector2i(1600,900)
	var scene:PackedScene=load("res://equipment_fitting_room.tscn")
	assert(scene!=null)
	var ui=scene.instantiate()
	root.add_child(ui)
	await process_frame
	var scroll:ScrollContainer=ui.preset_picker.get_parent().get_parent() as ScrollContainer
	assert(scroll!=null,"Fitting controls must be in a scroll panel")
	var layout:=ui.preset_picker.get_parent() as VBoxContainer
	assert(layout!=null)
	for i in range(20):await process_frame
	var fitting_x:=ui.controls["X"] as HSlider
	var y_position:int=roundi(fitting_x.get_global_rect().position.y)
	scroll.scroll_vertical=maxi(0,y_position-240)
	for i in range(20):await process_frame
	assert(root.get_texture().get_image().save_png(OUTPUT+"v224_large_sliders.png")==OK)
	var preset_y:int=roundi(ui.preset_name.get_global_rect().position.y)
	scroll.scroll_vertical+=maxi(0,preset_y-310)
	for i in range(20):await process_frame
	assert(root.get_texture().get_image().save_png(OUTPUT+"v224_saved_presets.png")==OK)
	print("FITTING_V224_GPU_OK real 1600x900 fitting-room slider and named preset screen captures")
	ui.queue_free()
	quit(0)
