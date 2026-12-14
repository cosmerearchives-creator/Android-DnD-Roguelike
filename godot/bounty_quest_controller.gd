extends Node
## Board -> accepted portal -> encounter -> timed return. No reward/unlock rules yet.
const FANTASY=preload("res://creator_ui/creator_fantasy_theme.gd")
const ACTOR=preload("res://bounty_goblin_actor.gd")
const SAVE="user://bounty_quest.cfg"
const HUB="res://world_hub.tscn"
const AREA="res://goblin_bounty_area.tscn"
const SEWER_AREA="res://sewer_area.tscn"
const FOREST_ENEMIES=preload("res://forest_enemies.gd")
const GRAVEYARD_ENEMIES=preload("res://graveyard_enemies.gd")
const SEWER=preload("res://sewer_level.gd")
const SEWER_ENEMIES=preload("res://sewer_enemies.gd")
const EXPEDITION=preload("res://expedition_progress.gd")
const PROGRESSION=preload("res://progression_rules.gd")
const STORY=preload("res://story_progress.gd")
const ARCHER=preload("res://wounded_archer.gd")
const TALK=preload("res://talk_box.gd")
const STORY_SCENE=preload("res://story_cinematic.gd")
const POSITIONS=[Vector3(-13,0,-11),Vector3(13,0,-11),Vector3(0,0,13)]
# In front of the portal platform, facing the ring.
const LANDING=Vector3(8.5,0,-0.4) # in front of the portal's original spot
const HUB_LAYOUT=preload("res://hub_layout.gd")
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
var sewer_left:int=0
var floor_number:int=1
var descend_panel:Control
var descend_title:Label
var descend_text:Label
var descend_button:Button
var posting_buttons:Array=[]
var posting_pages:Array=[]
var goblin_status:Label
var sewer_depth:Label
var forest_depth:Label
var graveyard_depth:Label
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
	# A character at the level for a subclass choice (Monk 3) picks it on arrival.
	game.get_tree().create_timer(2.5).timeout.connect(func():
		if is_instance_valid(game):preload("res://subclass_choice.gd").offer_if_needed(game))
	if game.sewer_mode:
		# It never accepts, advances or clears a bounty. The enemies return on
		# every visit.
		floor_number=EXPEDITION.current_floor(game.dungeon)
		_place_player(_entrance_point(),-PI/4.0 if game.dungeon in ["forest","graveyard"] else -PI/2.0)
		game.enemies.enemy_defeated.connect(_on_sewer_defeat)
		if game.dungeon=="graveyard":sewer_left=GRAVEYARD_ENEMIES.populate(game.enemies,game.get_node("GraveyardLevel"),floor_number)
		elif game.dungeon=="forest":sewer_left=FOREST_ENEMIES.populate(game.enemies,game.get_node("ForestLevel"),floor_number)
		else:
			sewer_left=SEWER_ENEMIES.populate(game.enemies,floor_number)
			ARCHER.place(game,floor_number)
		_show_sewer_count()
		return
	if game.hub_mode:
		ARCHER.place(game)
		if bool(state.get("from_sewer",false)):
			state.erase("from_sewer")
			if bool(state.get("sewer_death",false)):
				state.erase("sewer_death")
				var healthy:int=STORY.snapshot_health(game._combat_owner_key())
				if healthy>0:
					game.player_hp=PROGRESSION.carry_hp(game,healthy,PROGRESSION.entry_level(game._combat_owner_key()))
					game._saved_player_hp=game.player_hp
					game._save_combat_status()
					game._update_combat_hud()
				STORY.clear_entry_snapshot()
			save_state()
			var arrival:Transform3D=HUB_LAYOUT.place("Portal").orthonormalized()
			_place_player(arrival*Vector3(0,0,5.4),arrival.basis.get_euler().y)
		if bool(state.get("land_at_portal",false)) or str(state.status)=="returning":
			var payment:Dictionary=preload("res://hub_essence_bank.gd").settle_portal_loot()
			if bool(payment.get("ok",false)) and int(payment.get("credited_cp",0))>0:
				print("HUB_ESSENCE_PORTAL_CREDIT ",float(int(payment.credited_cp))/100.0)
			# Arrive in front of the portal, wherever it has been placed.
			var gate:Transform3D=HUB_LAYOUT.place("Portal").orthonormalized()
			var facing:float=gate.basis.get_euler().y
			game.player.global_position=gate*Vector3(0,0,5.4)
			game.player.velocity=Vector3.ZERO
			game.camera_yaw=facing
			game.yaw=facing
			if str(state.get("return_reason","success"))=="death":
				var pre_run_hp:int=STORY.snapshot_health(game._combat_owner_key())
				if pre_run_hp>0:
					game.player_hp=PROGRESSION.carry_hp(game,pre_run_hp,PROGRESSION.entry_level(game._combat_owner_key()))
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

