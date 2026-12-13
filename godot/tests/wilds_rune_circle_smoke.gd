extends SceneTree
## Wilds random events: the rarity roll, the rune circle, its chest, and drinking a potion.
## Run with APPDATA isolated.
const SHIFTER=preload("res://predefined_shifter.gd")
const WILDS=preload("res://wilds_encounters.gd")
const POTIONS=preload("res://healing_potions.gd")
const DATA=preload("res://procedural_expedition_data.gd")
const STORY=preload("res://story_progress.gd")
const MAP=preload("res://wilds_map.gd")
var failures:Array[String]=[]
func _initialize()->void:call_deferred("run")
func check(ok:bool,why:String)->void:
	print(("PASS " if ok else "RUNE_FAIL ")+why)
	if not ok:failures.append(why)
func shot(name:String)->void:
	if DisplayServer.get_name()=="headless" or OS.get_environment("CHOICE_SHOTS")=="":return
	for i in 30:await process_frame
	root.get_texture().get_image().save_png(OS.get_environment("CHOICE_SHOTS")+"/"+name+".png")
func find_event(w:Node)->Node3D:
	for child in w.get_children():
		if child.name.begins_with("WildsEncounter"):return child
	return null
func look_at_event(w:Node3D,event:Node3D)->void:
	var at:=event.global_position+Vector3(1.9,0,1.6)
	w.player.global_position=Vector3(at.x,DATA.height_at(at.x,at.z)+0.3,at.z)
	w.player.velocity=Vector3.ZERO
	w.camera_yaw=atan2(at.x-event.global_position.x,at.z-event.global_position.z)+0.45
	w.camera_pitch=deg_to_rad(28.0)
	for i in 20:await physics_frame
	w.player_camera.update_camera()
func map_checks(w:Node3D,event:Node3D)->void:
	var map=w.get_node_or_null("WildsMap")
	check(map!=null and map.mini.visible,"there is a minimap")
	var events:=0
	var creatures:=0
	for marker in map.markers:
		if marker.kind=="event":events+=1
		else:creatures+=1
	check(events==3 and creatures==2,"markers for 3 events and 2 ogres")
	check(map.symbol(map.markers[0])=="?" and map.symbol(map.markers[3])=="creature","unsolved events are a question mark")
	check(not map.markers[1].found and float(map.markers[1].range)==MAP.SPOT_M,"far events are not spotted without Investigation")
	# Investigation reaches much further when the check succeeds.
	var was:Dictionary=w.player_character.duplicate(true)
	w.player_character["class_skills"]=["Investigation"]
	check("Investigation" in w.CHAR_PROFILE.skills_for(w.player_character),"test hero with Investigation")
	var rng:=RandomNumberGenerator.new()
	var far:=0
	var before:int=map.markers.size()
	for i in 100:map._add(Vector2(900,900),"event","rune_circle",rng)
	while map.markers.size()>before:
		if float(map.markers.pop_back().range)==MAP.INVESTIGATE_M:far+=1
	check(far>20 and far<80,"Investigation spots from further some of the time: %d in 100" % far)
	w.player_character=was
	for marker in map.markers:marker.found=true
	for i in 120:await process_frame
	await shot("map_mini")
	map.open_full()
	await process_frame
	check(paused and map.full!=null,"the full map opens")
	await shot("map_full")
	map.close_full()
	await process_frame
	check(not paused and map.full==null,"and closes")

