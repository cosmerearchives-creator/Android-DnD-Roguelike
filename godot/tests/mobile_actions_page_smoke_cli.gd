extends SceneTree
# Phone inventory: the Actions page lists the hero's unlocked actions, and the
# attack button uses the action chosen there.
func _initialize()->void:call_deferred("_run")
func _fail(reason:String)->void:
	printerr("MOBILE_ACTIONS_PAGE_FAIL "+reason)
	paused=false
	quit(1)
func _run()->void:
	root.size=Vector2i(1536,708)
	if change_scene_to_file("res://world_hub.tscn")!=OK:
		_fail("hub failed to open");return
	for i in 30:await process_frame
	var world:Node3D=current_scene
	if world==null or world.pc_mode:
		_fail("phone hub setup failed");return
	world.toggle_inventory("Actions")
	for i in 5:await process_frame
	var screen:Control=world.inventory_panel
	if not is_instance_valid(screen) or not is_instance_valid(screen.actions_panel):
		_fail("inventory or actions page missing");return
	var panel:Control=screen.actions_panel
	var total:int=panel.abilities.size()
	if total<1:
		_fail("no actions listed on phone");return
	var shown:int=panel.tiles.size()
	panel._set_category("bonus")
	var bonus:int=panel.tiles.size()
	panel._set_category("action")
	if shown+bonus<1:
		_fail("actions listed but no tiles drawn");return
	# Same look as desktop, but a swipe scrolls and tap areas leave no gaps.
	var scroll:=panel.get_node("ScrollableAbilityGrid") as ScrollContainer
	if not panel.touch_friendly or scroll.scroll_deadzone<8:
		_fail("phone touch handling not applied");return
	for id in panel.tiles:
		var tile:Button=panel.tiles[id]
		if tile.size.x<91.0 or tile.size.y<68.0 or tile.mouse_filter!=Control.MOUSE_FILTER_PASS or tile.tooltip_text!="":
			_fail("icon blocks swiping, has a small tap area or a tooltip: "+id);return
	var usable:Array=panel.tiles.keys().filter(func(id):return not panel.tiles[id].disabled)
	for id in [usable[1],usable[0],usable[2],usable[1]]:
		panel.tiles[id].pressed.emit()
		if world.active_combat_action!=id or panel.chosen!=id:
			_fail("could not switch to "+id);return
		if screen.hud_preview.primary_action!=id:
			_fail("action icon on the screen did not change to "+id);return
	# Selecting a listed action makes it the attack button's action.
	var pick:String=str(panel.abilities[panel.abilities.size()-1].get("id",""))
	panel._choose(pick)
	if world.active_combat_action!=pick:
		_fail("selection did not reach the attack button: "+world.active_combat_action);return
	# A phone has no Esc key: the X must close the screen and resume play.
	var close:=screen.find_child("CloseInventory",true,false) as Button
	if close==null or not close.is_visible_in_tree():
		_fail("no close button on the inventory");return
	var fps:CanvasLayer=world.performance_diagnostics
	if is_instance_valid(fps) and fps.visible:
		_fail("FPS box still drawn over the inventory");return
	close.pressed.emit()
	for i in 3:await process_frame
	if paused or is_instance_valid(world.inventory_panel):
		_fail("close button did not return to the game");return
	if is_instance_valid(fps) and not fps.visible:
		_fail("FPS box not restored after closing");return
	print("MOBILE_ACTIONS_PAGE_OK class=",world._hero_class," actions=",shown," bonus=",bonus," selected=",pick)
	paused=false
	quit(0)
