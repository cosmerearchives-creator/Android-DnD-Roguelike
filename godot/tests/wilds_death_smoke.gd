extends SceneTree
## Falling in the Eclipsed Wilds brings the character home alive, by itself or through the
## Return button, and a hero saved at 0 hit points is put back on their feet in town.
const SHIFTER=preload("res://predefined_shifter.gd")
const HUB:="res://world_hub.tscn"
const WILDS:="res://procedural_expedition.tscn"
var failures:=0

func check(ok:bool,label:String)->void:
	print(("PASS " if ok else "DEATH_FAIL ")+label)
	if not ok:failures+=1

func _initialize()->void:call_deferred("_run")

func _scene(path:String)->Node3D:
	for i in 3600:
		await process_frame
		if current_scene!=null and current_scene.scene_file_path==path and current_scene.get("_gameplay_started_once")==true:
			return current_scene
	return null

## Waits while keeping the window's loss of focus from pausing the game.
func _home()->Node3D:
	for i in 3600:
		await process_frame
		if current_scene==null:continue
		if current_scene.scene_file_path==HUB and current_scene.get("_gameplay_started_once")==true:return current_scene
		current_scene.set("_gameplay_active",true)
	return null

func _to_wilds(hub:Node3D)->Node3D:
	for i in 60:await process_frame
	hub.quest_controller.enter_generated_world()
	return await _scene(WILDS)

func _run()->void:
	root.set_disable_input(true)
	var hero=ConfigFile.new()
	SHIFTER.write(hero)
	hero.set_value("hero","generation","death-test")
	hero.save("user://hero.cfg")
	change_scene_to_file(HUB)
	var hub:=await _scene(HUB)
	check(hub!=null,"the hub loads")
	if hub==null:quit(1);return
	var full:int=hub.player_hp
	# Go in hurt, so that the health that comes back is the health taken in.
	hub.player_hp=full-3
	var w:=await _to_wilds(hub)
	check(w!=null,"the Wilds load")
	if w==null:quit(1);return
	check(w.player_hp==full-3,"health is carried in (%d)" % w.player_hp)
	w._on_enemy_attack("Axe Ogre",true,999,"Greataxe")
	check(w.player_hp==0,"an ogre can drop the hero")
	hub=await _home()
	check(hub!=null,"death alone brings the hero home")
	if hub==null:quit(1);return
	check(hub.player_hp==full-3,"with the health they went in with (%d of %d)" % [hub.player_hp,full])
	# The Return button, pressed while down.
	w=await _to_wilds(hub)
	w._on_enemy_attack("Axe Ogre",true,999,"Greataxe")
	w.expedition_controller.return_to_hub()
	hub=await _home()
	check(hub!=null and hub.player_hp==full-3,"Return while down does not bring 0 health home (%s)" % (hub.player_hp if hub!=null else "none"))
	if hub==null:quit(1);return
	# A hero already saved at 0, as happened before this fix.
	for i in 60:await process_frame
	hub.player_hp=0
	hub._save_combat_status()
	change_scene_to_file(WILDS)
	await _scene(WILDS)
	current_scene.player_hp=0
	current_scene._save_combat_status()
	change_scene_to_file(HUB)
	hub=await _home()
	check(hub!=null and hub.player_hp>0,"a hero saved at 0 health stands up in town (%s)" % (hub.player_hp if hub!=null else "none"))
	if hub!=null:
		var before:Vector3=hub.player.global_position
		hub.pc_mode=false
		hub.stick=Vector2(0,-1)
		for i in 60:
			await physics_frame
			hub._gameplay_active=true
		check(hub.player.global_position.distance_to(before)>0.3,"and can walk")
	# Health that drops to 0 after the town has loaded is put right as well.
	if hub!=null:
		hub.player_hp=0
		for i in 120:
			await process_frame
			paused=false
		check(hub.player_hp>0,"nobody is left at 0 health in town (%d)" % hub.player_hp)
	print("DEATH_SMOKE ","OK" if failures==0 else "FAILED %d" % failures)
	quit(failures)
