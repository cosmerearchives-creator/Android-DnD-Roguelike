extends Node3D
const ACTIONS=preload("res://combat_action_rules.gd")
const INVENTORY=preload("res://inventory_data.gd")
const CAST=preload("res://class_spellcasting.gd")

func _ready()->void:
	process_mode=Node.PROCESS_MODE_ALWAYS
	call_deferred("_check")

func _bad(message:String)->void:
	printerr("TESTING_BRANCH_ACTIONS_FAIL "+message)
	get_tree().paused=false
	get_tree().quit(1)

func _check()->void:
	var room:Node3D=get_node("Room")
	for i in 45:
		if room.enemies!=null and room.enemies.mobs.size()>0:break
		await get_tree().process_frame
	if room.enemies==null or room.enemies.mobs.size()!=1:
		_bad("No single test enemy");return
	var target:CharacterBody3D=room.enemies.mobs[0].body
	if room.player_weapon_item!="mace" or INVENTORY.new().equipped_id("Main Hand")!="mace":
		_bad("Test cleric lacks an isolated mace");return
	# A persisted prior selection is valid; normalize this fixture before
	# asserting weapon-to-spell switching.
	room._select_combat_action("Weapon Attack")
	if room.hud.primary_weapon!="mace" or room.active_combat_action!="Weapon Attack":
		_bad("Weapon attack HUD could not select the starting mace");return
	var actions:Array[Dictionary]=room._action_definitions()
	if not actions.any(func(x):return x.id=="Weapon Attack") or not actions.any(func(x):return x.id=="Sacred Flame"):
		_bad("Weapon and spell not both available");return
	if not actions.any(func(x):return x.id=="War Priest" and x.category=="bonus"):
		_bad("War Priest not in Bonus Actions");return
	room.action_preferences.assign(1,"Weapon Attack")
	room.action_preferences.assign(2,"Sacred Flame")
	var key:=InputEventKey.new()
	key.pressed=true
	key.keycode=KEY_2
	room._unhandled_key(key)
	if room.active_combat_action!="Sacred Flame" or room.hud.primary_weapon!="":
		_bad("Key 2 did not switch from mace to Sacred Flame icon");return
	if CAST.remaining(room.rest_state,CAST.MANA)!=2:
		_bad("Selecting spell spent mana");return
	var pos:Vector3=room.player.global_position
	room.action_preferences.set_mode("Sacred Flame","Tactical")
	room._execute_active_action()
	if not get_tree().paused or room.targeting_overlay==null or room.camera.global_position.y<15:
		_bad("Tactical did not pause and elevate camera");return
	if room.player.global_position.distance_to(pos)>0.01:
		_bad("Tactical moved character");return
	room._cancel_combat_targeting()
	if get_tree().paused or CAST.remaining(room.rest_state,CAST.MANA)!=2 or not ACTIONS.available(room.player_actions,room.player_conditions):
		_bad("Tactical cancel spent mana/action or failed to resume");return
	room.action_preferences.set_mode("Sacred Flame","Hold")
	room._execute_active_action()
	if not get_tree().paused or room.targeting_overlay==null:
		_bad("Hold did not pause gameplay");return
	room.targeting_overlay.can_confirm=true
	room.targeting_overlay.chosen_enemy=target
	room.targeting_overlay.chosen_ground=target.global_position
	var release:=InputEventMouseButton.new()
	release.button_index=MOUSE_BUTTON_LEFT
	release.pressed=false
	room.targeting_overlay._input(release)
	if get_tree().paused:
		_bad("Hold release did not resume gameplay");return
	if CAST.remaining(room.rest_state,CAST.MANA)!=2:
		_bad("Sacred Flame spent mana");return
	if ACTIONS.available(room.player_actions,room.player_conditions):
		_bad("Sacred Flame did not spend action on committed cast");return
	# Reset the action cycle to exercise the other active action explicitly.
	room.player_actions=ACTIONS.initial()
	key.keycode=KEY_1
	room._unhandled_key(key)
	if room.active_combat_action!="Weapon Attack" or room.hud.primary_weapon!="mace":
		_bad("Key 1 did not return to mace model preview");return
	# Move enemy within melee reach for the live weapon strike (not 30-ft away).
	target.global_position=room.player.global_position+Vector3(0,0,-1.0)
	room.action_preferences.set_mode("Weapon Attack","Instant")
	var remaining:int=CAST.remaining(room.rest_state,CAST.MANA)
	room._execute_active_action()
	if ACTIONS.available(room.player_actions,room.player_conditions):
		_bad("Mace attack did not use one action");return
	if CAST.remaining(room.rest_state,CAST.MANA)!=remaining:
		_bad("Weapon strike consumed mana");return
	if INVENTORY.new().equipped_id("Main Hand")!="mace":
		_bad("Mace equipment disappeared");return
	print("TESTING_BRANCH_ACTIONS_OK mace_model sacred_flame 1_2_switch tactical_cancel hold_release action_mana")
	get_tree().quit(0)
