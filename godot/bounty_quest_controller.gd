extends Node
## Board -> accepted portal -> encounter -> timed return. No reward/unlock rules yet.
const FANTASY=preload("res://creator_ui/creator_fantasy_theme.gd")
const ACTOR=preload("res://bounty_goblin_actor.gd")
const SAVE="user://bounty_quest.cfg"
const HUB="res://world_hub.tscn"
const AREA="res://goblin_bounty_area.tscn"
const POSITIONS=[Vector3(-13,0,-11),Vector3(13,0,-11),Vector3(0,0,13)]
const LANDING=Vector3(8.5,0,5.1)
var game:Node3D
var state:Dictionary={}
var overlay:CanvasLayer
var panel:Control
var hint:Button
var objective:Label
var accept_button:Button
var return_left:float=-1.0
var transitioning:bool=false
var rng=RandomNumberGenerator.new()

func _ready()->void:
	game=get_parent()
	process_mode=Node.PROCESS_MODE_ALWAYS
	rng.randomize()

func setup()->void:
	if not game.hub_mode and not game.bounty_area_mode:
		set_process(false)
		return
	load_state()
	build_ui()
	if game.hub_mode:
		if bool(state.get("land_at_portal",false)) or str(state.status)=="returning":
			var payment:Dictionary=preload("res://hub_essence_bank.gd").settle_portal_loot()
			if bool(payment.get("ok",false)) and int(payment.get("credited_cp",0))>0:
				print("HUB_ESSENCE_PORTAL_CREDIT ",float(int(payment.credited_cp))/100.0)
			game.player.global_position=LANDING
			game.player.velocity=Vector3.ZERO
			state={"status":"available","defeated":[],"variants":[],"land_at_portal":false}
			save_state()
		game.hub_scenery.set_portal_active(str(state.status) in ["accepted","active"])
	else:
		if str(state.status) not in ["accepted","active","returning"]:
			# Direct scene entry is not an alternate way to accept a bounty.
			transitioning=true
			game.get_tree().call_deferred("change_scene_to_file",HUB)
			return
		game.player.global_position=Vector3(0,0,-17)
		if str(state.status)=="returning":
			begin_return()
			return
		state.status="active"
		save_state()
		game.enemies.enemy_defeated.connect(on_defeated)
		for slot in 3:
			if slot not in state.defeated:
				ACTOR.spawn(game.enemies,int(state.variants[slot]),POSITIONS[slot],slot)
		objective.text="Goblin Bounty  ·  %d / 3 defeated" % state.defeated.size()

func load_state()->void:
	state={"status":"available","defeated":[],"variants":[],"land_at_portal":false}
	var cfg=ConfigFile.new()
	if cfg.load(SAVE)!=OK:return
	if str(cfg.get_value("bounty","owner",""))!=game._combat_owner_key():return
	var stored=cfg.get_value("bounty","state",{})
	if stored is Dictionary:
		state.merge(stored,true)
	if str(state.status) not in ["available","accepted","active","returning"] or (str(state.status)!="available" and state.variants.size()!=3):
		state={"status":"available","defeated":[],"variants":[],"land_at_portal":false}

func save_state()->void:
	var cfg=ConfigFile.new()
	cfg.set_value("bounty","owner",game._combat_owner_key())
	cfg.set_value("bounty","state",state)
	cfg.save(SAVE)

func menu_open()->bool:
	return is_instance_valid(panel) and panel.visible

func nearby()->String:
	if not game.hub_mode or transitioning or game.player_hp<=0:return ""
	var board:Node3D=game.hub_scenery.get_node("BountyBoardCartographersShrine")
	if game.enemies.flat_distance(game.player.global_position,board.global_position)<=3.0:return "board"
	var portal:Node3D=game.hub_scenery.get_node("ArcanePortalNearVaelith")
	if game.enemies.flat_distance(game.player.global_position,portal.global_position)<=3.6:return "portal"
	return ""

func interact()->bool:
	match nearby():
		"board":open_board();return true
		"portal":
			if str(state.status) in ["accepted","active"]:enter_quest()
			else:game._show_combat_notice("Accept a bounty at the quest board to activate this portal.")
			return true
	return false

func open_board()->void:
	if menu_open():return
	accept_button.text="Accept Bounty" if str(state.status)=="available" else "Bounty Accepted · Use the Portal"
	accept_button.disabled=str(state.status)!="available"
	panel.show()
	game.stick=Vector2.ZERO
	game.get_tree().paused=true
	game._sync_pc_mouse_mode()
	accept_button.grab_focus()

func close_board()->void:
	panel.hide()
	game.get_tree().paused=false
	game._sync_pc_mouse_mode()

