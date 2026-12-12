extends SceneTree
## Monk levels 2 and 3: Ki (Patient Defense, Step of the Wind, Flurry of Blows),
## Open Hand Technique, and Deflect Missiles.
const SHIFTER=preload("res://predefined_shifter.gd")
const EXPEDITION=preload("res://expedition_progress.gd")
const PROGRESSION=preload("res://progression_rules.gd")
var failures:Array[String]=[]
func _initialize()->void:call_deferred("run")
func check(ok:bool,why:String)->void:
	if not ok:failures.append(why);printerr("MONK_FAIL ",why)
func ids(w)->Array[String]:
	var out:Array[String]=[]
	for item in w._action_definitions():out.append(str(item.get("id","")))
	return out
func run()->void:
	var hero=ConfigFile.new()
	SHIFTER.write(hero)
	hero.save("user://hero.cfg")
	EXPEDITION.set_current_floor(1)
	change_scene_to_file("res://sewer_area.tscn")
	var w=null
	for i in 500:
		await process_frame
		if current_scene!=null and current_scene.scene_file_path=="res://sewer_area.tscn" and current_scene.quest_controller!=null and current_scene._gameplay_started_once:
			w=current_scene
			break
	if w==null:check(false,"world ready");quit(1);return
	w.set_physics_process(false)
	w.enemies.set_physics_process(false)
	check(w._is_shifter_monk(),"the hero is the shifter monk")
	w.player_character["level"]=1
	PROGRESSION.fit_rest_state(w.rest_state,"Monk",1)
	check(w.CLASS_CASTING.remaining(w.rest_state,"ki")==0 and not ("Flurry of Blows" in ids(w)),"level 1 has no ki")
	w.player_character["level"]=2
	PROGRESSION.fit_rest_state(w.rest_state,"Monk",2)
	check(w.CLASS_CASTING.remaining(w.rest_state,"ki")==2,"level 2 monk has 2 ki")
	var listed:=ids(w)
	check("Flurry of Blows" in listed and "Patient Defense" in listed and "Step of the Wind: Dash" in listed,"ki actions are listed")
	w.player_actions=w.ACTIONS.initial()
	w._shift_command("Patient Defense")
	check(w.CLASS_CASTING.remaining(w.rest_state,"ki")==1 and float(w.player_actions.get("dodge",0.0))>0.0 and float(w.player_actions.get("bonus",0.0))>0.0,"Patient Defense spends 1 ki and a bonus action and dodges")
	w.player_actions=w.ACTIONS.initial()
	w._shift_command("Step of the Wind: Dash")
	check(w.CLASS_CASTING.remaining(w.rest_state,"ki")==0 and float(w.player_actions.get("dash",0.0))>0.0,"Step of the Wind dashes for 1 ki")
	w.player_actions=w.ACTIONS.initial()
	w._shift_command("Step of the Wind: Disengage")
	check(float(w.player_actions.get("disengage",0.0))<=0.0,"nothing happens with no ki left")
	w.REST.recharge(w.rest_state,false)
	check(w.CLASS_CASTING.remaining(w.rest_state,"ki")==2,"a short rest restores ki")
	# Open Hand Technique (level 3).
	w.player_character["level"]=3
	w.player_character["subclass"]="Way of the Open Hand"
	var mob:Dictionary=w.enemies.mobs[0]
	var body:CharacterBody3D=mob.body
	body.global_position=w.player.global_position+Vector3(1.2,0.0,0.0)
	mob.stats["dexterity"]=1
	mob.stats["strength"]=1
	mob["conditions"]=[]
	var start:=body.global_position
	var prone:=false
	for i in 30:
		mob["conditions"]=[]
		w.origin_actions._open_hand_technique(body,0)
		if w.CONDITIONS.has_condition(mob.conditions,"prone"):prone=true;break
	check(prone,"Open Hand Technique can knock a target prone")
	var pushed:=false
	for i in 30:
		body.global_position=start
		w.origin_actions._open_hand_technique(body,1)
		if body.global_position.distance_to(start)>3.0:pushed=true;break
	check(pushed,"Open Hand Technique can push a target 15 ft")
	# Deflect Missiles (level 3).
	w.player_hp=w.player_max_hp
	w.player_actions=w.ACTIONS.initial()
	w.player_temp_hp=0
	var before:int=w.player_hp
	w._on_enemy_attack("Skeleton Archer",true,3,"Arrow",Vector3.INF)
	check(w.player_hp==before and float(w.player_actions.get("reaction",0.0))>0.0,"Deflect Missiles stops a small arrow hit with the reaction")
	w.player_hp=w.player_max_hp
	before=w.player_hp
	w._on_enemy_attack("Skeleton Archer",true,3,"Arrow",Vector3.INF)
	check(w.player_hp==before-3,"no second deflect while the reaction is spent")
	w.player_actions=w.ACTIONS.initial()
	w.player_hp=w.player_max_hp
	before=w.player_hp
	w._on_enemy_attack("Goblin",true,3,"Claws",Vector3.INF)
	check(w.player_hp==before-3,"melee hits are not deflected")
	# The choice itself.
	const SUB=preload("res://subclass_choice.gd")
	w.player_character["subclass"]=""
	check(SUB.needs_choice(w),"a level 3 monk with no tradition must choose")
	SUB.choose(w,"Way of Shadow")
	check(w.player_character.subclass=="Way of Shadow" and not SUB.needs_choice(w) and SUB.stored(w._combat_owner_key())=="Way of Shadow","the choice is applied and saved")
	var shadow:=ids(w)
	check("Shadow Arts: Darkvision" in shadow and "Shadow Arts: Pass without Trace" in shadow and not ("Water Whip" in shadow),"Way of Shadow lists its two Shadow Arts")
	w.REST.recharge(w.rest_state,false)
	w.player_actions=w.ACTIONS.initial()
	var skill_before:int=w._guided_skill_bonus("Stealth")
	w._shift_command("Shadow Arts: Pass without Trace")
	check(w.CLASS_CASTING.remaining(w.rest_state,"ki")==0 and w._guided_skill_bonus("Stealth")==skill_before+10,"Pass without Trace costs 2 ki and adds +10 Stealth")
	w.REST.recharge(w.rest_state,false)
	w.player_actions=w.ACTIONS.initial()
	w._shift_command("Shadow Arts: Darkvision")
	check(w.LIGHTING.racial_range_ft(w.player_racial_profile)>=60.0,"Darkvision gives 60 ft")
	# The popup: choosing Four Elements opens the discipline popup, then it closes.
	w.player_character["subclass"]=""
	w.player_character.erase("discipline")
	SUB.offer_if_needed(w)
	check(w.get_node_or_null("SubclassChoice")!=null and paused,"the tradition popup opens and pauses the game")
	SUB.choose(w,"Way of the Four Elements")
	check(w.get_node_or_null("SubclassChoice")!=null and SUB.needs_choice(w),"a Four Elements monk is then asked for a discipline")
	SUB.choose(w,"Water Whip",true)
	await process_frame
	check(w.get_node_or_null("SubclassChoice")==null and not paused and not SUB.needs_choice(w),"the popup closes once both choices are made")
	# Four Elements and a discipline.
	w.player_character["subclass"]="Way of the Four Elements"
	w.player_character["discipline"]="Water Whip"
	check(("Water Whip" in ids(w)) and not ("Fist of Four Thunders" in ids(w)),"only the chosen discipline is listed")
	w.REST.recharge(w.rest_state,false)
	w.player_actions=w.ACTIONS.initial()
	w.player_character["discipline"]="Fist of Four Thunders"
	var shaken:Dictionary=w.enemies.mobs[0]
	shaken.hp=500;shaken.max_hp=500
	(shaken.body as Node3D).global_position=w.player.global_position+Vector3(2.0,0.0,0.0)
	shaken.stats["constitution"]=1
	var hp_before:int=int(shaken.hp)
	w._shift_command("Fist of Four Thunders")
	check(w.CLASS_CASTING.remaining(w.rest_state,"ki")==0 and int(shaken.hp)<hp_before,"Fist of Four Thunders spends 2 ki and hurts a creature in 15 ft")
	w.REST.recharge(w.rest_state,false)
	w.player_character["discipline"]="Fangs of the Fire Snake"
	w.player_actions=w.ACTIONS.initial()
	w._shift_command("Fangs of the Fire Snake")
	check(float(w.origin_actions.monk_effects.get("fire_snake",0.0))>0.0 and w.CLASS_CASTING.remaining(w.rest_state,"ki")==1,"Fangs of the Fire Snake spends 1 ki")
	var fire_low:=999;var fire_high:=0
	for i in 40:
		shaken.hp=900
		var burn:Dictionary={"attack_bonus":100,"damage_dice":1,"damage_sides":1,"damage_bonus":0,"attack_type":"bludgeoning","melee":true,"conditions":[],"fire_snake":true}
		var got:Dictionary=w.enemies.damage_target(shaken.body,burn)
		if not bool(got.hit) or bool(got.critical):continue
		fire_low=mini(fire_low,int(got.damage));fire_high=maxi(fire_high,int(got.damage))
	check(fire_low>=2 and fire_high<=11,"fire snake adds 1d10 (saw %d-%d)" % [fire_low,fire_high])
	print("MONK_RESULT failures=",failures.size())
	quit(1 if failures.size()>0 else 0)