func _place_player(at:Vector3,facing:float)->void:
	game.player.global_position=at
	game.player.velocity=Vector3.ZERO
	game.camera_yaw=facing
	game.yaw=facing

## Where things are on this level of the current section.
func _forest_level()->Node3D:
	return game.get_node_or_null("GraveyardLevel" if game.dungeon=="graveyard" else "ForestLevel") as Node3D

func _entrance_point()->Vector3:
	if game.dungeon in ["forest","graveyard"]:
		var level:=_forest_level()
		return level.ground_spot(level.ENTRANCE[0],level.ENTRANCE[1],0.2)
	return SEWER.entrance_at(floor_number)

func _descend_point()->Vector3:
	if game.dungeon in ["forest","graveyard"]:
		var level:=_forest_level()
		return level.ground_spot(level.CAVE[0],level.CAVE[1],0.0)
	return SEWER.descend_at(floor_number)

func _way_out_point()->Vector3:
	if game.dungeon in ["forest","graveyard"]:
		var level:=_forest_level()
		return level.ground_spot(level.WAY_OUT[0],level.WAY_OUT[1],0.0)
	return SEWER.way_out_at(floor_number)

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
	return (is_instance_valid(panel) and panel.visible) or (is_instance_valid(destinations_panel) and destinations_panel.visible) or (is_instance_valid(descend_panel) and descend_panel.visible)

func nearby()->String:
	var archer:=ARCHER.find(game)
	if archer!=null and not transitioning and game.player_hp>0 and archer.can_talk():return "archer"
	if game.sewer_mode and not transitioning and game.player_hp>0:
		if game.enemies.flat_distance(game.player.global_position,_descend_point())<=3.0:return "sewer_descend"
		return "sewer_exit" if game.enemies.flat_distance(game.player.global_position,_way_out_point())<=2.8 else ""
	if not game.hub_mode or transitioning or game.player_hp<=0:return ""
	var board:Node3D=game.hub_scenery.get_node("BountyBoardCartographersShrine")
	var board_distance:float=game.enemies.flat_distance(game.player.global_position,board.global_position)
	var pedestal:Node3D=game.hub_scenery.get("portal_pedestal") as Node3D
	var pedestal_distance:float=game.enemies.flat_distance(game.player.global_position,pedestal.global_position) if is_instance_valid(pedestal) else INF
	var vae:Node3D=game.hub_scenery.get_node_or_null("VaelithAstralElf")
	if is_instance_valid(vae):
		var vae_distance:float=game.enemies.flat_distance(game.player.global_position,vae.global_position)
		if vae_distance<=2.6 and vae_distance<board_distance and vae_distance<pedestal_distance:return "vae"
	if board_distance<=3.0:return "board"
	if pedestal_distance<=2.3:return "pedestal"
	return ""

func interact()->bool:
	match nearby():
		"archer":ARCHER.find(game).talk();return true
		"vae":talk_to_vae();return true
		"sewer_exit":leave_sewer();return true
		"sewer_descend":open_descend();return true
		"board":open_board();return true
		"pedestal":
			open_destinations()
			return true
	return false

func open_destinations()->void:
	if menu_open() or transitioning:return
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
	close_destinations()
	if kind in ["forest","sewer","graveyard"] and not STORY.flag("first_portal_activated"):STORY.mark("first_portal_activated")
	portal_destination=kind
	last_portal_local=null
	game.hub_scenery.set_portal_active(true)
	var place:String="the Forest" if kind=="forest" else "the Old Sewers" if kind=="sewer" else "the Graveyard" if kind=="graveyard" else "the Eclipsed Wilds"
	game._show_combat_notice("Portal attuned to "+place+". Walk through the portal to travel.")