func accept_quest()->void:
	if str(state.status)!="available":return
	var variants:Array=[]
	for i in 3:variants.append(rng.randi_range(0,1))
	state={"status":"accepted","defeated":[],"variants":variants,"land_at_portal":false}
	save_state()
	game.hub_scenery.set_portal_active(true)
	close_board()
	game._show_combat_notice("Goblin bounty accepted. Enter the active portal.")

func enter_quest()->void:
	if transitioning or str(state.status) not in ["accepted","active"]:return
	transitioning=true
	game._save_combat_status()
	game._persist_rest_state()
	game._persist_world_clock()
	game.get_tree().paused=false
	game.get_tree().call_deferred("change_scene_to_file",AREA)

func on_defeated(body:CharacterBody3D)->void:
	if not game.bounty_area_mode or str(state.status)!="active" or not body.has_meta("bounty_slot"):return
	var slot:int=body.get_meta("bounty_slot")
	if slot in state.defeated:return
	state.defeated.append(slot)
	save_state()
	objective.text="Goblin Bounty  ·  %d / 3 defeated" % state.defeated.size()
	if state.defeated.size()==3:begin_return()

func begin_return()->void:
	state.status="returning"
	save_state()
	return_left=3.0
	objective.text="Bounty complete · Returning in 3 seconds"
	game.auto_attack_enabled=false

func _process(delta:float)->void:
	if not is_instance_valid(hint):return
	if transitioning or menu_open() or game.get_tree().paused or game._simulation_blocked():
		hint.hide()
		return
	if return_left>=0.0:
		return_left=maxf(0.0,return_left-delta)
		objective.text="Bounty complete · Returning in %d" % ceili(return_left)
		if return_left==0.0:
			transitioning=true
			state.land_at_portal=true
			save_state()
			game._save_combat_status()
			game._persist_rest_state()
			game._persist_world_clock()
			game.get_tree().call_deferred("change_scene_to_file",HUB)
		return
	var target=nearby()
	hint.visible=target!=""
	hint.text=("E · Bounty Board" if target=="board" else "E · Enter Goblin Bounty" if str(state.status) in ["accepted","active"] else "E · Inactive Portal") if game.pc_mode else ("Bounty Board" if target=="board" else "Enter Portal")

func _unhandled_key_input(event:InputEvent)->void:
	if menu_open() and event is InputEventKey and event.pressed and event.keycode==KEY_ESCAPE:
		close_board()
		game.get_viewport().set_input_as_handled()

func style()->StyleBoxFlat:
	var box=StyleBoxFlat.new()
	box.bg_color=Color(0.025,0.035,0.035,0.98)
	box.border_color=FANTASY.SOFT_GOLD
	box.set_border_width_all(2)
	box.set_corner_radius_all(14)
	box.content_margin_left=24
	box.content_margin_right=24
	box.content_margin_top=18
	box.content_margin_bottom=18
	return box

func build_ui()->void:
	overlay=CanvasLayer.new()
	overlay.layer=20
	add_child(overlay)
	hint=Button.new()
	hint.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	hint.position=Vector2(-160,-155)
	hint.size=Vector2(320,46)
	FANTASY.button(hint,20)
	hint.add_theme_stylebox_override("normal",style())
	hint.pressed.connect(interact)
	hint.hide()
	overlay.add_child(hint)
	objective=Label.new()
	objective.position=Vector2(24,132)
	objective.size=Vector2(520,35)
	FANTASY.label(objective,20)
	overlay.add_child(objective)
	panel=Control.new()
	panel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	overlay.add_child(panel)
	var shade=ColorRect.new()
	shade.color=Color(0,0,0,0.6)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	panel.add_child(shade)
	var center=CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	panel.add_child(center)
	var card=PanelContainer.new()
	card.custom_minimum_size=Vector2(600,0)
	card.add_theme_stylebox_override("panel",style())
	center.add_child(card)
	var column=VBoxContainer.new()
	column.add_theme_constant_override("separation",18)
	card.add_child(column)
	var title=Label.new()
	title.text="Bounty Board"
	FANTASY.label(title,30,"title")
	column.add_child(title)
	var name_label=Label.new()
	name_label.text="Goblin Trouble"
	FANTASY.label(name_label,24,"heading")
	column.add_child(name_label)
	var description=Label.new()
	description.text="Defeat 3 goblins in the combat area.\n\nAccept this bounty to activate the hub portal.\nApproach the portal and interact to begin.\n\nOnce all three fall, return here after 3 seconds."
	FANTASY.label(description,20)
	column.add_child(description)
	accept_button=Button.new()
	accept_button.custom_minimum_size.y=48
	FANTASY.button(accept_button,22,true)
	accept_button.add_theme_stylebox_override("normal",style())
	accept_button.pressed.connect(accept_quest)
	column.add_child(accept_button)
	var close=Button.new()
	close.text="Close"
	FANTASY.button(close,20)
	close.pressed.connect(close_board)
	column.add_child(close)
	panel.hide()
