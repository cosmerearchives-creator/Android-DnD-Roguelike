extends SceneTree

func _initialize()->void:
	call_deferred("_check")

func _check()->void:
	var creator:Control=(load("res://creator_workshop.tscn") as PackedScene).instantiate()
	root.add_child(creator)
	await process_frame
	var failures:=PackedStringArray()
	if creator.platform_bounds.size.y<=0.0:failures.append("platform geometry missing")
	var top:float=(creator.platform.transform*creator.platform_bounds).end.y
	if absf(top)>0.001:failures.append("platform does not meet standing plane")
	if creator.ruler.size.y<=24.0:failures.append("ruler has no display area")
	creator._apply_race_choice("Goblin","")
	creator._zoom(0.65)
	if creator._preview_auto_frame:failures.append("manual zoom did not disengage auto-frame")
	var before:float=creator.camera.size
	creator._apply_race_choice("Goliath","")
	if not creator._preview_auto_frame or creator.camera.size<=before:
		failures.append("larger race did not restore full-body framing")
	creator._select_page("Appearance")
	var slider:=creator.find_child("PSDHeightSlider",true,false) as HSlider
	var increase:=creator.find_child("PSDHeightSliderIncrease",true,false) as Button
	var decrease:=creator.find_child("PSDHeightSliderDecrease",true,false) as Button
	if slider==null or increase==null or decrease==null:
		failures.append("height slider end controls missing")
	else:
		slider.value=(slider.min_value+slider.max_value)*0.5
		var initial:=slider.value
		increase.pressed.emit()
		if not is_equal_approx(slider.value,initial+slider.step):failures.append("increase did not use one step")
		decrease.pressed.emit()
		if not is_equal_approx(slider.value,initial):failures.append("decrease did not use one step")
	for failure in failures:printerr("CREATOR_PLATFORM_V259_FAILED ",failure)
	if failures.is_empty():print("CREATOR_PLATFORM_V259_OK")
	quit(0 if failures.is_empty() else 1)
