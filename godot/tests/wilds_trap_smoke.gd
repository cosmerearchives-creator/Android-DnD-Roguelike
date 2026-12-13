extends SceneTree
## The trapped traveller: every person lies hurt, Survival frees one, they leave, Essence is paid.
## Run with APPDATA isolated.
const SHIFTER=preload("res://predefined_shifter.gd")
const WILDS=preload("res://wilds_encounters.gd")
const TRAP=preload("res://encounter_trapped.gd")
const PERSUADE=preload("res://encounter_persuade.gd")
const PICK=preload("res://encounter_pickpocket.gd")
const LOOT=preload("res://wilds_loot.gd")
const WOLF=preload("res://encounter_wolf.gd")
const BERRIES=preload("res://encounter_berries.gd")
const POTIONS=preload("res://healing_potions.gd")
const DATA=preload("res://procedural_expedition_data.gd")
const STORY=preload("res://story_progress.gd")
const MAP=preload("res://wilds_map.gd")
const BANK=preload("res://hub_essence_bank.gd")
var failures:Array[String]=[]
func _initialize()->void:call_deferred("run")
func check(ok:bool,why:String)->void:
	print(("PASS " if ok else "TRAP_FAIL ")+why)
	if not ok:failures.append(why)
func shot(name:String)->void:
	if DisplayServer.get_name()=="headless" or OS.get_environment("CHOICE_SHOTS")=="":return
	for i in 20:await process_frame
	root.get_texture().get_image().save_png(OS.get_environment("CHOICE_SHOTS")+"/"+name+".png")

func make(w:Node3D,who:String,at:Vector3)->Node3D:
	TRAP.forced=who
	var event:=Node3D.new()
	event.set_script(TRAP)
	event.name="WildsEncounter9"
	event.set_meta("event","trapped_traveller")
	event.position=at
	w.add_child(event)
	event.setup(w)
	return event

func look_at_event(w:Node3D,event:Node3D)->void:
	var at:=event.global_position+Vector3(1.6,0,1.4)
	w.player.global_position=Vector3(at.x,DATA.height_at(at.x,at.z)+0.3,at.z)
	w.player.velocity=Vector3.ZERO
	w.camera_yaw=atan2(at.x-event.global_position.x,at.z-event.global_position.z)+0.6
	w.camera_pitch=deg_to_rad(42.0)
	for i in 20:await physics_frame
	w.player_camera.update_camera()

## Persuasion: what it takes for each sort of person, then one of them walks home.
func persuade_checks(w:Node3D,at:Vector3,original:Dictionary)->void:
	for event in w.get_children():
		if str(event.name).begins_with("WildsEncounter"):
			event.name="Old"
			event.queue_free()
	await process_frame
	STORY.mark(MAP.known_key("wanderer"),false)
	w.get_node("WildsMap")._add(Vector2(at.x,at.z),"event","wanderer",RandomNumberGenerator.new())
	var hero:Dictionary=original.duplicate(true)
	hero["background"]="Unselected"
	hero["choices"]={}
	hero["background_skill_replacements"]=[]
	# who, skills, Charisma, may persuade
	var cases:=[["male_peasant_01",["Persuasion"],8,true],["male_peasant_01",["Arcana"],18,false],
		["clergyman",["Persuasion"],11,false],["clergyman",["Persuasion"],12,true],
		["female_archer",["Persuasion"],15,false],["female_archer",["Persuasion"],16,true]]
	for row in cases:
		PERSUADE.forced=row[0]
		var event:=Node3D.new()
		event.set_script(PERSUADE)
		event.name="WildsEncounter9"
		event.set_meta("event","wanderer")
		event.position=at
		w.add_child(event)
		event.setup(w)
		await look_at_event(w,event)
		hero["class_skills"]=row[1]
		hero["scores"]={"STR":10,"DEX":10,"CON":10,"INT":10,"WIS":10,"CHA":row[2]}
		w.player_character=hero.duplicate(true)
		check(w.expedition_controller.interact(),"%s answers" % row[0])
		var box=w.get_node("TalkBox")
		var choice:=box.answers.get_child(0) as Button
		check(choice.disabled!=row[3],"%s with %s and Charisma %d: %s" % [row[0],row[1],row[2],choice.text])
		if row[0]=="female_archer":await shot("talk_%d" % row[2])
		if row[0]=="female_archer" and row[3]:
			box.pick(0)
			box.pick(0)
			await process_frame
			check(not paused and event.state=="leaving","persuaded, she sets off")
			for i in 2400:
				await process_frame
				if event.state=="done":break
			check(event.state=="done" and not event.model.visible,"and is gone")
		else:
			box.pick(1)
			await process_frame
			check(event.state=="closed","still there")
		event.name="Old"
		event.free()
		await process_frame
	check(w.get_node("WildsMap").symbol({"kind":"event","id":"wanderer"})=="talk","solved, so it has its symbol")

