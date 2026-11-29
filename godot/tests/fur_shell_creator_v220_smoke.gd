extends SceneTree
func _initialize()->void:call_deferred("_run")
func _run()->void:
	var scene:=load("res://creator_workshop.tscn") as PackedScene
	assert(scene!=null)
	var ui:=scene.instantiate()
	root.add_child(ui)
	await process_frame
	ui._show_category("Skin Tone")
	for key in ["FurUnderLength","FurUnderDensity","FurGuardLength","FurGuardDensity"]:
		var slider:=ui.controls.get_node_or_null("Skin"+key+"Slider") as HSlider
		assert(slider!=null,"Missing shell fur slider: "+key)
		assert(slider.max_value>slider.min_value)
		if key=="FurUnderLength":assert(is_equal_approx(slider.max_value,0.015))
	assert(ui.controls.custom_minimum_size.y>=1600)
	assert(ui.controls.get_node_or_null("SkinFurColorPicker")!=null)
	assert(ui.controls.get_node_or_null("SkinFurDepthSlider")!=null)
	print("SHELL_FUR_CREATOR_V220_OK undercoat and guard length/density sliders with original fur tint/normal controls")
	ui.queue_free()
	quit(0)
