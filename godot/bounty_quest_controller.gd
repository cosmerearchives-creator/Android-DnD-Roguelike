extends Node
## Board -> accepted portal -> encounter -> timed return. No reward/unlock rules yet.
const FANTASY=preload("res://creator_ui/creator_fantasy_theme.gd")
const ACTOR=preload("res://bounty_goblin_actor.gd")
const SAVE="user://bounty_quest.cfg"
const HUB="res://world_hub.tscn"
const AREA="res://goblin_bounty_area.tscn"
const STORY=preload("res://story_progress.gd")
const STORY_SCENE=preload("res://story_cinematic.gd")
const POSITIONS=[Vector3(-13,0,-11),Vector3(13,0,-11),Vector3(0,0,13)]
# In front of the portal platform, facing the ring.
const LANDING=Vector3(8.5,0,-0.4)
const LANDMARKS=preload("res://procedural_expedition_landmarks.gd")
var game:Node3D
var state:Dictionary={}
var overlay:CanvasLayer
var panel:Control
var destinations_panel:Control
var destination_bounty_button:Button
var hint:Button
var objective:Label
var accept_button:Button
var return_left:float=-1.0
var transitioning:bool=false
## Where the hub portal leads once attuned at its pedestal: "", "bounty" or "wilds".
var portal_destination:String=""
var last_portal_local:Variant=null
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
			game.camera_yaw=PI
			game.yaw=PI
			if str(state.get("return_reason","success"))=="death":
				var pre_run_hp:int=STORY.snapshot_health(game._combat_owner_key())
				if pre_run_hp>0:
					game.player_hp=mini(pre_run_hp,game.player_max_hp)
					game._saved_player_hp=game.player_hp
			state={"status":"available","defeated":[],"variants":[],"land_at_portal":false}
			save_state()
			STORY.checkpoint(game,self,"hub-return")
			STORY.clear_entry_snapshot()
		# The portal stays dark until a destination is chosen at the pedestal.
		game.hub_scenery.set_portal_active(false)
	else:
		if str(state.status) not in ["accepted","active","returning"]:
			# Direct scene entry is not an alternate way to accept a bounty.
			transitioning=true
			game.get_tree().call_deferred("change_scene_to_file",HUB)
			return
		game.player.global_position=Vector3(0,0,-17)
		if str(state.status)=="returning":
			begin_return(str(state.get("return_reason","success")))
			return
		state.status="active"
		save_state()
		game.enemies.enemy_defeated.connect(on_defeated)
		for slot in 3:
			if slot not in state.defeated:
				ACTOR.spawn(game.enemies,int(state.variants[slot]),POSITIONS[slot],slot)
		objective.text="Goblin Bounty  ·  %d / 3 defeated" % state.defeated.size()
		STORY.checkpoint(game,self,"portal-entry")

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
	return (is_instance_valid(panel) and panel.visible) or (is_instance_valid(destinations_panel) and destinations_panel.visible)

func nearby()->String:
	if not game.hub_mode or transitioning or game.player_hp<=0:return ""
	var board:Node3D=game.hub_scenery.get_node("BountyBoardCartographersShrine")
	var board_distance:float=game.enemies.flat_distance(game.player.global_position,board.global_position)
	var pedestal:Node3D=game.hub_scenery.get("portal_pedestal") as Node3D
	var pedestal_distance:float=game.enemies.flat_distance(game.player.global_position,pedestal.global_position) if is_instance_valid(pedestal) else INF
	var vae:Node3D=game.hub_scenery.get_node_or_null("VaelithAstralElf")
	if is_instance_valid(vae) and STORY.next_vae_dialogue()!="":
		var vae_distance:float=game.enemies.flat_distance(game.player.global_position,vae.global_position)
		if vae_distance<=2.6 and vae_distance<board_distance and vae_distance<pedestal_distance:return "vae"
	if board_distance<=3.0:return "board"
	if pedestal_distance<=2.3:return "pedestal"
	return ""

func interact()->bool:
	match nearby():
		"vae":talk_to_vae();return true
		"board":open_board();return true
		"pedestal":
			open_destinations()
			return true
	return false

func open_destinations()->void:
	if menu_open() or transitioning:return
	destination_bounty_button.disabled=str(state.status) not in ["accepted","active"]
	destinations_panel.show()
	game.stick=Vector2.ZERO
	game.get_tree().paused=true
	game._sync_pc_mouse_mode()

