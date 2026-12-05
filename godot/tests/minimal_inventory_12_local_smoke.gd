extends SceneTree
const UI=preload("res://minimal_inventory_screen.tscn")
const DATA=preload("res://inventory_data.gd")
const EXPECTED=["Head","Body","Main Hand","Left Ring","Waist","Hands","Eyes","Cloak","Off Hand","Right Ring","Accessory","Feet"]

func _initialize()->void:
	call_deferred("_run")

func _bad(reason:String)->void:
	printerr("MINIMAL_INVENTORY_LOCAL_FAILED "+reason)
	quit(1)

func _run()->void:
	DATA.test_room_mode=true
	root.size=Vector2i(1600,900)
	var screen:Control=UI.instantiate()
	screen.testing_branch_room=true
	root.add_child(screen)
	for i in 5:await process_frame
	if DATA.SLOT_NAMES!=EXPECTED:
		_bad("Equipment data does not have exactly twelve approved slots")
		return
	if screen.slot_cells.size()!=12:
		_bad("Expected twelve equipment cells, got %d" % screen.slot_cells.size())
		return
	if screen.tab_controls.size()!=4:
		_bad("Expected exactly four inventory tabs")
		return
	for key in EXPECTED:
		if not screen.slot_cells.has(key):
			_bad("Missing slot "+key)
			return
	if screen.data.equipped_id("Main Hand")!="mace" or screen.data.items.size()!=2:
		_bad("Testing room unexpectedly reads owned equipment")
		return
	if screen.find_child("InventoryHeader",true,false)==null or screen.find_child("ActionsHeader",true,false)==null:
		_bad("Inventory/Actions header absent")
		return
	if screen.find_child("ActionsHeader",true,false).disabled:
		_bad("Actions page should now be interactive")
		return
	if screen.item_grid.get_child_count()!=50:
		_bad("Expected fifty backpack squares, got %d" % screen.item_grid.get_child_count())
		return
	if screen.item_grid.columns!=10:
		_bad("Expected ten columns")
		return
	if not screen.testing_branch_room:
		_bad("Testing room preset mode missing")
		return
	for tab in ["Items","Materials","Quest","Equipment"]:
		screen._select_tab(tab)
		if screen.active_tab!=tab or screen.item_grid.get_child_count()!=50:
			_bad("Tab or 50 empty squares broke for "+tab)
			return
	var canvas:Control=screen.canvas
	var char_frame:Control=screen.find_child("CharacterEquipmentPanel",true,false)
	var inventory:Control=screen.find_child("InventoryPanel",true,false)
	if char_frame==null or inventory==null:
		_bad("Reference left/right layout missing")
		return
	if canvas.size!=Vector2(1600,900):
		_bad("Expected 1600x900 reference layout")
		return
	if screen.hud_preview==null or not screen.hud_preview.pc_mode:
		_bad("Clock / bottom HUD reference not mounted")
		return
	DATA.test_room_mode=false
	print("MINIMAL_INVENTORY_LOCAL_OK slots=12 backpack=50 columns=10 tabs=4 combat_hud=true")
	quit(0)
