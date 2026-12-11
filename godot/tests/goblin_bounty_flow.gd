extends SceneTree
const SHIFTER=preload("res://predefined_shifter.gd")
const FANTASY=preload("res://creator_ui/creator_fantasy_theme.gd")
const STORY=preload("res://story_progress.gd")
var failures:Array[String]=[]
func _initialize()->void:call_deferred("run")
func check(ok:bool,why:String)->void:
	if not ok:failures.append(why);printerr("BOUNTY_CHECK_FAIL ",why)
func wait_world(path:String)->Node3D:
	for i in 180:
		await process_frame
		var w=current_scene
		if w!=null and w.scene_file_path==path and w.quest_controller!=null and w._gameplay_started_once:return w
	check(false,"scene ready "+path)
	return null
func press_e(w:Node3D)->void:
	var key=InputEventKey.new()
	key.keycode=KEY_E
	key.pressed=true
	w._unhandled_key(key)
func defeat_normally(w:Node3D,target:CharacterBody3D)->void:
	w.player.global_position=target.global_position+Vector3(0,0,1.1)
	w.locked_target=target
	var attempts:int=0
	while w.enemies.target_is_alive(target) and attempts<20:
		w._advance_combat_status(6.0)
		w._execute_action_direct("Unarmed Strike")
		attempts+=1
	check(not w.enemies.target_is_alive(target),"normal player attacks can defeat bounty goblin")
	print("BOUNTY_NORMAL_ATTACKS attempts=",attempts)
func capture(name:String)->void:
	if DisplayServer.get_name()=="headless":return
	await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png((OS.get_environment("FOH_BOUNTY_QA") if OS.get_environment("FOH_BOUNTY_QA")!="" else "user://")+"/"+name+".png")
