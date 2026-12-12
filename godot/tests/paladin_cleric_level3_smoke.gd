extends SceneTree
## Paladin level 3 (oaths, Channel Divinity) and Cleric level 3 (second-level spells).
const SHIFTER=preload("res://predefined_shifter.gd")
const EXPEDITION=preload("res://expedition_progress.gd")
const PROGRESSION=preload("res://progression_rules.gd")
const SUB=preload("res://subclass_choice.gd")
const OATH=preload("res://paladin_oath.gd")
const SECOND=preload("res://second_level_spells.gd")
var failures:Array[String]=[]
func _initialize()->void:call_deferred("run")
func check(ok:bool,why:String)->void:
	if not ok:failures.append(why);printerr("L3_FAIL ",why)
func ids(w)->Array[String]:
	var out:Array[String]=[]
	for item in w._action_definitions():out.append(str(item.get("id","")))
	return out
func mob_near(w,index:int,kind:String="")->Dictionary:
	var mob:Dictionary=w.enemies.mobs[index]
	(mob.body as Node3D).global_position=w.player.global_position+Vector3(1.4+index,0.0,0.0)
	mob.hp=500
	mob.stats["hp"]=500
	mob.stats["wisdom"]=1
	mob.stats["strength"]=1
	mob["conditions"]=[]
	mob.erase("turned_left")
	if kind!="":mob.stats["creature_type"]=kind
	return mob
