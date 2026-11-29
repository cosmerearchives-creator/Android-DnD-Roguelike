extends SceneTree
const AP=preload("res://character_appearance.gd")
func _initialize() -> void:call_deferred("_run")
func _run() -> void:
	root.size=Vector2i(1673,940)
	var saved:Dictionary=AP.settings()
	var ui=(load("res://creator_workshop.tscn") as PackedScene).instantiate()
	root.add_child(ui)
	await process_frame
	await process_frame
	for node in ui._ui_root.get_children():
		if node is Button and node.position.y==841.0:
			printerr("OBSOLETE_BOTTOM_CAMERA_BUTTON ",node.name)
			quit(1)
			return
	var angle:float=ui.model.rotation.y
	ui._rotate(0.3)
	assert(is_equal_approx(ui.model.rotation.y,angle+0.3))
	var zoom:float=ui.camera.size
	ui._handle_preview(InputEventMouseButton.new())
	ui._zoom(0.8)
	assert(ui.camera.size<zoom)
	var height:float=ui.camera.position.y
	var target:float=ui._preview_camera_target_height
	ui._adjust_camera_height(35.0)
	assert(ui.camera.position.y>height)
	assert(ui._preview_camera_target_height>target)
	assert(ui.camera.position.y<=2.8)
	ui._adjust_camera_height(-999.0)
	assert(is_equal_approx(ui.camera.position.y,0.35))
	var before:Vector3=ui.camera.position
	ui._handle_preview(InputEventScreenDrag.new())
	assert(ui.camera.position==before)
	ui._show_category("Ears")
	for axis in range(3):
		var label:=ui.controls.get_node_or_null("EarRotation%d" % axis) as Label
		assert(label!=null)
		assert(label.position.y+label.size.y<=ui.controls.custom_minimum_size.y)
	var sl:=ui.controls.get_node_or_null("EarSliderear_spacing") as HSlider
	assert(sl!=null and sl.position.y+sl.size.y<=ui.controls.custom_minimum_size.y)
	AP.select_ears(ui.appearance,2)
	ui.appearance["ear_offset"]=Vector3.ZERO
	ui.appearance["ear_rotation"]=Vector3.ZERO
	ui._update_appearance()
	var mount:=ui.model.find_child("ModularAppearance",true,false) as BoneAttachment3D
	assert(mount!=null)
	var ears:=mount.get_node("Ears") as Node3D
	var before_position:Vector3=ears.position
	ui._nudge_attachment("ear",1,0.01)
	assert(ears.position.y>before_position.y+0.009)
	assert(absf((AP.settings()["ear_offset"] as Vector3).y-0.01)<0.001)
	ui._reset_attachment("ear")
	assert(ui.appearance["ear_offset"]==Vector3.ZERO)
	assert(ears.position.distance_to(before_position)<0.0001)
	(ui.controls.get_node("EarRotationSlider1") as HSlider).value=5.0
	assert(absf((ears.get_node("Left") as Node3D).rotation_degrees.y-5.0)<0.001)
	assert(absf((ears.get_node("Right") as Node3D).rotation_degrees.y+5.0)<0.001)
	assert((AP.settings()["ear_rotation"] as Vector3).y==5.0)
	ui._reset_ear_rotation()
	assert(ui.appearance["ear_rotation"]==Vector3.ZERO)
	assert((ears.get_node("Left") as Node3D).rotation_degrees==Vector3.ZERO)
	assert((AP.settings()["ear_rotation"] as Vector3)==Vector3.ZERO)
	AP.save(saved)
	print("CREATOR_CAMERA_CONTROLS_SMOKE_OK no bottom buttons, right-drag height logic, left rotation/zoom, ear XYZ/rotation buttons and bounds")
	quit(0)