## Sleight of Hand: what each sort of person gives up, and the finds becoming Essence in town.
func pickpocket_checks(w:Node3D,at:Vector3,original:Dictionary)->void:
	STORY.mark(MAP.known_key("pickpocket"),false)
	w.get_node("WildsMap")._add(Vector2(at.x,at.z),"event","pickpocket",RandomNumberGenerator.new())
	LOOT.settle()
	# One potion taken in from town, then into the Wilds.
	w.INVENTORY.new().add_item("potion_healing")
	var taken:Dictionary=LOOT.counts(w.INVENTORY.new())
	LOOT.depart()
	var hero:Dictionary=original.duplicate(true)
	hero["background"]="Unselected"
	hero["choices"]={}
	hero["background_skill_replacements"]=[]
	hero["race"]="Human"
	var cases:=[["male_peasant_02",["Sleight of Hand"],8,true],["male_peasant_02",["Arcana"],18,false],
		["clergyman",["Sleight of Hand"],11,false],["clergyman",["Sleight of Hand"],12,true],
		["battle_wizard",["Sleight of Hand"],15,false],["battle_wizard",["Sleight of Hand"],16,true]]
	var before:float=BANK.amount()
	var expected:=0
	for row in cases:
		PICK.forced=row[0]
		var event:=Node3D.new()
		event.set_script(PICK)
		event.name="WildsEncounter9"
		event.set_meta("event","pickpocket")
		event.position=at
		w.add_child(event)
		event.setup(w)
		await look_at_event(w,event)
		hero["class_skills"]=row[1]
		hero["scores"]={"STR":10,"DEX":row[2],"CON":10,"INT":10,"WIS":10,"CHA":10}
		w.player_character=hero.duplicate(true)
		check(w.expedition_controller.interact(),"%s is unaware" % row[0])
		var box=w.get_node("TalkBox")
		var choice:=box.answers.get_child(0) as Button
		check(choice.disabled!=row[3],"%s with %s and Dexterity %d: %s" % [row[0],row[1],row[2],choice.text])
		if row[3]:
			var had:Dictionary=LOOT.counts(w.INVENTORY.new())
			box.pick(0)
			await shot("pick_"+row[0])
			var now:Dictionary=LOOT.counts(w.INVENTORY.new())
			var got:=""
			for key in now:
				if int(now[key])>int(had.get(key,0)):got=key
			check(got!="" and event.state=="done","something is lifted: %s" % got)
			var id:=got.get_slice("+",0)
			var plus:=int(got.get_slice("+",1))
			expected+=LOOT.value_cp(id,plus)
			if row[0]=="male_peasant_02":check(id.begins_with("potion_"),"a commoner gives up a potion")
			if row[0]=="battle_wizard":check(plus==1 or id=="robe_of_wisdom","an adventurer gives up something magic: %s +%d" % [id,plus])
			box.pick(0)
		else:box.pick(1)
		await process_frame
		event.name="Old"
		event.free()
		await process_frame
	var pool:=PICK.weapon_pool()
	check(pool.has("mace") and pool.has("greatsword") and pool.has("shortbow") and pool.has("quarterstaff") and pool.has("light_crossbow") and not pool.has("longbow") and pool.has("shield") and not pool.has("longsword"),"only weapons the heroes hold: %s" % [pool])
	LOOT.depart()
	var paid:int=LOOT.settle()
	check(paid==expected and is_equal_approx(BANK.amount()-before,float(expected)/100.0),"back in town the finds become %.2f Essence (got %.2f)" % [float(expected)/100.0,float(paid)/100.0])
	check(LOOT.counts(w.INVENTORY.new())==taken,"and what was taken in is still there")
	check(LOOT.settle()==0,"only once")