func close_destinations()->void:
	if not is_instance_valid(destinations_panel):return
	destinations_panel.hide()
	game.get_tree().paused=false
	game._sync_pc_mouse_mode()

## Pedestal choice: remember the destination and light the portal.
func select_destination(kind:String)->void:
	if kind=="bounty" and str(state.status) not in ["accepted","active"]:return
	close_destinations()
	portal_destination=kind
	last_portal_local=null
	game.hub_scenery.set_portal_active(true)
	var place:String="the Goblin Bounty" if kind=="bounty" else "the Eclipsed Wilds"
	game._show_combat_notice("Portal attuned to "+place+". Walk through the portal to travel.")

func travel_through_portal()->void:
	match portal_destination:
		"bounty":enter_quest()
		"wilds":enter_generated_world()

## Travel only when the player passes through the ring, not on the platform.
func _check_portal_crossing()->void:
	var portal:Node3D=game.hub_scenery.get_node_or_null("ArcanePortalNearVaelith") as Node3D
	if portal==null or portal_destination=="" or not bool(game.hub_scenery.portal_active):
		last_portal_local=null
		return
	var now:Vector3=portal.to_local(game.player.global_position)
	if last_portal_local!=null and LANDMARKS.crossed_portal(last_portal_local,now):
		last_portal_local=null
		travel_through_portal()
		return
	last_portal_local=now if Vector2(now.x,now.z).length()<8.0 else null

func enter_generated_world()->void:
	if transitioning:return
	transitioning=true
	close_destinations()
	game.get_tree().paused=false
	# Independent visual test realm. Do not mark a bounty accepted or change
	# portal loot, Essence, character progression, or story-quest markers.
	game._persist_world_clock()
	game._persist_rest_state()
	game._save_combat_status()
	# Look up the registered loading-screen autoload at runtime. This script
	# is also compiled as a stand-alone preload in story regression tests.
	var loading:Node=game.get_node_or_null("/root/ForestLoading")
	if loading==null:
		transitioning=false
		game._show_combat_notice("Loading screen unavailable; cannot open the generated realm.")
		return
	loading.call("transition_to_scene","res://procedural_expedition.tscn","Generating Eclipsed Wilds")
	if str(loading.get("loading_scene_target"))!="res://procedural_expedition.tscn":
		transitioning=false

func talk_to_vae()->void:
	var kind:String=STORY.next_vae_dialogue()
	if kind.is_empty():return
	var event:String="spoke_before_portal" if kind=="guidance" else "first_activation_dialogue_seen"
	if not STORY.mark(event):
		game._show_combat_notice("Could not save Vae's conversation.")
		return
	var scene:CanvasLayer=STORY_SCENE.new()
	scene.configure(STORY.script_for(kind),Callable(),false)
	game.get_tree().root.add_child(scene)
	game.stick=Vector2.ZERO
	print("STORY_VAE_DIALOGUE ",kind)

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
	if not STORY.flag("first_portal_activated"):STORY.mark("first_portal_activated")
	save_state()
	close_board()
	game._show_combat_notice("Goblin bounty accepted. Choose it at the portal pedestal.")

func enter_quest()->void:
	if transitioning or str(state.status) not in ["accepted","active"]:return
	transitioning=true
	STORY.checkpoint(game,self,"before-portal-entry")
	if not STORY.snapshot_entry(game._combat_owner_key()):
		transitioning=false
		game._show_combat_notice("Portal entry blocked: could not preserve pre-quest character state.")
		return
	STORY.mark("first_quest_entered")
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

func begin_return(reason:String="success")->void:
	state.status="returning"
	state["return_reason"]=reason
	save_state()
	return_left=3.0
	objective.text="Defeated - portal retrieving the adventurer" if reason=="death" else "Bounty complete - returning in 3 seconds"
	game.auto_attack_enabled=false

func on_player_death()->void:
	if not game.bounty_area_mode or transitioning or str(state.get("status",""))!="active":return
	begin_return("death")
	print("STORY_PORTAL_DEATH_RETURN_QUEUED")

func _prepare_hub_return()->void:
	if transitioning:return
	transitioning=true
	var reason:String=str(state.get("return_reason","success"))
	var flag_name:String="first_death_seen" if reason=="death" else "first_success_seen"
	if not STORY.flag(flag_name):
		var scene:CanvasLayer=STORY_SCENE.new()
		scene.configure(STORY.script_for("death" if reason=="death" else "success"),_complete_hub_return.bind(reason),true)
		game.get_tree().root.add_child(scene)
		return
	_complete_hub_return(reason)