func shrine_checks(w:Node3D,original:Dictionary)->void:
	var shrine:=Node3D.new()
	shrine.set_script(load("res://encounter_shrine.gd"))
	shrine.name="WildsEncounter9"
	shrine.set_meta("event","corrupted_shrine")
	var at:Vector3=WILDS.spot(RandomNumberGenerator.new(),false,w.procedural_expedition)
	shrine.position=at
	w.add_child(shrine)
	shrine.setup(w)
	var map=w.get_node("WildsMap")
	map._add(Vector2(at.x,at.z),"event","corrupted_shrine",RandomNumberGenerator.new())
	var marker:Dictionary=map.markers.back()
	await look_at_event(w,shrine)
	w.player_character["background"]="Unselected"
	w.player_character["class_skills"]=["Insight"]
	check("Religion" not in w.CHAR_PROFILE.skills_for(w.player_character),"test hero without Religion")
	# Insight: about one time in twenty.
	var learned:=0
	for i in 600:
		STORY.mark(MAP.known_key("corrupted_shrine"),false)
		map._insight("corrupted_shrine")
		if MAP.requirement_known("corrupted_shrine"):learned+=1
	check(learned>10 and learned<60,"Insight works it out about one time in twenty: %d in 600" % learned)
	STORY.mark(MAP.known_key("corrupted_shrine"))
	marker.found=true
	map.refresh()
	check(map.symbol(marker)=="?" and map.hint_for(marker)=="Religion","known but unsolved: a ? with the skill under it")
	check(shrine.interact(),"the shrine answers")
	var box=w.get_node("TalkBox")
	var first:=box.answers.get_child(0) as Button
	check("needs the Religion skill" in first.text and first.disabled,"once known, the skill is named")
	box.pick(1)
	await process_frame
	await shot("shrine_foul")
	w.player_character=original.duplicate(true)
	w.player_character["class_skills"]=["Religion"]
	w.rest_recovery.register_rest_resource("test_short",1,"short")
	w.spend_rest_resource("test_short")
	check(int(w.rest_state.resources.test_short.remaining)==0,"a short rest ability is spent first")
	var clock:float=w.world_clock.elapsed
	shrine.interact()
	box=w.get_node("TalkBox")
	box.pick(0)
	box.pick(0)
	for i in 5:await process_frame
	check(shrine.state=="done" and map.symbol(marker)=="shrine","cleansed, and it has its symbol")
	check(w.rest_recovery._rest_popup.visible and w.rest_recovery._short_rest_in_progress,"a short rest is given")
	check(w.world_clock.elapsed-clock<60.0,"no hour passes: %.0f s" % (w.world_clock.elapsed-clock))
	check(int(w.rest_state.resources.test_short.remaining)==1,"short rest recovery: the ability is back")
	await shot("shrine_clean")
	w.rest_recovery._rest_popup.hide()
	w.player_character=original.duplicate(true)

