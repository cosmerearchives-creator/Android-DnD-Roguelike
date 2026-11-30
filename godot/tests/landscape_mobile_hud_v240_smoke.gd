extends SceneTree
const HUD=preload("res://hud.gd")
const PLATFORM=preload("res://platform_layout.gd")
var events:Array[String]=[]
var last_move:=Vector2.ZERO
func _initialize()->void:call_deferred("_run")
func fail(why:String)->void:
	printerr("LANDSCAPE_HUD_V240_FAILED: "+why)
	quit(1)
func touch(id:int,point:Vector2,pressed:bool)->InputEventScreenTouch:
	var e:=InputEventScreenTouch.new()
	e.index=id
	e.position=point
	e.pressed=pressed
	return e
func _run()->void:
	assert(int(ProjectSettings.get_setting("display/window/handheld/orientation"))==DisplayServer.SCREEN_LANDSCAPE,"Phone must request standard landscape")
	assert(FileAccess.get_file_as_string("res://export_presets.cfg").contains("screen/orientation=0"),"Android export must use standard landscape")
	if PLATFORM.is_pc():
		fail("Simulated phone HUD detected as PC")
		return
	for screen in [Vector2i(1280,720),Vector2i(1600,900),Vector2i(1920,864)]:
		root.size=screen
		var hud:=HUD.new()
		root.add_child(hud)
		hud.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		await process_frame
		hud.queue_redraw()
		await process_frame
		if hud.size.x<=hud.size.y:
			fail("Landscape geometry unavailable")
			return
		var joy:=hud.joystick_center()
		var radius:=hud.joystick_radius()
		if joy.x-radius<0 or joy.y+radius>hud.size.y:
			fail("Joystick is not at bottom-left")
			return
		var buttons:Dictionary=hud.buttons
		for key in ["Jump","Crouch","Attack","Attack Mode"]:
			var rect:Rect2=buttons[key]
			if rect.position.x<hud.size.x*0.59 or rect.end.x>hud.size.x or rect.end.y>hud.size.y:
				fail("Combat button not in bottom-right: "+key)
				return
		for key in ["Inventory","Pause"]:
			var rect:Rect2=buttons[key]
			if rect.position.x<=joy.x+radius or rect.end.x>=buttons["Jump"].position.x:
				fail("Utility button not between left stick and combat: "+key)
				return
			if rect.end.y>hud.size.y:
				fail("Utility button outside display")
				return
		for key in buttons:
			var rect:Rect2=buttons[key]
			if rect.position.x<0 or rect.position.y<0 or rect.end.x>hud.size.x or rect.end.y>hud.size.y:
				fail("Button extends beyond landscape viewport: "+key)
				return
		events.clear()
		last_move=Vector2.ZERO
		hud.command.connect(func(name:String):events.append(name))
		hud.movement.connect(func(value:Vector2):last_move=value)
		var attack_center:Vector2=(buttons["Attack"] as Rect2).get_center()
		hud._input(touch(0,joy+Vector2(radius*0.3,0),true))
		if last_move.x<=0.05:
			fail("Movement stick did not respond")
			return
		hud._input(touch(1,attack_center,true))
		if events.is_empty() or events.back()!="Attack":
			fail("Combat touch failed while movement finger held")
			return
		hud._input(touch(0,joy,false))
		if last_move!=Vector2.ZERO:
			fail("Joystick did not release")
			return
		hud.loot_available=true
		hud.queue_redraw()
		await process_frame
		if not hud.buttons.has("Loot"):
			fail("Loot button missing")
			return
		hud.queue_free()
		await process_frame
		print("LANDSCAPE_HUD_V240_LAYOUT_OK ",screen)
	print("LANDSCAPE_HUD_V240_OK joystick, combat, inventory, pause, multi-touch")
	quit(0)