func _event(w:Node3D,script:GDScript,id:String,at:Vector3)->Node3D:
	var event:=Node3D.new()
	event.set_script(script)
	event.name="WildsEncounter9"
	event.set_meta("event",id)
	event.position=at
	w.add_child(event)
	event.setup(w)
	w.get_node("WildsMap")._add(Vector2(at.x,at.z),"event",id,RandomNumberGenerator.new())
	return event

func _bare(original:Dictionary,skills:Array,scores:Dictionary={})->Dictionary:
	var hero:Dictionary=original.duplicate(true)
	hero["background"]="Unselected"
	hero["choices"]={}
	hero["background_skill_replacements"]=[]
	hero["race"]="Human"
	hero["class_skills"]=skills
	var all:={"STR":10,"DEX":10,"CON":10,"INT":10,"WIS":10,"CHA":10}
	all.merge(scores,true)
	hero["scores"]=all
	return hero

func wolf_checks(w:Node3D,at:Vector3,original:Dictionary)->void:
	var wolf:=_event(w,WOLF,"trapped_wolf",at)
	await look_at_event(w,wolf)
	for i in 30:await process_frame
	check(wolf.trap.global_position.distance_to(wolf._bone("frontLeg_L_04"))<0.1,"the trap is on the wolf\u0027s foreleg")
	await shot("wolf_trapped")
	w.player_character=_bare(original,["Arcana"])
	w.expedition_controller.interact()
	var box=w.get_node("TalkBox")
	check((box.answers.get_child(0) as Button).disabled,"the wolf needs Animal Handling")
	box.pick(1)
	await process_frame
	w.player_character=_bare(original,["Animal Handling"])
	w.expedition_controller.interact()
	box=w.get_node("TalkBox")
	box.pick(0)
	box.pick(0)
	box.pick(0)
	await process_frame
	check(wolf.state=="leaving" and not wolf.trap.visible,"freed")
	for i in 2400:
		await process_frame
		if wolf.walked>1.5 and wolf.walked<1.6:await shot("wolf_walking")
		if wolf.state=="done":break
	check(wolf.state=="done" and not wolf.model.visible,"the wolf is gone")
	wolf.name="Old"
	wolf.free()

func berry_checks(w:Node3D,at:Vector3,original:Dictionary)->void:
	var bush:=_event(w,BERRIES,"healing_plant",at)
	await look_at_event(w,bush)
	await shot("berry_plant")
	for row in [[8,1],[10,1],[12,2],[14,3],[16,4],[18,5],[20,5]]:
		w.player_character=_bare(original,["Nature"],{"INT":row[0]})
		check(bush.found_count()==row[1],"Intelligence %d finds %d" % [row[0],bush.found_count()])
	w.player_character=_bare(original,["Nature"],{"INT":14})
	var had:int=w.INVENTORY.new().count_of("healing_berry")
	w.expedition_controller.interact()
	var box=w.get_node("TalkBox")
	box.pick(0)
	await shot("berry_found")
	box.pick(0)
	await process_frame
	check(w.INVENTORY.new().count_of("healing_berry")==had+3 and bush.state=="done","three berries picked")
	w.player_character=original.duplicate(true)
	w.player_hp=1
	w.player_actions["action"]=0.0
	check("Eat Healing Berry" in POTIONS.actions(w),"listed with the abilities")
	w.abilities_controller._use_general_ability("Eat Healing Berry")
	check(w.player_hp==mini(6,w._effective_player_max_hp()) and w.INVENTORY.new().count_of("healing_berry")==had+2,"eating one heals 5 (%d HP)" % w.player_hp)
	# A found weapon can be held, and a +1 counts.
	var bag=w.INVENTORY.new()
	check(bag.add_item("mace",0,1) and bag.add_item("longbow") and bag.add_item("shield",0,1),"ordinary and magic weapons stay in the bag")
	var again=w.INVENTORY.new()
	check(again.count_of("mace")==1 and again.count_of("longbow")==1,"and are still there after reloading")
	check("AC" in again.equipment_stats("shield",1),"the shield shows its armour")

