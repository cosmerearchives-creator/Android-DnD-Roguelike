extends SceneTree
## Fighter levels 2 and 3: Action Surge, Champion, Battle Master, Eldritch Knight.
const SHIFTER=preload("res://predefined_shifter.gd")
const EXPEDITION=preload("res://expedition_progress.gd")
const PROGRESSION=preload("res://progression_rules.gd")
const SUB=preload("res://subclass_choice.gd")
const FIGHT=preload("res://fighter_features.gd")
var failures:Array[String]=[]
func _initialize()->void:call_deferred("run")
func check(ok:bool,why:String)->void:
	if not ok:failures.append(why);printerr("FIGHT_FAIL ",why)
func ids(w)->Array[String]:
	var out:Array[String]=[]
	for item in w._action_definitions():out.append(str(item.get("id","")))
	return out
func mob_near(w,index:int,dist:float=1.4)->Dictionary:
	var mob:Dictionary=w.enemies.mobs[index]
	(mob.body as Node3D).global_position=w.player.global_position+Vector3(dist,0.0,0.0)
	mob.hp=900
	mob.stats["hp"]=900
	mob.stats["ac"]=1
	mob.stats["strength"]=1
	mob.stats["wisdom"]=1
	mob["conditions"]=[]
	mob.erase("turned_left")
	return mob
func run()->void:
	var hero=ConfigFile.new()
	SHIFTER.write(hero)
	hero.set_value("hero","generation","fighter-test")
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
	w._hero_class="Fighter"
	w.player_character["all_spells"]=true
	w.player_character["scores"]={"STR":16,"DEX":14,"CON":14,"INT":14,"WIS":10,"CHA":8}
	w.player_character["level"]=1
	w.player_character["subclass"]=""
	check(not ("Action Surge" in ids(w)),"no Action Surge at level 1")
	w.player_character["level"]=2
	PROGRESSION.fit_rest_state(w.rest_state,"Fighter",2)
	FIGHT.register(w.rest_state,"Fighter",2,"")
	check("Action Surge" in ids(w) and not SUB.needs_choice(w),"level 2 has Action Surge and no archetype yet")
	w.player_actions=w.ACTIONS.initial()
	FIGHT.use(w,"Action Surge")
	check(w.CLASS_CASTING.remaining(w.rest_state,"action_surge")==1,"Action Surge needs a spent action")
	w._spend_primary_action()
	check(float(w.player_actions.action)>0.0,"the action is spent")
	FIGHT.use(w,"Action Surge")
	check(float(w.player_actions.action)<=0.0 and w.CLASS_CASTING.remaining(w.rest_state,"action_surge")==0,"Action Surge returns the action")
	w.REST.recharge(w.rest_state,false)
	check(w.CLASS_CASTING.remaining(w.rest_state,"action_surge")==1,"a short rest restores it")
	# level 3 popup
	w.player_character["level"]=3
	check(SUB.needs_choice(w),"level 3 fighter picks an archetype")
	SUB.offer_if_needed(w)
	check(w.get_node_or_null("SubclassChoice")!=null,"the archetype popup opens")
	SUB.choose(w,"Champion")
	check(w.player_character.subclass=="Champion","Champion chosen")
	var strike:={"weapon":"longsword","attack_bonus":5}
	FIGHT.modify_strike(w,strike)
	check(int(strike.get("crit_on",0))==19,"Champion crits on 19")
	var foe:=mob_near(w,0)
	var crits19:=0
	for i in 400:
		foe.hp=900
		var got:Dictionary=w.enemies.damage_target(foe.body,{"attack_bonus":50,"damage_dice":1,"damage_sides":4,"damage_bonus":0,"attack_type":"slashing","melee":true,"conditions":[],"crit_on":19})
		if bool(got.critical):crits19+=1
	check(crits19>=15 and crits19<=60,"about 10%% of hits crit with Improved Critical (saw %d/400)" % crits19)
	# Battle Master
	w.player_character["subclass"]="Battle Master"
	FIGHT.register(w.rest_state,"Fighter",3,"Battle Master")
	check(w.CLASS_CASTING.remaining(w.rest_state,"superiority_dice")==4 and "Trip Attack" in ids(w) and "Parry" in ids(w),"battle master has four dice and its maneuvers")
	w.locked_target=foe.body
	var tripped:=false
	for i in 30:
		w.rest_state["resources"]["superiority_dice"]["remaining"]=4
		foe["conditions"]=[]
		FIGHT.use(w,"Trip Attack")
		var s:={"weapon":"longsword","attack_bonus":50,"damage_bonus":0,"melee":true}
		FIGHT.modify_strike(w,s)
		check(s.has("maneuver") and int(s.damage_bonus)>=1,"the maneuver adds a die of damage")
		FIGHT.after_strike(w,s,foe.body,true)
		if w.CONDITIONS.has_condition(foe.conditions,"prone"):tripped=true;break
	check(tripped,"Trip Attack knocks the target prone")
	check(w.CLASS_CASTING.remaining(w.rest_state,"superiority_dice")==3,"it spends one die")
	FIGHT.use(w,"Parry")
	w.player_actions=w.ACTIONS.initial()
	w.player_actions=w.ACTIONS.initial()
	w.rest_state["resources"]["superiority_dice"]["remaining"]=4
	var before:int=int(w.player_actions.get("reaction",0.0))
	var left:int=FIGHT.parry(w,30,false)
	check(left<30 and float(w.player_actions.reaction)>0.0 and w.CLASS_CASTING.remaining(w.rest_state,"superiority_dice")==3,"Parry cuts a melee hit and spends the reaction and a die")
	w.player_actions=w.ACTIONS.initial()
	check(FIGHT.parry(w,30,true)==30,"Parry ignores ranged attacks")
	# Eldritch Knight
	w.player_character["subclass"]="Eldritch Knight"
	w.rest_state["resources"].erase("mana")
	w.CLASS_CASTING.register_resources("Fighter",w.player_character.scores,w.rest_state,w.player_character)
	check(w.CLASS_CASTING.remaining(w.rest_state,"mana")==2,"eldritch knight has 2 mana")
	var spells:Array=w.CLASS_CASTING.available_spells("Fighter",w.player_character)
	check("Shield" in spells and "Magic Missile" in spells and "Fire Bolt" in spells,"eldritch knight knows its spells")
	check("Magic Missile" in ids(w) and "Fire Bolt" in ids(w),"the spells appear in the actions list")
	check(not w.CLASS_CASTING.available_slot_levels("Fighter",w.rest_state).is_empty(),"slots are available")
	var hp:int=int(foe.hp)
	foe.hp=900
	w.locked_target=foe.body
	for attempt in 8:
		w.player_actions=w.ACTIONS.initial()
		w._cast_class_spell("Fire Bolt")
		if int(foe.hp)<900:break
	check(int(foe.hp)<900,"Fire Bolt works for the eldritch knight (hp %d)" % int(foe.hp))
	w.player_character["subclass"]="Champion"
	check(not ("Magic Missile" in ids(w)),"other archetypes have no spells")
	print("FIGHT_RESULT failures=",failures.size())
	quit(1 if failures.size()>0 else 0)