func run()->void:
	var hero=ConfigFile.new()
	SHIFTER.write(hero)
	hero.set_value("hero","generation","bounty-baseline-test")
	hero.save("user://hero.cfg")
	change_scene_to_file("res://world_hub.tscn")
	var hub=await wait_world("res://world_hub.tscn")
	if hub==null:quit(1);return
	var q=hub.quest_controller
	check(not hub.hub_scenery.portal_active,"portal initially off")
	hub.player.global_position=hub.hub_scenery.portal_pedestal.global_position+Vector3(0,0,1.2)
	press_e(hub)
	check(current_scene==hub and q.menu_open() and paused and q.destination_bounty_button.disabled,
		"pedestal opens destination picker but cannot start an unaccepted bounty")
	q.close_destinations()
	check(not q.menu_open() and not paused,"destination cancel restores movement")
	hub.player.global_position=hub.hub_scenery.get_node("BountyBoardCartographersShrine").to_global(Vector3(0,0,1.45))
	press_e(hub)
	check(q.menu_open() and paused,"E opens paused board")
	check(q.accept_button.get_theme_font("font")==FANTASY.LABEL_FONT,"creator theme font reused")
	await capture("board-menu")
	q.close_board()
	check(not paused and not q.menu_open(),"board cancel restores controls")
	press_e(hub)
	q.accept_button.pressed.emit()
	check(not hub.hub_scenery.portal_active and q.state.status=="accepted" and current_scene==hub,"accept leaves portal dark until the pedestal")
	check(not q.menu_open() and not paused,"accept closes modal")
	var selected:Array=q.state.variants.duplicate()
	check(selected.size()==3 and selected.all(func(v):return v in [0,1]),"three random authorized variants")
	hub.player_hp=7
	hub.REST.spend_resource(hub.rest_state,hub.SHIFTER_MONK.SHIFT_RESOURCE)
	hub._save_combat_status()
	hub._persist_rest_state()
	reload_current_scene()
	hub=await wait_world("res://world_hub.tscn")
	if hub==null:quit(1);return
	q=hub.quest_controller
	check(q.state.status=="accepted" and q.state.variants==selected,"acceptance and random selection survive reload")
	hub.player.global_position=hub.hub_scenery.get_node("BountyBoardCartographersShrine").to_global(Vector3(0,0,1.45))
	press_e(hub)
	check(q.accept_button.disabled,"duplicate acceptance disabled")
	q.close_board()
	hub.player.global_position=hub.hub_scenery.portal_pedestal.global_position+Vector3(0,0,1.2)
	press_e(hub)
	check(q.menu_open() and paused and not q.destination_bounty_button.disabled,
		"accepted bounty appears as an enabled portal destination")
	q.destination_bounty_button.pressed.emit()
	check(hub.hub_scenery.portal_active and not paused and current_scene==hub and q.portal_destination=="bounty",
		"choosing the bounty lights the portal without travelling")
	var gate:Node3D=hub.hub_scenery.get_node("ArcanePortalNearVaelith")
	hub.player.global_position=gate.to_global(Vector3(0,0.6,1.4))
	q._process(0.016)
	hub.player.global_position=gate.to_global(Vector3(0,0.6,0.4))
	q._process(0.016)
	check(current_scene==hub and not q.transitioning,"standing on the platform does not travel")
	hub.player.global_position=gate.to_global(Vector3(0,0.6,-0.5))
	q._process(0.016)
	check(q.transitioning,"walking through the ring starts the bounty")
	var area=await wait_world("res://goblin_bounty_area.tscn")
	if area==null:quit(1);return
	area.enemies.set_physics_process(false)
	area.set_physics_process(false)
	q=area.quest_controller
	check(area.player_hp==7 and area.rest_state.resources[area.SHIFTER_MONK.SHIFT_RESOURCE].remaining==0,"HP and spent class resource carry into quest")
	check(area.enemies.mobs.size()==3 and area.enemies.encounter_only,"exactly three quest enemies")
	for a in area.enemies.mobs:
		check(a.hp==7 and a.stats.ac==15 and a.stats.attack_bonus==4 and a.stats.damage_sides==6 and a.stats.damage_bonus==2,"standard goblin stat spread")
		for b in area.enemies.mobs:
			if a!=b:check(a.body.position.distance_to(b.body.position)>24.0,"enemies widely separated")
	# A distant attack provokes only the selected guard, with no damage fixture.
	var pulled:Dictionary=area.enemies.mobs[0]
	area.enemies.damage_target(pulled.body,{"automatic_hit":true,"shared_damage":0,"attack_type":"slashing"})
	area.enemies._physics_process(0.016)
	check(pulled.awareness=="detected" and pulled.body.velocity.length()>0.0,"ranged pull engages the struck guard")
	check(area.enemies.mobs[1].awareness=="unaware" and area.enemies.mobs[2].awareness=="unaware","ranged pull does not summon other guards")
	pulled.provoked=false
	pulled.awareness="unaware"
	pulled.body.position=q.POSITIONS[0]
	pulled.body.velocity=Vector3.ZERO
	area.player.global_position=Vector3(-13,0,-7)
	area.enemies._physics_process(0.016)
	check(area.enemies.mobs[0].awareness=="detected","nearest goblin engages")
	check(area.enemies.mobs[1].awareness=="unaware" and area.enemies.mobs[2].awareness=="unaware","distant goblins remain separate")
	var mob:Dictionary=area.enemies.mobs[0]
	area.enemies._set_anim(mob,"attack")
	await create_timer(0.7).timeout
	var progress:float=mob.animator.current_animation_position
	area.enemies._physics_process(0.016)
	check(mob.animator.current_animation=="Triple_Combo_Attack" and mob.animator.current_animation_position>=progress,"source attack is not interrupted by locomotion")
	print("BOUNTY_ATTACK_PROGRESS ",progress)
	var cam=Camera3D.new()
	area.add_child(cam)
	cam.position=Vector3(29,30,30)
	cam.look_at(Vector3.ZERO)
	cam.current=true
	await capture("combat-area")
	var first:CharacterBody3D=mob.body
	defeat_normally(area,first)
	q.on_defeated(first)
	check(q.state.defeated.size()==1 and q.return_left<0.0,"single kill counts once without return")
	reload_current_scene()
	area=await wait_world("res://goblin_bounty_area.tscn")
	if area==null:quit(1);return
	area.enemies.set_physics_process(false)
	area.set_physics_process(false)
	q=area.quest_controller
	check(q.state.defeated.size()==1 and area.enemies.mobs.size()==2 and q.state.variants==selected,"partial progress persists without respawning defeated goblin")
	area.enemies._physics_process(5.0)
	check(area.enemies.mobs.size()==2,"no replacement spawns during quest")
	for remaining in area.enemies.mobs.duplicate():
		defeat_normally(area,remaining.body)
	check(q.state.defeated.size()==3 and q.return_left==3.0,"third kill starts three-second timer")
	await create_timer(2.7).timeout
	check(current_scene==area,"return waits at least 2.7 seconds")
	await create_timer(0.6).timeout
	if current_scene==area and paused:
		var cinematic:CanvasLayer=root.get_child(root.get_child_count()-1)
		check(cinematic.has_method("_advance") and cinematic.dialogue==STORY.script_for("success"),"first success triggers the approved Vae cinematic")
		if cinematic.has_method("_advance"):
			for line in cinematic.dialogue:cinematic._advance()
	hub=await wait_world("res://world_hub.tscn")
	if hub==null:quit(1);return
	check(not hub.hub_scenery.portal_active and hub.quest_controller.state.status=="available","returned hub portal off")
	check(hub.player.global_position.distance_to(load("res://hub_layout.gd").place("Portal").orthonormalized()*Vector3(0,0,5.4))<0.6,"land at portal")
	check(hub.player_hp==7 and hub.rest_state.resources[hub.SHIFTER_MONK.SHIFT_RESOURCE].remaining==0,"return does not heal or recharge")
	await capture("returned-hub")
	print("GOBLIN_BOUNTY_FLOW_RESULT failures=",failures)
	quit(0 if failures.is_empty() else 1)