func travel_through_portal()->void:
	match portal_destination:
		"wilds":enter_generated_world()
		"forest":enter_dungeon("forest")
		"sewer":enter_dungeon("sewer")
		"graveyard":enter_dungeon("graveyard")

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
	# Independent visual test realm. Do not mark a bounty accepted or change
	# portal loot, Essence, or story-quest markers.
	game._persist_world_clock()
	game._persist_rest_state()
	game._save_combat_status()
	# Dying out there puts the character back as they were at the portal.
	if not STORY.snapshot_entry(game._combat_owner_key()):
		game._show_combat_notice("Portal entry blocked: could not preserve pre-quest character state.")
		return
	transitioning=true
	PROGRESSION.start_mission(game._combat_owner_key())
	close_destinations()
	game.get_tree().paused=false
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

## Chosen on the bounty board: light the portal toward the sewers.
func choose_sewer()->void:
	close_board()
	select_destination("sewer")

## Chosen on the bounty board: light the portal toward the Graveyard.
func choose_graveyard()->void:
	close_board()
	select_destination("graveyard")

## Chosen on the bounty board: light the portal toward the Forest.
func choose_forest()->void:
	close_board()
	select_destination("forest")

func _show_sewer_count()->void:
	var place:String="%s  ·  Level %d" % [EXPEDITION.DUNGEONS[game.dungeon].name,floor_number]
	objective.text=place+"  ·  %d enemies remain" % sewer_left if sewer_left>0 else place+"  ·  Cleared"

## The drain at the far end of a floor: go deeper, go home, or stay.
func open_descend()->void:
	if menu_open() or transitioning:return
	var deeper:bool=EXPEDITION.has_floor(game.dungeon,floor_number+1)
	descend_title.text="Level %d  ·  %s" % [floor_number,EXPEDITION.floor_name(game.dungeon,floor_number)]
	if deeper:
		descend_text.text="The way leads down to Level %d, %s.\nGoing down takes an hour. Your health, level and experience come with you." % [floor_number+1,EXPEDITION.floor_name(game.dungeon,floor_number+1)]
		descend_button.text="Go to Level %d  (+1 hour)" % (floor_number+1)
	else:
		descend_text.text="The way on is blocked. Nothing deeper has been explored yet."
		descend_button.text="Nothing deeper yet"
	descend_button.disabled=not deeper
	descend_panel.show()
	game.stick=Vector2.ZERO
	game.get_tree().paused=true
	game._sync_pc_mouse_mode()
	if deeper:descend_button.grab_focus()

func close_descend()->void:
	if not is_instance_valid(descend_panel):return
	descend_panel.hide()
	game.get_tree().paused=false
	game._sync_pc_mouse_mode()

func descend()->void:
	if transitioning or not EXPEDITION.has_floor(game.dungeon,floor_number+1):return
	transitioning=true
	close_descend()
	_carry_archer()
	# A floor takes an hour; the clock, health and spent resources all carry down.
	game.advance_wait(EXPEDITION.HOURS_PER_FLOOR*3600.0)
	game._persist_world_clock()
	game._persist_rest_state()
	game._save_combat_status()
	EXPEDITION.set_current_floor(floor_number+1,game.dungeon)
	game.get_tree().call_deferred("change_scene_to_file",str(EXPEDITION.DUNGEONS[game.dungeon].scene))

func leave_from_descend()->void:
	close_descend()
	leave_sewer()

func _on_sewer_defeat(_body:CharacterBody3D)->void:
	sewer_left=maxi(0,sewer_left-1)
	_show_sewer_count()

func enter_sewer()->void:
	enter_dungeon("sewer")

