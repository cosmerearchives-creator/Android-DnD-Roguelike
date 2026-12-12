extends SceneTree
## Wizard/Cleric second-level spells and the Paladin's oath spells.
const SHIFTER=preload("res://predefined_shifter.gd")
const EXPEDITION=preload("res://expedition_progress.gd")
const SECOND=preload("res://second_level_spells.gd")
const EXTRA=preload("res://extra_spells.gd")
var failures:Array[String]=[]
func _initialize()->void:call_deferred("run")
func check(ok:bool,why:String)->void:
	if not ok:failures.append(why);printerr("EXTRA_FAIL ",why)
func ids(w)->Array[String]:
	var out:Array[String]=[]
	for item in w._action_definitions():out.append(str(item.get("id","")))
	return out
func mob_at(w,index:int,offset:Vector3)->Dictionary:
	var mob:Dictionary=w.enemies.mobs[index]
	(mob.body as Node3D).global_position=w.player.global_position+offset
	mob.hp=900
	mob.stats["hp"]=900
	mob.stats["ac"]=1
	mob.stats["wisdom"]=1
	mob.stats["dexterity"]=1
	mob.stats["strength"]=1
	mob.stats["constitution"]=1
	mob["conditions"]=[]
	return mob
func fresh(w,mana:int=3)->void:
	w.player_actions=w.ACTIONS.initial()
	w.rest_state["resources"]["mana"]={"max":mana,"remaining":mana,"recharge":"long"}
