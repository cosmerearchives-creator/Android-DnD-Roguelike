extends SceneTree
const UI=preload("res://minimal_inventory_screen.tscn")
const DATA=preload("res://inventory_data.gd")
const CATALOG=preload("res://combat_action_catalog.gd")
const PREFS=preload("res://combat_action_preferences.gd")

func _initialize()->void:call_deferred("_run")
func _fail(message:String)->void:
	printerr("COMBAT_ACTIONS_UI_FAIL "+message)
	DATA.test_room_mode=false
	quit(1)
func _run()->void:
	root.size=Vector2i(1600,900)
	DATA.test_room_mode=true
	var profile:Dictionary={"race":"Human","class":"Cleric","level":1,"scores":{"WIS":16},
		"cantrips":["Sacred Flame"],"prepared_spells":[],"spellbook":[]}
	var available:Array[Dictionary]=CATALOG.build("Cleric",profile,"mace")
	if not available.any(func(x):return x.id=="Weapon Attack" and x.category=="action"):
		_fail("Mace missing from action catalog");return
	if not available.any(func(x):return x.id=="Sacred Flame" and x.category=="action"):
		_fail("Sacred Flame not available");return
	if not available.any(func(x):return x.id=="War Priest" and x.category=="bonus"):
		_fail("War Priest not available in bonus actions");return
	var owner_key:String="test_actions_local_room"
	var preferences:=PREFS.new(owner_key)
	preferences.assign(1,"Weapon Attack")
	preferences.assign(2,"Sacred Flame")
	preferences.set_mode("Weapon Attack","Instant")
	preferences.set_mode("Sacred Flame","Tactical")
	preferences.set_mode("Shield of Faith","Hold")
	var persisted:=PREFS.new(owner_key)
	if persisted.action_for(1)!="Weapon Attack" or persisted.action_for(2)!="Sacred Flame":
		_fail("0-9 bindings did not persist");return
	if persisted.mode_for("Sacred Flame")!="Tactical" or persisted.mode_for("Shield of Faith")!="Hold" or persisted.mode_for("Weapon Attack")!="Instant":
		_fail("Per-ability casting types did not persist separately");return
	var screen:Control=UI.instantiate()
	screen.testing_branch_room=true
	root.add_child(screen)
	screen.set_action_data(available,owner_key,"Weapon Attack")
	for i in 5:await process_frame
	screen._set_main_view("Actions")
	if not screen.actions_panel.visible or screen.inventory_right.visible:
		_fail("Actions and Inventory are not independent right panes");return
	if screen.tab_controls["Items"].visible:
		_fail("Inventory sub-tabs should not appear over Actions");return
	var panel:Control=screen.actions_panel
	if panel.tiles.size()<2 or not panel.tiles.has("Weapon Attack") or not panel.tiles.has("Sacred Flame"):
		_fail("Weapon and spell tiles not both rendered");return
	if panel.preferences.mode_for("Sacred Flame")!="Tactical":
		_fail("Saved Casting Type not shown");return
	panel._choose("Sacred Flame")
	if panel.chosen!="Sacred Flame":
		_fail("Ability not selected");return
	panel._set_category("bonus")
	if not panel.tiles.has("War Priest") or not panel.tiles.has("Shield of Faith"):
		_fail("Bonus Action tab did not filter spells and features");return
	if panel.tiles.has("Weapon Attack"):
		_fail("Weapon attack appeared as bonus action");return
	panel._set_category("action")
	panel._hovered="Sacred Flame"
	var key:=InputEventKey.new()
	key.pressed=true
	key.keycode=KEY_9
	panel._unhandled_input(key)
	if PREFS.new(owner_key).action_for(9)!="Sacred Flame" or PREFS.new(owner_key).action_for(2)=="Sacred Flame":
		_fail("Hover + number reassignment failed");return
	if screen.slot_cells.size()!=12 or screen.item_grid.get_child_count()!=50:
		_fail("Equipment/storage changed while opening Actions");return
	print("COMBAT_ACTIONS_UI_OK weapon_and_spell 0-9_save casting_modes_bonus_tabs")
	DATA.test_room_mode=false
	quit(0)