func enter_dungeon(dungeon:String)->void:
	if transitioning:return
	# Dying down there puts the character back as they were at the portal.
	STORY.checkpoint(game,self,"before-portal-entry")
	if not STORY.snapshot_entry(game._combat_owner_key()):
		game._show_combat_notice("Portal entry blocked: could not preserve pre-quest character state.")
		return
	transitioning=true
	close_destinations()
	PROGRESSION.start_mission(game._combat_owner_key())
	STORY.remember(ARCHER.HP_KEY,0)
	EXPEDITION.set_current_floor(1,dungeon)
	game.get_tree().paused=false
	game.get_tree().call_deferred("change_scene_to_file",str(EXPEDITION.DUNGEONS[dungeon].scene))

## He goes down to the next level only if he is close by and on his feet.
func _carry_archer()->void:
	var archer:=ARCHER.find(game)
	STORY.remember(ARCHER.HP_KEY,archer.hp if archer!=null and archer.with_player() else 0)

func leave_sewer()->void:
	if transitioning:return
	var archer:=ARCHER.find(game)
	if archer!=null and archer.state in ["rising","follow"]:
		if archer.with_player():
			STORY.mark(ARCHER.SAVED_FLAG)
			STORY.remember(ARCHER.HP_KEY,0)
		elif not archer.get_meta("left_warned",false):
			archer.set_meta("left_warned",true)
			game._show_combat_notice("The archer is not with you yet. Leave again to go without him.")
			return
	transitioning=true
	game._persist_world_clock()
	game._persist_rest_state()
	game._save_combat_status()
	STORY.clear_entry_snapshot()
	_go_home_from_sewer()

func _go_home_from_sewer()->void:
	state["from_sewer"]=true
	save_state()
	game.get_tree().paused=false
	game.get_tree().call_deferred("change_scene_to_file",HUB)

func _finish_sewer_death()->void:
	transitioning=true
	if not STORY.restore_entry(game._combat_owner_key()):
		game._show_combat_notice("Could not restore the portal-entry save.")
		transitioning=false
		return
	load_state()
	state["sewer_death"]=true
	_go_home_from_sewer()

func talk_to_vae()->void:
	var kind:String=STORY.next_vae_dialogue()
	if kind.is_empty():
		ask_vae()
		return
	var event:String="spoke_before_portal" if kind=="guidance" else "first_activation_dialogue_seen"
	if not STORY.mark(event):
		game._show_combat_notice("Could not save Vae's conversation.")
		return
	var scene:CanvasLayer=STORY_SCENE.new()
	scene.configure(STORY.script_for(kind),Callable(),false)
	game.get_tree().root.add_child(scene)
	game.stick=Vector2.ZERO
	print("STORY_VAE_DIALOGUE ",kind)

## Once her story is told, Vae can take the current character back to level 1.
func ask_vae()->void:
	if menu_open() or transitioning or TALK.is_open(game):return
	game.stick=Vector2.ZERO
	var id:String=str(game.player_character.get("origin_id",""))
	var choices:Array=[["Nothing right now."]]
	if not game.hub_party_controller.ROSTER.entry(id).is_empty():
		choices.push_front(["I want to start over from level 1.",_vae_restart.bind(id)])
	TALK.open(game,"Vae","Hello again. If the one you are bound to is not who they should be, I can loosen the thread and let you weave them again.",choices)

func _vae_restart(id:String)->void:
	var box:=game.get_node("TalkBox")
	box.say("Vae","You will make %s again from level 1, then choose again for each level already earned. The experience, items and Essence all stay. Shall I?" % str(game.hub_party_controller.ROSTER.entry(id).name),[
		["Yes, start over.",func():game.hub_party_controller.customize(id,"respec")],
		["No, leave them as they are."]])

