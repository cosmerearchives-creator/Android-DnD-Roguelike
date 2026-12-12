extends SceneTree
## Cleric level 2: Channel Divinity (one use per short or long rest) with Turn Undead,
## and for the Light Domain Radiance of the Dawn.
const SHIFTER=preload("res://predefined_shifter.gd")
const EXPEDITION=preload("res://expedition_progress.gd")
const PROGRESSION=preload("res://progression_rules.gd")
var failures:Array[String]=[]
func _initialize()->void:call_deferred("run")
func check(ok:bool,why:String)->void:
	if not ok:failures.append(why);printerr("CLERIC_L2_FAIL ",why)
func run()->void:
	var hero=ConfigFile.new()
	SHIFTER.write(hero)
	hero.set_value("hero","generation","cleric-l2-test")
	hero.save("user://hero.cfg")
	EXPEDITION.set_current_floor(1)
	change_scene_to_file("res://sewer_area.tscn")
	var w=null
	for i in 400:
		await process_frame
		if current_scene!=null and current_scene.scene_file_path=="res://sewer_area.tscn" and current_scene.quest_controller!=null and current_scene._gameplay_started_once:
			w=current_scene
			break
	if w==null:check(false,"world ready");quit(1);return
	w.set_physics_process(false)
	w.enemies.set_physics_process(false)
	var CAST=w.CLASS_CASTING
	w._hero_class="Cleric"
	w.player_character["all_spells"]=true
	w.player_character["subclass"]="Light Domain"
	w.player_character["scores"]={"STR":10,"DEX":14,"CON":13,"INT":8,"WIS":15,"CHA":12}
	w.player_character["level"]=1
	PROGRESSION.fit_rest_state(w.rest_state,"Cleric",1)
	check(CAST.remaining(w.rest_state,CAST.CHANNEL_DIVINITY)==0,"level 1 cleric has no Channel Divinity")
	var ids:Array[String]=[]
	for item in w._action_definitions():ids.append(str(item.get("id","")))
	check(not ("Turn Undead" in ids),"level 1 cleric lists no Turn Undead")
	w.player_character["level"]=2
	CAST.register_resources("Cleric",w.player_character.scores,w.rest_state,w.player_character)
	PROGRESSION.fit_rest_state(w.rest_state,"Cleric",2)
	check(CAST.remaining(w.rest_state,CAST.CHANNEL_DIVINITY)==1,"level 2 cleric has one Channel Divinity use")
	check(CAST.remaining(w.rest_state,CAST.MANA)==3,"level 2 cleric has 3 mana")
	ids.clear()
	for item in w._action_definitions():ids.append(str(item.get("id","")))
	check("Turn Undead" in ids and "Radiance of the Dawn" in ids,"actions list Turn Undead and Radiance of the Dawn")
	# A non-Light cleric gets Turn Undead only.
	w.player_character["subclass"]="Life Domain"
	ids.clear()
	for item in w._action_definitions():ids.append(str(item.get("id","")))
	check("Turn Undead" in ids and not ("Radiance of the Dawn" in ids),"other domains get Turn Undead only")
	w.player_character["subclass"]="Light Domain"
	# Radiance of the Dawn: 2d10 + level (min 3, max 22), half on a save, 30 ft only, once.
	var near:CharacterBody3D=w.enemies.mobs[0].body
	var far:CharacterBody3D=w.enemies.mobs[1].body
	w.enemies.mobs[0].hp=500;w.enemies.mobs[0].max_hp=500
	w.enemies.mobs[1].hp=500;w.enemies.mobs[1].max_hp=500
	near.global_position=w.player.global_position+Vector3(3.0,0,0)
	far.global_position=w.player.global_position+Vector3(40.0,0,0)
	for mob in w.enemies.mobs:
		if mob.body!=near and mob.body!=far:mob.body.global_position=w.player.global_position+Vector3(200.0,0,0)
	w.player_actions=w.ACTIONS.initial()
	check(w._general_ability_available("Radiance of the Dawn"),"Radiance of the Dawn is available")
	var before:int=int(w.enemies.mobs[0].hp)
	w._use_general_ability("Radiance of the Dawn")
	var dealt:int=before-int(w.enemies.mobs[0].hp)
	check(dealt>=1 and dealt<=22,"Radiance deals 2d10+2 (halved on a save), got %d" % dealt)
	check(int(w.enemies.mobs[1].hp)==500,"a creature beyond 30 ft is untouched")
	check(CAST.remaining(w.rest_state,CAST.CHANNEL_DIVINITY)==0,"Radiance spends the Channel Divinity use")
	check(not w._general_ability_available("Turn Undead"),"no second Channel Divinity before resting")
	# A short rest restores it.
	w.REST.recharge(w.rest_state,false)
	check(CAST.remaining(w.rest_state,CAST.CHANNEL_DIVINITY)==1,"a short rest restores Channel Divinity")
	# Turn Undead: only undead are affected; a turned creature flees and stops when hurt.
	var undead:Dictionary=w.enemies.mobs[0]
	var living:Dictionary=w.enemies.mobs[1]
	undead.stats["creature_type"]="undead"
	undead.stats["wisdom"]=1
	living.body.global_position=w.player.global_position+Vector3(5.0,0,0)
	undead.body.global_position=w.player.global_position+Vector3(4.0,0,0)
	var turned:=false
	for tries in 40:
		w.REST.recharge(w.rest_state,false)
		w.player_actions=w.ACTIONS.initial()
		w._use_general_ability("Turn Undead")
		if undead.has("turned_left"):turned=true;break
	check(turned,"a weak-willed undead is eventually turned")
	check(not living.has("turned_left"),"a living creature is never turned")
	check(str(undead.get("command_active",""))=="Flee" and float(undead.get("command_left",0.0))>=59.0,"the turned undead flees for a minute")
	w.enemies.damage_target(undead.body,{"automatic_hit":true,"shared_damage":3,"attack_type":"slashing"})
	check(not undead.has("turned_left") and not undead.has("command_active"),"damage ends the turning")
	print("CLERIC_L2_RESULT failures=",failures.size())
	quit(1 if failures.size()>0 else 0)
