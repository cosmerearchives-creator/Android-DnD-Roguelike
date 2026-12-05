extends Node3D
const DATA=preload("res://inventory_data.gd")

func _ready()->void:
	process_mode=Node.PROCESS_MODE_ALWAYS
	call_deferred("_run")

func _fail(message:String)->void:
	printerr("CORPSE_LOOT_UI_FAIL "+message)
	get_tree().paused=false
	get_tree().quit(1)

func _run()->void:
	var room:Node3D=get_node("Room")
	for i in 120:
		if room.enemies!=null and room.enemies.mobs.size()==1:break
		await get_tree().process_frame
	if room.enemies==null or room.enemies.mobs.size()!=1:
		_fail("Opponent not spawned");return
	if not room.pc_mode:
		_fail("Expected PC mode");return
	var target:CharacterBody3D=room.enemies.mobs[0].body
	var weapon_id:String=str(room.enemies.mobs[0].get("weapon",""))
	if weapon_id=="":
		_fail("Opponent lacks actual weapon");return
	# This creates a real corpse using the existing on-kill system.
	room.enemies._defeat_index(0)
	if room.enemies.corpses.is_empty():
		_fail("Real enemy did not create corpse");return
	var corpse_data:Dictionary=room.enemies.corpses.back()
	# Force one genuine catalog component to verify both loot slots.
	corpse_data["component"]="holy_water"
	var corpse:Node3D=corpse_data.body
	corpse.global_position=room.player.global_position+Vector3(1.0,0,-0.5)
	var loot:Dictionary=room.enemies.corpse_weapon(corpse)
	if str(loot.get("id",""))!=weapon_id:
		_fail("Corpse weapon mismatch");return
	var gear=DATA.new()
	var before:int=gear.count_of(weapon_id)
	var water_before:int=gear.count_of("holy_water")
	room._search_nearest_corpse()
	var panel:Control=room.loot_dialog as Control
	if panel==null or panel.name!="CorpseLootScreen" or not get_tree().paused:
		_fail("New PC loot panel missing or combat not paused");return
	if panel.items.is_empty() or str(panel.items[0].id)!=weapon_id:
		_fail("Panel did not load actual dropped weapon");return
	if panel.items.size()!=2 or panel._slots.size()!=18:
		_fail("Incorrect slot count or actual second item missing");return
	panel.get_node("ReferenceSizedLootUI/LootItemGrid/SelectLoot_1").pressed.emit()
	if panel.selected!=1 or str(panel.items[1].id)!="holy_water":
		_fail("Second loot slot did not switch item details");return
	if not is_instance_valid(panel.get_node_or_null("ReferenceSizedLootUI/TakeAll")):
		_fail("Take All missing");return
	if not is_instance_valid(panel.get_node_or_null("ReferenceSizedLootUI/Close")):
		_fail("Close missing");return
	panel.get_node("ReferenceSizedLootUI/Close").pressed.emit()
	if room.loot_dialog!=null or get_tree().paused or gear.count_of(weapon_id)!=before:
		_fail("Close transferred items or left paused");return
	# Escape also dismisses without transferring loot or opening Pause.
	room._search_nearest_corpse()
	panel=room.loot_dialog as Control
	if panel==null:
		_fail("Corpse not re-openable after Close");return
	var escape:=InputEventKey.new()
	escape.keycode=KEY_ESCAPE
	escape.pressed=true
	panel._input(escape)
	if room.loot_dialog!=null or get_tree().paused or DATA.new().count_of(weapon_id)!=before:
		_fail("Escape did not cancel the loot window cleanly");return
	# Reopen and confirm single inventory transfer + consumed corpse.
	room._search_nearest_corpse()
	panel=room.loot_dialog as Control
	if panel==null:
		_fail("Corpse not re-openable after Escape");return
	panel.get_node("ReferenceSizedLootUI/TakeAll").pressed.emit()
	if room.loot_dialog!=null or get_tree().paused:
		_fail("Take All did not close modal or unpause");return
	if not room.enemies.corpse_weapon(corpse).is_empty():
		_fail("Loot still available after Take All");return
	if DATA.new().count_of(weapon_id)!=before+1:
		_fail("Take All weapon count not incremented exactly once");return
	if DATA.new().count_of("holy_water")!=water_before+1:
		_fail("Take All did not also transfer the actual loot component");return
	room._search_nearest_corpse()
	if room.loot_dialog!=null:
		_fail("Previously looted corpse can be searched twice");return
	print("CORPSE_LOOT_UI_OK 18_slots selected_details close_no_transfer take_all_once real_corpse pc_only")
	get_tree().quit(0)