func open_board()->void:
	if menu_open():return
	var deepest:int=EXPEDITION.deepest("sewer")
	sewer_depth.text="Deepest level reached: %d" % deepest if deepest>1 else "Not yet explored"
	var forest_deepest:int=EXPEDITION.deepest("forest")
	forest_depth.text="Deepest level reached: %d" % forest_deepest if forest_deepest>1 else "Not yet explored"
	var graveyard_deepest:int=EXPEDITION.deepest("graveyard")
	graveyard_depth.text="Deepest level reached: %d" % graveyard_deepest if graveyard_deepest>1 else "Not yet explored"
	panel.show()
	game.stick=Vector2.ZERO
	game.get_tree().paused=true
	game._sync_pc_mouse_mode()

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
	PROGRESSION.start_mission(game._combat_owner_key())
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
	if game.sewer_mode:
		if not transitioning and return_left<0.0:
			return_left=3.0
			game.auto_attack_enabled=false
		return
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
	if game.sewer_mode and game.player_hp<=0:on_player_death()
	if game.bounty_area_mode and not game.sewer_mode and str(state.get("status",""))=="active" and game.player_hp<=0:
		on_player_death()
	if transitioning or menu_open() or game.get_tree().paused:
		hint.hide()
		return
	if return_left>=0.0 and game.sewer_mode:
		return_left=maxf(0.0,return_left-delta)
		objective.text="Defeated - returning to the hub in %d" % ceili(return_left)
		if return_left==0.0:
			return_left=-1.0
			_finish_sewer_death()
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
	if target=="archer":hint.text=("E - " if game.pc_mode else "")+ARCHER.find(game).prompt()
	elif target=="vae":hint.text="E - Speak with Vae" if game.pc_mode else "Speak with Vae"
	elif target=="sewer_exit":hint.text="E - Return to the Hub" if game.pc_mode else "Return to the Hub"
	elif target=="sewer_descend":
		var way:String="The Cave" if game.dungeon in ["forest","graveyard"] else "The Drain"
		hint.text=("E - "+way) if game.pc_mode else way
	elif target=="pedestal":hint.text="E - Portal Pedestal" if game.pc_mode else "Portal Pedestal"
	else:hint.text="E · Bounty Board" if game.pc_mode else "Bounty Board"