func run()->void:
	var hero=ConfigFile.new()
	SHIFTER.write(hero)
	hero.set_value("hero","generation","extra-spells-test")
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
	w.player_character["scores"]={"STR":14,"DEX":14,"CON":14,"INT":16,"WIS":16,"CHA":16}
	w.player_character["level"]=3
	w.player_character["all_spells"]=true
	# ---- Wizard ----
	w._hero_class="Wizard"
	w.player_character["subclass"]="School of Evocation"
	var l:=ids(w)
	for name in ["Hold Person","Misty Step","Shatter","Invisibility","Web","Scorching Ray","Flaming Sphere"]:
		check(name in l,"wizard lists "+name)
	check(not ("Aid" in l),"no cleric spells for a wizard")
	var foe:=mob_at(w,0,Vector3(0.0,0.0,-2.0))
	w.locked_target=foe.body
	fresh(w,4)
	var held:=false
	for i in 25:
		fresh(w,4)
		foe["conditions"]=[]
		EXTRA.use(w,"Hold Person",func(s,c,m):return SECOND._ready_to_cast(w,s,c,m),func(c,m):SECOND._spend(w,c,m))
		if w.CONDITIONS.has_condition(foe.conditions,"paralyzed"):held=true;break
	check(held,"Hold Person paralyzes a humanoid (kind %s)" % str(foe.kind))
	check(str(w.player_concentration.get("spell",""))=="Hold Person","it needs concentration")
	w.end_concentration()
	await create_timer(0.8).timeout
	check(not w.CONDITIONS.has_condition(foe.conditions,"paralyzed"),"ending concentration frees the target")
	fresh(w,4)
	var origin:Vector3=w.player.global_position
	SECOND.use(w,"Misty Step")
	check(w.player.global_position.distance_to(origin)>2.0 and float(w.player_actions.bonus)>0.0 and w.CLASS_CASTING.remaining(w.rest_state,"mana")==2,"Misty Step moves you and costs a bonus action and 2 mana (moved %.1f)" % w.player.global_position.distance_to(origin))
	w.player.global_position=origin
	var near:=mob_at(w,0,Vector3(0.0,0.0,-2.0))
	var far:=mob_at(w,1,Vector3(0.0,0.0,-5.0))
	w.locked_target=near.body
	fresh(w,4)
	SECOND.use(w,"Shatter")
	check(int(near.hp)<900 and int(far.hp)<900,"Shatter hurts everything within 10 ft of the target")
	fresh(w,4)
	SECOND.use(w,"Invisibility")
	check(w.CONDITIONS.has_condition(w.player_conditions,"invisible"),"Invisibility makes you invisible")
	w._reveal_attack_noise()
	await create_timer(0.8).timeout
	check(not w.CONDITIONS.has_condition(w.player_conditions,"invisible"),"attacking ends it")
	fresh(w,4)
	near["conditions"]=[]
	SECOND.use(w,"Web")
	var web=w.get_node_or_null("WebZone")
	check(web!=null,"Web is conjured")
	if web!=null:
		web.global_position=near.body.global_position
		var snared:=false
		for i in 30:
			near["conditions"]=[]
			web.since=1.0
			web._process(0.1)
			if w.CONDITIONS.has_condition(near.conditions,"restrained"):snared=true;break
		check(snared,"Web restrains a creature inside")
		w.end_concentration()
		web._process(0.1)
		check(not w.CONDITIONS.has_condition(near.conditions,"restrained"),"ending Web frees it")
	# ---- Cleric ----
	w._hero_class="Cleric"
	w.player_character["subclass"]="War Domain"
	l=ids(w)
	check("Aid" in l and "Lesser Restoration" in l and "Hold Person" in l and not ("Misty Step" in l),"cleric lists its second-level spells")
	fresh(w,4)
	var max_before:int=w.player_max_hp
	SECOND.use(w,"Aid")
	check(w.player_max_hp==max_before+5,"Aid adds 5 maximum HP")
	SECOND.use(w,"Aid")
	check(w.player_max_hp==max_before+5,"Aid does not stack")
	fresh(w,4)
	w.player_conditions=w.CONDITIONS.add_condition(w.player_conditions,"poisoned","Test")
	SECOND.use(w,"Lesser Restoration")
	check(not w.CONDITIONS.has_condition(w.player_conditions,"poisoned"),"Lesser Restoration cures poison")
	# ---- Paladin oath spells ----
	w._hero_class="Paladin"
	w.player_character["subclass"]="Oath of the Ancients"
	check("Ensnaring Strike" in ids(w) and not ("Hunter's Mark" in ids(w)),"ancients list Ensnaring Strike")
	fresh(w,3)
	var prey:=mob_at(w,0,Vector3(0.0,0.0,-1.0))
	w.locked_target=prey.body
	SECOND.use(w,"Ensnaring Strike")
	check(w.has_meta("ensnaring_strike") and w.CLASS_CASTING.remaining(w.rest_state,"mana")==2,"Ensnaring Strike is readied for 1 mana")
	var strike:={"weapon":"longsword","attack_bonus":3,"damage_bonus":0,"melee":true}
	EXTRA.modify_strike(w,strike,prey.body)
	var restrained:=false
	for i in 30:
		w.set_meta("ensnaring_strike",true)
		prey["conditions"]=[]
		EXTRA.after_strike(w,{"ensnaring":true},prey.body,true)
		if w.CONDITIONS.has_condition(prey.conditions,"restrained"):restrained=true;break
	check(restrained and not w.has_meta("ensnaring_strike") or restrained,"a weapon hit with Ensnaring Strike restrains")
	w.player_character["subclass"]="Oath of Vengeance"
	check("Hunter's Mark" in ids(w) and "Bane" in w.CLASS_CASTING.available_spells("Paladin",w.player_character),"vengeance has Hunter's Mark and Bane")
	fresh(w,3)
	SECOND.use(w,"Hunter's Mark")
	check(w.has_meta("hunters_mark"),"the quarry is marked")
	var mark:={"weapon":"longsword","attack_bonus":3,"damage_bonus":0,"melee":true}
	EXTRA.modify_strike(w,mark,prey.body)
	check(int(mark.damage_bonus)>=1 and int(mark.damage_bonus)<=6,"marked weapon hits add 1d6")
	var other:={"weapon":"longsword","attack_bonus":3,"damage_bonus":0,"melee":true}
	EXTRA.modify_strike(w,other,mob_at(w,1,Vector3(5.0,0.0,0.0)).body)
	check(int(other.damage_bonus)==0,"only against the marked creature")
	w.player_character["subclass"]="Oathbreaker (Level 3)"
	check("Hellish Rebuke" in ids(w) and "Inflict Wounds" in w.CLASS_CASTING.available_spells("Paladin",w.player_character),"oathbreaker has Hellish Rebuke and Inflict Wounds")
	fresh(w,3)
	SECOND.use(w,"Hellish Rebuke")
	var scorched:=mob_at(w,0,Vector3(1.0,0.0,0.0))
	scorched.hp=900
	w._on_enemy_attack("Kobold",true,1,"Claws",scorched.body.global_position)
	check(int(scorched.hp)<900 and float(w.player_actions.reaction)>0.0 and w.CLASS_CASTING.remaining(w.rest_state,"mana")==2,"Hellish Rebuke scorches the attacker for 1 mana and the reaction (hp %d)" % int(scorched.hp))
	w.player_character["subclass"]="Oath of Devotion"
	check("Sanctuary" in w.CLASS_CASTING.available_spells("Paladin",w.player_character) and "Protection from Evil and Good" in w.CLASS_CASTING.available_spells("Paladin",w.player_character),"devotion has Sanctuary and Protection from Evil and Good")
	print("EXTRA_RESULT failures=",failures.size())
	quit(1 if failures.size()>0 else 0)