func _complete_hub_return(reason:String)->void:
	if reason=="death":
		if not STORY.restore_entry(game._combat_owner_key()):
			game._show_combat_notice("Could not restore the portal-entry save.")
			transitioning=false
			return
	else:
		game._save_combat_status()
		game._persist_rest_state()
	game._persist_world_clock()
	state["land_at_portal"]=true
	save_state()
	if reason=="death":STORY.mark("first_death_seen")
	else:STORY.mark("first_success_seen")
	game.get_tree().paused=false
	game.get_tree().call_deferred("change_scene_to_file",HUB)

func _process(delta:float)->void:
	if not is_instance_valid(hint):return
	if game.bounty_area_mode and str(state.get("status",""))=="active" and game.player_hp<=0:
		on_player_death()
	if transitioning or menu_open() or game.get_tree().paused:
		hint.hide()
		return
	if return_left>=0.0:
		return_left=maxf(0.0,return_left-delta)
		objective.text=("Portal retrieving fallen adventurer - %d" if str(state.get("return_reason","success"))=="death" else "Bounty complete - Returning in %d") % ceili(return_left)
		if return_left==0.0:_prepare_hub_return()
		return
	if game._simulation_blocked():
		hint.hide()
		return
	if game.hub_mode:
		_check_portal_crossing()
		if transitioning:
			hint.hide()
			return
	var target=nearby()
	hint.visible=target!=""
	if target=="vae":hint.text="E - Speak with Vae" if game.pc_mode else "Speak with Vae"
	elif target=="pedestal":hint.text="E - Portal Pedestal" if game.pc_mode else "Portal Pedestal"
	else:hint.text="E · Bounty Board" if game.pc_mode else "Bounty Board"

func _unhandled_key_input(event:InputEvent)->void:
	if menu_open() and event is InputEventKey and event.pressed and event.keycode==KEY_ESCAPE:
		if is_instance_valid(destinations_panel) and destinations_panel.visible:close_destinations()
		else:close_board()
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
	description.text="Defeat 3 goblins in the combat area.\n\nAccept this bounty, then choose it at the portal pedestal.\nWalk through the lit portal to begin.\n\nOnce all three fall, return here after 3 seconds."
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
	_build_portal_destinations()

func _build_portal_destinations()->void:
	destinations_panel=Control.new()
	destinations_panel.name="PortalDestinations"
	destinations_panel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	overlay.add_child(destinations_panel)
	var shade:=ColorRect.new()
	shade.color=Color(0.0,0.025,0.04,0.83)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	destinations_panel.add_child(shade)
	var center:=CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	destinations_panel.add_child(center)
	var card:=PanelContainer.new()
	card.custom_minimum_size=Vector2(520.0,0.0)
	card.add_theme_stylebox_override("panel",style())
	center.add_child(card)
	var stack:=VBoxContainer.new()
	stack.add_theme_constant_override("separation",16)
	card.add_child(stack)
	var title:=Label.new()
	title.text="PORTAL PEDESTAL - CHOOSE DESTINATION"
	FANTASY.label(title,25,"title")
	stack.add_child(title)
	var description:=Label.new()
	description.text="Choose where the portal leads. It lights up once attuned;\nwalk through it to travel. Exploring the Wilds changes no quest progress."
	FANTASY.label(description,18)
	stack.add_child(description)
	destination_bounty_button=Button.new()
	destination_bounty_button.name="PortalGoblinBounty"
	destination_bounty_button.text="Goblin Bounty (requires an accepted bounty)"
	destination_bounty_button.custom_minimum_size.y=50
	FANTASY.button(destination_bounty_button,18,true)
	destination_bounty_button.pressed.connect(select_destination.bind("bounty"))
	stack.add_child(destination_bounty_button)
	var experiment:=Button.new()
	experiment.name="PortalGeneratedWorld"
	experiment.text="Explore Eclipsed Wilds - 2 km Generated World"
	experiment.custom_minimum_size.y=54
	FANTASY.button(experiment,18,true)
	experiment.pressed.connect(select_destination.bind("wilds"))
	stack.add_child(experiment)
	var exit:=Button.new()
	exit.name="ClosePortalDestinations"
	exit.text="Cancel"
	FANTASY.button(exit,18)
	exit.pressed.connect(close_destinations)
	stack.add_child(exit)
	destinations_panel.hide()