func _unhandled_key_input(event:InputEvent)->void:
	if menu_open() and event is InputEventKey and event.pressed and event.keycode==KEY_ESCAPE:
		if is_instance_valid(descend_panel) and descend_panel.visible:close_descend()
		elif is_instance_valid(destinations_panel) and destinations_panel.visible:close_destinations()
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
	shade.color=Color(0,0,0,0.68)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	panel.add_child(shade)
	# One wide card that fills most of the screen: postings on the left, the
	# chosen posting's details on the right.
	var card=PanelContainer.new()
	card.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	card.anchor_left=0.06
	card.anchor_right=0.94
	card.anchor_top=0.07
	card.anchor_bottom=0.93
	card.offset_left=0.0
	card.offset_right=0.0
	card.offset_top=0.0
	card.offset_bottom=0.0
	card.add_theme_stylebox_override("panel",style())
	panel.add_child(card)
	var column=VBoxContainer.new()
	column.add_theme_constant_override("separation",12)
	card.add_child(column)
	var title=Label.new()
	title.text="Bounty Board"
	title.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	FANTASY.label(title,30,"title")
	column.add_child(title)
	column.add_child(HSeparator.new())
	var body=HBoxContainer.new()
	body.size_flags_vertical=Control.SIZE_EXPAND_FILL
	body.add_theme_constant_override("separation",22)
	column.add_child(body)
	var list=VBoxContainer.new()
	list.custom_minimum_size.x=250
	list.add_theme_constant_override("separation",10)
	body.add_child(list)
	var list_title=Label.new()
	list_title.text="POSTINGS"
	FANTASY.label(list_title,18)
	list.add_child(list_title)
	body.add_child(VSeparator.new())
	var detail=Control.new()
	detail.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	detail.size_flags_vertical=Control.SIZE_EXPAND_FILL
	body.add_child(detail)
	var group=ButtonGroup.new()
	posting_buttons.clear()
	posting_pages.clear()
	for entry in [["The Forest","Section  \u00b7  10 levels  \u00b7  Easy"],["The Old Sewers","Section  \u00b7  10 levels  \u00b7  Medium"],["The Graveyard","Section  \u00b7  10 levels  \u00b7  Medium"]]:
		var pick=Button.new()
		pick.toggle_mode=true
		pick.button_group=group
		pick.text=entry[0]+"\n"+entry[1]
		pick.alignment=HORIZONTAL_ALIGNMENT_LEFT
		pick.custom_minimum_size.y=64
		FANTASY.button(pick,20)
		# The chosen posting gets the gold frame; the others stay quiet.
		var quiet:=style()
		quiet.border_color=Color(0.35,0.3,0.22,0.6)
		pick.add_theme_stylebox_override("normal",quiet)
		for state in ["pressed","hover","hover_pressed","focus"]:
			pick.add_theme_stylebox_override(state,style())
		pick.pressed.connect(_pick_posting.bind(posting_buttons.size()))
		list.add_child(pick)
		posting_buttons.append(pick)
	posting_buttons[0].button_pressed=true
	# The Forest.
	var forest_page:=_posting_page(detail,"The Forest")
	forest_depth=forest_page.status
	_page_text(forest_page.box,"Goblins have crept out of the deep woods and made camps among the cliffs, ruins and streams. Clear them out.")
	var forest_levels_title=Label.new()
	forest_levels_title.text="LEVELS"
	FANTASY.label(forest_levels_title,18)
	forest_page.box.add_child(forest_levels_title)
	for n in EXPEDITION.floor_count("forest"):
		var forest_info:Dictionary=EXPEDITION.DUNGEONS.forest.floors[n]
		_page_text(forest_page.box,"Level %d  \u00b7  %s" % [n+1,forest_info.name])
	_page_text(forest_page.box,"Levels %d\u2013%d  \u00b7  Unexplored" % [EXPEDITION.floor_count("forest")+1,EXPEDITION.total_floors("forest")])
	_page_text(forest_page.box,"Each level you go down takes an hour. Your level and experience come with you. If you fall, the portal returns you to the hub as you were when you went in.")
	var forest_button=Button.new()
	forest_button.name="BoardForest"
	forest_button.text="Open the Portal to the Forest"
	forest_button.custom_minimum_size.y=48
	FANTASY.button(forest_button,22,true)
	forest_button.add_theme_stylebox_override("normal",style())
	forest_button.pressed.connect(choose_forest)
	forest_page.box.add_child(forest_button)
	posting_pages.append(forest_page.root)
	# The Old Sewers.
	var sewer_page:=_posting_page(detail,"The Old Sewers")
	sewer_depth=sewer_page.status
	_page_text(sewer_page.box,"Kobolds have taken the tunnels beneath the town, and something bigger leads them.")
	var floors_title=Label.new()
	floors_title.text="LEVELS"
	FANTASY.label(floors_title,18)
	sewer_page.box.add_child(floors_title)
	for n in EXPEDITION.floor_count("sewer"):
		var info:Dictionary=EXPEDITION.DUNGEONS.sewer.floors[n]
		var line:String="Level %d  \u00b7  %s" % [n+1,info.name]
		if str(info.boss)!="":line+="  \u00b7  Boss: "+str(info.boss)
		_page_text(sewer_page.box,line)
	_page_text(sewer_page.box,"Levels %d\u2013%d  \u00b7  Unexplored" % [EXPEDITION.floor_count("sewer")+1,EXPEDITION.total_floors("sewer")])
	_page_text(sewer_page.box,"Each level you go down takes an hour. Your level and experience come with you. If you fall, the portal returns you to the hub as you were when you went in.")
	var sewer_button=Button.new()
	sewer_button.name="BoardOldSewers"
	sewer_button.text="Open the Portal to the Sewers"
	sewer_button.custom_minimum_size.y=48
	FANTASY.button(sewer_button,22,true)
	sewer_button.add_theme_stylebox_override("normal",style())
	sewer_button.pressed.connect(choose_sewer)
	sewer_page.box.add_child(sewer_button)
	posting_pages.append(sewer_page.root)
	sewer_page.root.hide()
	# The Graveyard.
	var graveyard_page:=_posting_page(detail,"The Graveyard")
	graveyard_depth=graveyard_page.status
	_page_text(graveyard_page.box,"The dead of an old churchyard have risen with bows in their hands. Walk the walled grounds and put them down.")
	var graveyard_title=Label.new()
	graveyard_title.text="LEVELS"
	FANTASY.label(graveyard_title,18)
	graveyard_page.box.add_child(graveyard_title)
	for n in EXPEDITION.floor_count("graveyard"):
		var graveyard_info:Dictionary=EXPEDITION.DUNGEONS.graveyard.floors[n]
		_page_text(graveyard_page.box,"Level %d  \u00b7  %s" % [n+1,graveyard_info.name])
	_page_text(graveyard_page.box,"Levels %d\u2013%d  \u00b7  Unexplored" % [EXPEDITION.floor_count("graveyard")+1,EXPEDITION.total_floors("graveyard")])
	_page_text(graveyard_page.box,"Each level you go down takes an hour. Your level and experience come with you. If you fall, the portal returns you to the hub as you were when you went in.")
	var graveyard_button=Button.new()
	graveyard_button.name="BoardGraveyard"
	graveyard_button.text="Open the Portal to the Graveyard"
	graveyard_button.custom_minimum_size.y=48
	FANTASY.button(graveyard_button,22,true)
	graveyard_button.add_theme_stylebox_override("normal",style())
	graveyard_button.pressed.connect(choose_graveyard)
	graveyard_page.box.add_child(graveyard_button)
	posting_pages.append(graveyard_page.root)
	graveyard_page.root.hide()
	var close=Button.new()
	close.text="Close"
	FANTASY.button(close,20)
	close.pressed.connect(close_board)
	column.add_child(close)
	panel.hide()
	_build_descend()
	_build_portal_destinations()

