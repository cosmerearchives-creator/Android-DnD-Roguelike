extends SceneTree
# Phone combat controls: Tactical Strike lets you look around without moving,
# and the action icon above the health bar switches actions in two taps.
func _initialize()->void:call_deferred("_run")
func _fail(reason:String)->void:
	printerr("MOBILE_QUICK_ACTIONS_FAIL "+reason)
	paused=false
	quit(1)
func _touch(overlay:Control,at:Vector2,down:bool)->void:
	var event:=InputEventScreenTouch.new()
	event.index=0
	event.position=at
	event.pressed=down
	overlay._gui_input(event)
func _run()->void:
	root.size=Vector2i(1536,708)
	if change_scene_to_file("res://world_hub.tscn")!=OK:
		_fail("hub failed to open");return
	for i in 30:await process_frame
	var world:Node3D=current_scene
	if world==null or world.pc_mode:
		_fail("phone hub setup failed");return
	paused=false
	for first in [true,false]:
		world.first_person=first
		world.player_camera.update_camera()
		world.hud_action("Tactical Strike")
		var overlay:Control=world.targeting_overlay
		if not is_instance_valid(overlay) or not paused:
			_fail("Tactical Strike did not open");return
		var stood:Vector3=world.player.global_position
		var facing:Vector3=-world.camera.global_transform.basis.z
		_touch(overlay,Vector2(700,350),true)
		var drag:=InputEventScreenDrag.new()
		drag.index=0
		drag.position=Vector2(900,350)
		drag.relative=Vector2(200,0)
		overlay._gui_input(drag)
		_touch(overlay,Vector2(900,350),false)
		var turned:Vector3=-world.camera.global_transform.basis.z
		if facing.angle_to(turned)<0.2:
			_fail("drag did not turn the view, first_person=%s" % first);return
		if world.player.global_position.distance_to(stood)>0.001:
			_fail("looking around moved the character");return
		overlay._cancel()
		if paused or (-world.camera.global_transform.basis.z).angle_to(turned)>0.05:
			_fail("view snapped back after leaving Tactical Strike");return
	# The action icon opens the picker; one tap switches and resumes play.
	var switched:Array[String]=[]
	for turn in 2:
		world.hud_action("Active Attack")
		for i in 3:await process_frame
		var picker:Control=world.player_controls.quick_picker
		if not is_instance_valid(picker) or not paused:
			_fail("action icon did not open the picker");return
		var other:String=""
		for id in picker.tiles:
			if id!=world.active_combat_action and not switched.has(id):other=id;break
		if other=="":
			_fail("nothing else to switch to");return
		picker.tiles[other].pressed.emit()
		for i in 3:await process_frame
		if paused or is_instance_valid(world.player_controls.quick_picker) or world.active_combat_action!=other:
			_fail("tap did not switch to "+other);return
		if not world.hud.is_processing_input():
			_fail("HUD controls stayed disabled");return
		switched.append(other)
	world.hud_action("Active Attack")
	for i in 3:await process_frame
	var close:=world.player_controls.quick_picker.find_child("CloseQuickActions",true,false) as Button
	close.pressed.emit()
	for i in 3:await process_frame
	if paused or world.active_combat_action!=switched[-1]:
		_fail("closing the picker changed something");return
	# Acid Splash on the attack button casts at once, with no pop-up menu.
	if world.enemies==null or world.enemies.mobs.is_empty():
		_fail("no training dummy to cast at");return
	var dummy:CharacterBody3D=world.enemies.mobs[0].body
	world.player.global_position=dummy.global_position+Vector3(0,0,3)
	for i in 4:await physics_frame
	world.locked_target=dummy
	world._select_combat_action("Acid Splash")
	var before:float=float(world.player_actions.get("action",0.0))
	world.hud_action("Attack")
	for i in 3:await process_frame
	if world._abilities_popup.visible:
		_fail("Acid Splash still opens a menu");return
	if float(world.player_actions.get("action",0.0))<=before:
		_fail("Acid Splash did not cast: "+str(world._cast_blocker("Acid Splash")));return
	print("MOBILE_QUICK_ACTIONS_OK switched=",switched," acid_splash=cast")
	quit(0)