func run()->void:
	root.size=Vector2i(1280,720)
	var hero=ConfigFile.new()
	SHIFTER.write(hero)
	hero.set_value("hero","generation","trap-test")
	hero.save("user://hero.cfg")
	STORY.mark(MAP.saved_key("trapped_traveller"),false)
	STORY.mark(MAP.known_key("trapped_traveller"),false)
	WILDS.only=["rune_circle"]
	change_scene_to_file("res://procedural_expedition.tscn")
	var w:Node3D=null
	for i in 3600:
		await process_frame
		if current_scene!=null and current_scene.get("_gameplay_started_once")==true:
			w=current_scene
			break
	check(w!=null,"the Wilds load")
	if w==null:quit(1);return
	var at:Vector3=WILDS.spot(RandomNumberGenerator.new(),false,w.procedural_expedition)
	for who:String in TRAP.PEOPLE.keys():
		var event:=make(w,who,at)
		await look_at_event(w,event)
		for i in 20:await process_frame
		var foot:Vector3=event._bone("LeftFoot")
		var head:Vector3=event._bone("Head")
		var floor_y:=DATA.height_at(at.x,at.z)
		check(head.y-floor_y<0.75 and event.trap.global_position.distance_to(foot)<0.2,
			"%s lies down with the trap on the leg (head %.2f m up)" % [who,head.y-floor_y])
		await shot("trap_"+who)
		event.name="Old"
		event.free()
		await process_frame
	# Survival is needed.
	var event:=make(w,"male_peasant_03",at)
	w.get_node("WildsMap")._add(Vector2(at.x,at.z),"event","trapped_traveller",RandomNumberGenerator.new())
	await look_at_event(w,event)
	check(event.can_use() and event.hint.visible,"the traveller asks for help")
	var original:Dictionary=w.player_character.duplicate(true)
	w.player_character["background"]="Unselected"
	w.player_character["class_skills"]=["Arcana"]
	w.player_character["choices"]={}
	w.player_character["background_skill_replacements"]=[]
	check("Survival" not in w.CHAR_PROFILE.skills_for(w.player_character),"test hero without Survival")
	check(w.expedition_controller.interact(),"E reaches them")
	var box=w.get_node("TalkBox")
	check((box.answers.get_child(0) as Button).disabled,"the trap needs Survival")
	await shot("trap_talk_untrained")
	box.pick(1)
	box.pick(0)
	await process_frame
	w.player_character["class_skills"]=["Survival"]
	var before:float=BANK.amount()
	w.expedition_controller.interact()
	box=w.get_node("TalkBox")
	box.pick(0)
	box.pick(0)
	check(not event.trap.visible and is_equal_approx(BANK.amount()-before,15.0),"the trap is gone and 15 Essence is paid")
	await shot("trap_thanks")
	box.pick(0)
	await process_frame
	check(not paused and event.state=="rising" and not event.can_use(),"they get up")
	var start:Vector3=event.model.global_position
	var seen_walking:=false
	for i in 2400:
		await process_frame
		if event.state=="leaving" and not seen_walking and event.walked>1.5:
			seen_walking=true
			await shot("trap_leaving")
		if event.state=="done":break
	check(seen_walking and event.state=="done" and not event.model.visible and event.model.global_position.distance_to(start)>7.0,"they walk off and are gone")
	check(is_equal_approx(BANK.amount()-before,15.0),"paid once")
	check(w.get_node("WildsMap").symbol({"kind":"event","id":"trapped_traveller"})=="trap","solved, so it has its symbol")
	await persuade_checks(w,at,original)
	await pickpocket_checks(w,at,original)
	await wolf_checks(w,at,original)
	await berry_checks(w,at,original)
	w.player_character=original
	print("TRAP_SMOKE ","OK" if failures.is_empty() else "FAILED "+str(failures))
	quit(0 if failures.is_empty() else 1)
