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
	# The pedestal no longer offers a goblin bounty; the sections are chosen on the board.
	hub.player.global_position=hub.hub_scenery.portal_pedestal.global_position+Vector3(0,0,1.2)
	press_e(hub)
	check(current_scene==hub and q.menu_open() and paused,"pedestal opens destination picker")
	check(q.destinations_panel.find_child("PortalGoblinBounty",true,false)==null,"the pedestal no longer lists a goblin bounty")
	q.close_destinations()
	check(not q.menu_open() and not paused,"destination cancel restores movement")
	hub.player.global_position=hub.hub_scenery.get_node("BountyBoardCartographersShrine").to_global(Vector3(0,0,1.45))
	press_e(hub)
	check(q.menu_open() and paused,"E opens paused board")
	check(q.posting_buttons.size()==3 and q.posting_buttons[0].text.begins_with("The Forest") and q.posting_buttons[1].text.begins_with("The Old Sewers") and q.posting_buttons[2].text.begins_with("The Graveyard"),"board offers the Forest, the Old Sewers and the Graveyard")
	check(q.panel.find_child("BoardForest",true,false)!=null,"the Forest posting has its portal button")
	await capture("board-menu")
	hub.player_hp=7
	hub.REST.spend_resource(hub.rest_state,hub.SHIFTER_MONK.SHIFT_RESOURCE)
	hub._save_combat_status()
	hub._persist_rest_state()
	q.panel.find_child("BoardForest",true,false).pressed.emit()
	check(hub.hub_scenery.portal_active and not paused and current_scene==hub and q.portal_destination=="forest",
		"choosing the Forest lights the portal without travelling")
	var gate:Node3D=hub.hub_scenery.get_node("ArcanePortalNearVaelith")
	hub.player.global_position=gate.to_global(Vector3(0,0.6,1.4))
	q._process(0.016)
	hub.player.global_position=gate.to_global(Vector3(0,0.6,0.4))
	q._process(0.016)
	check(current_scene==hub and not q.transitioning,"standing on the platform does not travel")
	hub.player.global_position=gate.to_global(Vector3(0,0.6,-0.5))
	q._process(0.016)
	check(q.transitioning,"walking through the ring enters the Forest")
	var area=await wait_world("res://forest_area.tscn")
	if area==null:quit(1);return
	area.enemies.set_physics_process(false)
	area.set_physics_process(false)
	q=area.quest_controller
	check(area.player_hp==7 and area.rest_state.resources[area.SHIFTER_MONK.SHIFT_RESOURCE].remaining==0,"HP and spent class resource carry into the Forest")
	check(area.enemies.mobs.size()==8,"eight goblins live in the Forest, got %d" % area.enemies.mobs.size())
	for a in area.enemies.mobs:
		check(a.hp==7 and a.stats.ac==15 and a.stats.attack_bonus==4 and a.stats.damage_sides==6 and a.stats.damage_bonus==2,"standard goblin stat spread")
	var first:CharacterBody3D=area.enemies.mobs[0].body
	defeat_normally(area,first)
	check(q.sewer_left==7,"a defeated goblin is counted once")
	# The tent leads back to the hub; nothing is carried but the character.
	area.player.global_position=q._way_out_point()
	check(q.nearby()=="sewer_exit","the tent is the way out")
	q.leave_sewer()
	hub=await wait_world("res://world_hub.tscn")
	if hub==null:quit(1);return
	check(hub.player_hp==7 and hub.rest_state.resources[hub.SHIFTER_MONK.SHIFT_RESOURCE].remaining==0,"return does not heal or recharge")
	await capture("returned-hub")
	print("GOBLIN_BOUNTY_FLOW_RESULT failures=",failures)
	quit(0 if failures.is_empty() else 1)
