extends Node3D
## User reference pause-menu interaction integration check.
func _ready()->void:
	process_mode=Node.PROCESS_MODE_ALWAYS
	call_deferred("_run")

func _fail(message:String)->void:
	printerr("PC_PAUSE_REFERENCE_FAIL "+message)
	get_tree().paused=false
	get_tree().quit(1)

func _run()->void:
	var world:Node3D=get_node("World")
	for i in 130:
		if world._gameplay_started_once and world.pc_mode:break
		await get_tree().process_frame
	if not world.pc_mode or not world._gameplay_started_once:
		_fail("World did not enter PC mode");return
	var menu:Control=world._pc_pause
	if not is_instance_valid(menu):
		_fail("PC pause overlay missing");return
	var canvas:Control=menu.get_node("Reference1600x900")
	for button_name in ["Resume","Speed1","Speed2","Speed3","Settings","ReturnToHub","ReturnToMainMenu"]:
		if canvas.get_node_or_null(button_name)==null:
			_fail("Missing "+button_name);return
	if not canvas.get_node("ReturnToHub").disabled:
		_fail("Unimplemented hub transition must not be interactive");return
	var initial_time:float=world.world_clock.elapsed
	world.hud_action("Menu")
	if not menu.visible or not get_tree().paused or world.mouse_looking:
		_fail("Escape/Menu did not pause and release mouse");return
	if world.menu_panel.visible:
		_fail("Old debugging menu is visible behind reference");return
	for i in [2,3,1]:
		canvas.get_node("Speed%d"%i).pressed.emit()
		if world.world_clock.speed!=i or menu.current_speed!=i:
			_fail("Game speed %d was not applied through existing clock"%i);return
	canvas.get_node("Settings").pressed.emit()
	if not canvas.get_node("PauseSettings").visible or canvas.get_node("Resume").visible:
		_fail("Settings did not open independently of main pause page");return
	var previous_mute:bool=ForestLoading.is_muted()
	canvas.get_node("PauseSettings/ToggleAudio").pressed.emit()
	if ForestLoading.is_muted()==previous_mute:
		_fail("In-game audio setting did not toggle master mute");return
	canvas.get_node("PauseSettings/ToggleAudio").pressed.emit()
	if ForestLoading.is_muted()!=previous_mute:
		_fail("Master mute could not be restored");return
	canvas.get_node("PauseSettings/BackToPause").pressed.emit()
	if canvas.get_node("PauseSettings").visible:
		_fail("Settings Back did not restore menu");return
	if not get_tree().paused:
		_fail("Settings panel unexpectedly resumed game");return
	# Previously available rest/wait, updater and world controls remain
	# reachable inside Settings rather than disappearing from the PC game.
	canvas.get_node("Settings").pressed.emit()
	canvas.get_node("PauseSettings/AdvancedOptions").pressed.emit()
	if not world.menu_panel.visible or menu.visible or get_tree().paused or world._simulation_active():
		_fail("Existing advanced Rest/Wait controls did not remain accessible and paused");return
	world.hud_action("Menu")
	if not menu.visible or world.menu_panel.visible or not get_tree().paused:
		_fail("Advanced options could not return to the reference pause menu");return
	canvas.get_node("Resume").pressed.emit()
	if menu.visible or get_tree().paused or not world.mouse_looking:
		_fail("Resume did not unpause/restore mouse look");return
	if absf(world.world_clock.elapsed-initial_time)>1.0:
		_fail("Changing speed while paused advanced world clock");return
	world._unhandled_key(_key(KEY_ESCAPE))
	if not menu.visible or not get_tree().paused:
		_fail("Esc did not re-open reference menu");return
	# When the world SceneTree is paused, the always-processing overlay
	# must receive the real key event and release it without a direct call.
	Input.parse_input_event(_key(KEY_ESCAPE))
	await get_tree().process_frame
	if menu.visible or get_tree().paused:
		_fail("Real Esc event did not close the paused overlay");return
	print("PC_PAUSE_REFERENCE_OK buttons speed_1_2_3 pause_resume settings_audio_back hub_disabled actual_esc clock_frozen")
	get_tree().quit(0)

func _key(code:int)->InputEventKey:
	var event:=InputEventKey.new()
	event.keycode=code
	event.pressed=true
	return event