func run()->void:
	root.set_disable_input(true)
	root.size=Vector2i(1280,720)
	var rng:=RandomNumberGenerator.new()
	rng.seed=7
	STORY.mark(MAP.saved_key("rune_circle"),false)
	for i in 300:
		var at:Vector3=WILDS.spot(rng)
		var flat:=Vector2(at.x,at.z)
		if flat.length()>35.0 or flat.distance_to(WILDS.LANDING)<14.0 or DATA.is_water(at.x,at.z):
			check(false,"bad spot %s" % at)
			break
	var rolled:={}
	for i in 2000:
		var id:String=WILDS.roll(rng).id
		rolled[id]=int(rolled.get(id,0))+1
	check(rolled.size()==9 and int(rolled.corrupted_shrine)>80 and int(rolled.corrupted_shrine)<300,"seven common events share the rolls and the shrine is rare: %s" % rolled)
	Engine.set_meta("wilds_only",["rune_circle"])
	for id in ["rune_circle","corrupted_shrine"]:
		STORY.mark(MAP.known_key(id),false)
		STORY.mark(MAP.saved_key(id),false)
	var counts:={}
	for i in 400:
		var found:=POTIONS.roll_chest(rng)
		var total:=0
		for id in found:
			total+=int(found[id])
			counts[id]=int(counts.get(id,0))+int(found[id])
		if total<2 or total>4:check(false,"chest holds 2 to 4, got %d" % total)
	check(int(counts.get("potion_healing",0))>int(counts.get("potion_greater_healing",0)),"ordinary potions are the usual find: %s" % counts)
	var hero=ConfigFile.new()
	SHIFTER.write(hero)
	hero.set_value("hero","generation","rune-test")
	hero.save("user://hero.cfg")
	change_scene_to_file("res://procedural_expedition.tscn")
	var w:Node3D=null
	for i in 3600:
		await process_frame
		if current_scene!=null and current_scene.get("_gameplay_started_once")==true:
			w=current_scene
			break
	check(w!=null,"the Wilds load")
	if w==null:quit(1);return
	for i in 10:await process_frame
	var event:=find_event(w)
	check(event!=null,"an event is in the world")
	if event==null:quit(1);return
	var bag=w.INVENTORY.new()
	for row in POTIONS.CHEST_ODDS:
		while bag.count_of(row[0])>0:bag.remove_item(row[0])
	await map_checks(w,event)
	await look_at_event(w,event)
	check(event.can_use() and event.hint.visible,"the circle offers to be studied")
	await shot("rune_circle")
	# Without Arcana the rune cannot be read.
	var original:Dictionary=w.player_character.duplicate(true)
	w.player_character["background"]="Unselected"
	w.player_character["class_skills"]=["Insight","Religion"]
	check("Arcana" not in w.CHAR_PROFILE.skills_for(w.player_character),"test hero without Arcana")
	check(w.expedition_controller.interact(),"E reaches the circle")
	var box=w.get_node("TalkBox")
	check(paused and (box.answers.get_child(0) as Button).disabled,"reading needs Arcana")
	check("Arcana" not in (box.answers.get_child(0) as Button).text,"and does not give away which skill")
	box.pick(1)
	await process_frame
	w.player_character["class_skills"]=["Arcana","Investigation"]
	w.expedition_controller.interact()
	box=w.get_node("TalkBox")
	check(not (box.answers.get_child(0) as Button).disabled,"Arcana can read it")
	box.pick(0)
	box.pick(0)
	await process_frame
	check(event.state=="chest" and event.chest!=null and not paused,"a chest appears")
	var map=w.get_node("WildsMap")
	check(map.symbol(map.markers[0])=="rune" and map.symbol(map.markers[1])=="rune","solved once, every rune circle shows its symbol")
	await shot("rune_chest")
	w.expedition_controller.interact()
	check(w.get_node_or_null("TalkBox")!=null and event.state=="done","the chest opens")
	await shot("rune_loot")
	w.get_node("TalkBox").pick(0)
	await process_frame
	bag=w.INVENTORY.new()
	var held:=0
	for row in POTIONS.CHEST_ODDS:held+=bag.count_of(row[0])
	check(held>=2 and held<=4,"the potions are in the bag: %d" % held)
	check(not event.can_use(),"an empty chest is done with")
	await shrine_checks(w,original)
	# Drinking.
	w.player_character=original
	if bag.count_of("potion_healing")==0:bag.add_item("potion_healing")
	var before:int=w.INVENTORY.new().count_of("potion_healing")
	var name:="Drink Potion of Healing"
	w.player_hp=w._effective_player_max_hp()
	check(not w.abilities_controller._general_ability_available(name),"no drinking at full health")
	w.player_hp=1
	w.player_actions["action"]=0.0
	check(name in POTIONS.actions(w),"listed with the abilities")
	w.abilities_controller._use_general_ability(name)
	check(w.player_hp>=mini(5,w._effective_player_max_hp()) and w.INVENTORY.new().count_of("potion_healing")==before-1,"drinking heals and uses one up (%d HP)" % w.player_hp)
	check(float(w.player_actions.action)>0.0,"it takes an action")
	# And from the bag.
	bag=w.INVENTORY.new()
	bag.add_item("potion_healing")
	before=w.INVENTORY.new().count_of("potion_healing")
	w.player_hp=1
	w.player_actions["action"]=0.0
	w.toggle_inventory("Items")
	await process_frame
	w.inventory_panel._item_clicked("potion_healing",0,0)
	check(w.inventory_panel.drink_button.visible,"the bag offers Drink")
	await shot("rune_bag")
	w.inventory_panel.drink_button.pressed.emit()
	await process_frame
	check(w.player_hp>1 and w.INVENTORY.new().count_of("potion_healing")==before-1 and not paused,"drunk from the bag (%d HP)" % w.player_hp)
	print("RUNE_CIRCLE_SMOKE ","OK" if failures.is_empty() else "FAILED "+str(failures))
	quit(0 if failures.is_empty() else 1)
