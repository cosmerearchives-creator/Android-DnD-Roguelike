extends SceneTree
const UI=preload("res://minimal_inventory_screen.tscn")
func _initialize()->void:
	call_deferred("_run")
func fail(message:String)->void:
	printerr("INVENTORY_FREE_CAMERA_FAIL "+message)
	quit(1)
func _run()->void:
	root.size=Vector2i(1600,900)
	var screen:Control=UI.instantiate()
	screen.testing_branch_room=true
	root.add_child(screen)
	for i in 6:await process_frame
	if screen.preview_camera==null or screen.left_view==null:
		fail("No inventory preview camera")
		return
	var camera:Camera3D=screen.preview_camera
	var base_position:Vector3=camera.position
	var model:Node3D=screen.preview_body.get_child(0) if screen.preview_body.get_child_count()>0 else null
	var original_model_rotation:float=model.rotation.y if model!=null else 0.0
	var wheel:=InputEventMouseButton.new()
	wheel.button_index=MOUSE_BUTTON_WHEEL_UP
	wheel.pressed=true
	screen._camera_input(wheel)
	if screen.preview_zoom>=2.28 or camera.size>=2.28:
		fail("Wheel up failed to zoom")
		return
	for i in 120:screen._camera_input(wheel)
	if screen.preview_zoom<0.45 or screen.preview_zoom>0.451:
		fail("Near zoom clamp not respected")
		return
	wheel.button_index=MOUSE_BUTTON_WHEEL_DOWN
	for i in 140:screen._camera_input(wheel)
	if screen.preview_zoom>5.5 or screen.preview_zoom<5.49:
		fail("Far zoom clamp not respected")
		return
	screen.preview_yaw=0.55
	screen.preview_pitch=0.45
	screen._update_preview_camera()
	if camera.position.distance_to(base_position)<0.1:
		fail("Orbit did not move camera")
		return
	if model!=null and not is_equal_approx(original_model_rotation,model.rotation.y):
		fail("Orbit rotated character model rather than camera")
		return
	screen.preview_focus+=Vector3(0.4,0.5,0.0)
	screen._update_preview_camera()
	if camera.position.distance_to(base_position)<0.3:
		fail("Camera pan failed")
		return
	wheel.button_index=MOUSE_BUTTON_MIDDLE
	screen._camera_input(wheel)
	if screen.preview_focus.distance_to(Vector3(0,1.02,0))>0.001 or absf(screen.preview_zoom-2.28)>0.001 or absf(screen.preview_yaw)>0.001 or absf(screen.preview_pitch)>0.001:
		fail("Camera reset did not restore default")
		return
	if camera.position.distance_to(base_position)>0.001:
		fail("Camera position did not return after reset")
		return
	if screen.slot_cells.size()!=12 or screen.item_grid.get_child_count()!=50:
		fail("Inventory controls were disrupted by camera")
		return
	print("INVENTORY_FREE_CAMERA_OK zoom_orbit_pan_reset 12slots 50cells")
	quit(0)