func _pick_posting(index:int)->void:
	for i in posting_pages.size():(posting_pages[i] as Control).visible=i==index

## One posting's page: a heading, a status line and a column for the rest.
func _posting_page(parent:Control,heading:String)->Dictionary:
	var scroll:=ScrollContainer.new()
	scroll.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	scroll.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED
	parent.add_child(scroll)
	var box:=VBoxContainer.new()
	box.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	box.add_theme_constant_override("separation",12)
	scroll.add_child(box)
	var name_label:=Label.new()
	name_label.text=heading
	FANTASY.label(name_label,26,"heading")
	box.add_child(name_label)
	var status:=Label.new()
	FANTASY.label(status,18)
	box.add_child(status)
	return {"root":scroll,"box":box,"status":status}

func _page_text(box:Control,text:String)->void:
	var label:=Label.new()
	label.text=text
	label.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	label.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	FANTASY.label(label,20)
	label.clip_text=false
	box.add_child(label)

func _build_descend()->void:
	descend_panel=Control.new()
	descend_panel.name="SewerDescend"
	descend_panel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	overlay.add_child(descend_panel)
	var shade:=ColorRect.new()
	shade.color=Color(0.0,0.025,0.04,0.78)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	descend_panel.add_child(shade)
	var center:=CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	descend_panel.add_child(center)
	var card:=PanelContainer.new()
	card.custom_minimum_size=Vector2(560.0,0.0)
	card.add_theme_stylebox_override("panel",style())
	center.add_child(card)
	var stack:=VBoxContainer.new()
	stack.add_theme_constant_override("separation",16)
	card.add_child(stack)
	descend_title=Label.new()
	FANTASY.label(descend_title,25,"title")
	stack.add_child(descend_title)
	descend_text=Label.new()
	descend_text.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	FANTASY.label(descend_text,19)
	descend_text.clip_text=false
	stack.add_child(descend_text)
	descend_button=Button.new()
	descend_button.name="DescendFloor"
	descend_button.custom_minimum_size.y=50
	FANTASY.button(descend_button,20,true)
	descend_button.pressed.connect(descend)
	stack.add_child(descend_button)
	var home:=Button.new()
	home.name="DescendReturnHub"
	home.text="Return to the Hub"
	home.custom_minimum_size.y=46
	FANTASY.button(home,18)
	home.pressed.connect(leave_from_descend)
	stack.add_child(home)
	var stay:=Button.new()
	stay.name="DescendStay"
	stay.text="Stay on this floor"
	FANTASY.button(stay,18)
	stay.pressed.connect(close_descend)
	stack.add_child(stay)
	descend_panel.hide()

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
	# The Forest and the Old Sewers are chosen on the Bounty Board; the old three-goblin bounty is retired.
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