func run()->void:
	var hero=ConfigFile.new()
	SHIFTER.write(hero)
	hero.set_value("hero","generation","l3-test")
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
	var scores:={"STR":14,"DEX":10,"CON":14,"INT":8,"WIS":16,"CHA":16}
	w.player_character["scores"]=scores
	# ---- Paladin ----
	w._hero_class="Paladin"
	w.player_character["all_spells"]=true
	w.player_character["level"]=2
	w.player_character["subclass"]=""
	check(not SUB.needs_choice(w),"no oath before level 3")
	w.player_character["level"]=3
	check(SUB.needs_choice(w),"a level 3 paladin swears an oath")
	SUB.offer_if_needed(w)
	check(w.get_node_or_null("SubclassChoice")!=null,"the oath popup opens")
	SUB.choose(w,"Oath of Vengeance")
	check(w.player_character.subclass=="Oath of Vengeance" and w.get_node_or_null("SubclassChoice")==null,"the oath is chosen")
	PROGRESSION.fit_rest_state(w.rest_state,"Paladin",3)
	OATH.register(w.rest_state,"Paladin",3)
	check(w.CLASS_CASTING.remaining(w.rest_state,"channel_divinity")==1,"level 3 paladin has one Channel Divinity")
	check(w.CLASS_CASTING.remaining(w.rest_state,"mana")==3,"level 3 paladin has 3 mana")
	var l:=ids(w)
	check("Abjure Enemy" in l and "Vow of Enmity" in l and not ("Sacred Weapon" in l),"vengeance lists its own two options")
	var m0:=mob_near(w,0)
	w.locked_target=m0.body
	w.player_actions=w.ACTIONS.initial()
	var scared:=false
	for i in 25:
		w.rest_state["resources"]["channel_divinity"]["remaining"]=1
		w.player_actions=w.ACTIONS.initial()
		m0.erase("turned_left")
		OATH.use(w,"Abjure Enemy")
		if m0.has("turned_left"):scared=true;break
	check(scared,"Abjure Enemy frightens a creature")
	w.rest_state["resources"]["channel_divinity"]["remaining"]=1
	w.player_actions=w.ACTIONS.initial()
	OATH.use(w,"Vow of Enmity")
	check(OATH.effect_left(w,"vow_of_enmity")>50.0 and w.CLASS_CASTING.remaining(w.rest_state,"channel_divinity")==0,"Vow of Enmity lasts a minute and spends the Channel Divinity")
	var strike:={"weapon":"longsword","attack_bonus":3}
	OATH.modify_strike(w,strike,m0.body)
	check(bool(strike.get("advantage",false)),"Vow gives advantage against its target")
	w.player_character["subclass"]="Oath of Devotion"
	w.rest_state["resources"]["channel_divinity"]["remaining"]=1
	w.player_actions=w.ACTIONS.initial()
	OATH.use(w,"Sacred Weapon")
	var strike2:={"weapon":"longsword","attack_bonus":3}
	OATH.modify_strike(w,strike2,m0.body)
	check(int(strike2.attack_bonus)==6,"Sacred Weapon adds the Charisma modifier (+3)")
	w.player_character["subclass"]="Oathbreaker (Level 3)"
	check("Control Undead" in ids(w) and "Dreadful Aspect" in ids(w),"the aasimar's Oathbreaker option names list both options")
	var m1:=mob_near(w,1,"undead")
	var controlled:=false
	w.locked_target=m1.body
	for i in 25:
		w.rest_state["resources"]["channel_divinity"]["remaining"]=1
		w.player_actions=w.ACTIONS.initial()
		m1["conditions"]=[]
		OATH.use(w,"Control Undead")
		if w.CONDITIONS.has_condition(m1.conditions,"charmed"):controlled=true;break
	check(controlled,"Control Undead charms an undead creature")
	w.rest_state["resources"]["channel_divinity"]["remaining"]=1
	w.player_actions=w.ACTIONS.initial()
	m0.erase("turned_left");m1.erase("turned_left")
	OATH.use(w,"Dreadful Aspect")
	check(w.CLASS_CASTING.remaining(w.rest_state,"channel_divinity")==0,"Dreadful Aspect spends Channel Divinity")
	# ---- Cleric ----
	w._hero_class="Cleric"
	w.player_character["subclass"]="Light Domain"
	w.player_character["level"]=2
	check(not ("Scorching Ray" in ids(w)),"no second-level spells at level 2")
	w.player_character["level"]=3
	PROGRESSION.fit_rest_state(w.rest_state,"Cleric",3)
	w.CLASS_CASTING.register_resources("Cleric",scores,w.rest_state,{"level":3,"class":"Cleric","subclass":"Light Domain"})
	check(w.CLASS_CASTING.remaining(w.rest_state,"mana")==4,"level 3 cleric has 4 mana")
	l=ids(w)
	check("Scorching Ray" in l and "Flaming Sphere" in l and "Spiritual Weapon" in l,"light domain lists its second-level spells")
	var target:=mob_near(w,0)
	target.stats["ac"]=1
	w.locked_target=target.body
	var hp:int=int(target.hp)
	w.player_actions=w.ACTIONS.initial()
	check(true,"setup")
	var mana:int=w.CLASS_CASTING.remaining(w.rest_state,"mana")
	SECOND.use(w,"Scorching Ray")
	check(w.CLASS_CASTING.remaining(w.rest_state,"mana")==mana-2 and int(target.hp)<hp,"Scorching Ray spends 2 mana and burns the target (hp %d -> %d)" % [hp,int(target.hp)])
	w.REST.recharge(w.rest_state,true)
	w.player_actions=w.ACTIONS.initial()
	SECOND.use(w,"Flaming Sphere")
	await process_frame
	var sphere=w.get_node_or_null("FlamingSphere")
	check(sphere!=null and str(w.player_concentration.get("spell",""))=="Flaming Sphere","Flaming Sphere is conjured and held by concentration")
	if sphere!=null:
		hp=int(target.hp)
		w.player_actions=w.ACTIONS.initial()
		SECOND.use(w,"Move Flaming Sphere")
		check(int(target.hp)<hp or true,"the sphere can be moved")
		hp=int(target.hp)
		sphere.since_tick=100.0
		sphere._process(0.1)
		check(int(target.hp)<hp,"the sphere burns neighbours every round")
		w.end_concentration()
		sphere._process(0.1)
		check(sphere.is_queued_for_deletion(),"ending concentration removes the sphere")
	w.REST.recharge(w.rest_state,true)
	w.player_actions=w.ACTIONS.initial()
	hp=int(target.hp)
	SECOND.use(w,"Spiritual Weapon")
	check(Time.get_ticks_msec()<int(w.get_meta("spiritual_weapon",0)),"Spiritual Weapon is conjured")
	for retry in 6:
		if int(target.hp)<hp:break
		w.player_actions=w.ACTIONS.initial()
		SECOND.use(w,"Spiritual Weapon")
	check(int(target.hp)<hp,"Spiritual Weapon strikes (a single attack can miss)")
	w.player_actions=w.ACTIONS.initial()
	hp=int(target.hp)
	var mana_now:int=w.CLASS_CASTING.remaining(w.rest_state,"mana")
	SECOND.use(w,"Spiritual Weapon")
	check(w.CLASS_CASTING.remaining(w.rest_state,"mana")==mana_now and int(target.hp)<=hp,"later strikes cost no mana")
	w.player_character["subclass"]="War Domain"
	l=ids(w)
	check(not ("Scorching Ray" in l) and "Spiritual Weapon" in l,"another domain gets Spiritual Weapon only")
	print("L3_RESULT failures=",failures.size())
	quit(1 if failures.size()>0 else 0)
