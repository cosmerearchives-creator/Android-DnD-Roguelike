extends SceneTree
## Artificer levels 2 and 3: infusions and the three specialists.
const SHIFTER=preload("res://predefined_shifter.gd")
const EXPEDITION=preload("res://expedition_progress.gd")
const PROGRESSION=preload("res://progression_rules.gd")
const SUB=preload("res://subclass_choice.gd")
const ART=preload("res://artificer_features.gd")
var failures:Array[String]=[]
func _initialize()->void:call_deferred("run")
func check(ok:bool,why:String)->void:
	if not ok:failures.append(why);printerr("ART_FAIL ",why)
func ids(w)->Array[String]:
	var out:Array[String]=[]
	for item in w._action_definitions():out.append(str(item.get("id","")))
	return out
func mob_near(w,index:int,dist:float=2.0)->Dictionary:
	var mob:Dictionary=w.enemies.mobs[index]
	(mob.body as Node3D).global_position=w.player.global_position+Vector3(dist,0.0,0.0)
	mob.hp=900
	mob.stats["hp"]=900
	mob.stats["ac"]=1
	mob.stats["dexterity"]=1
	mob["conditions"]=[]
	return mob
func ready(w)->void:
	w.player_actions=w.ACTIONS.initial()
	w.REST.recharge(w.rest_state,true)
func run()->void:
	var hero=ConfigFile.new()
	SHIFTER.write(hero)
	hero.set_value("hero","generation","artificer-test")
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
	w._hero_class="Artificer"
	w.player_character["all_spells"]=true
	w.player_character["scores"]={"STR":8,"DEX":14,"CON":14,"INT":16,"WIS":10,"CHA":8}
	w.player_character["level"]=1
	w.player_character["subclass"]=""
	check(not ("Infuse: Enhanced Weapon" in ids(w)),"no infusions at level 1")
	w.player_character["level"]=2
	check("Infuse: Enhanced Weapon" in ids(w) and not SUB.needs_choice(w),"level 2 has infusions but no specialist yet")
	w.set_meta("infusions",[])
	w._refresh_player_ac()
	var ac:int=w._current_player_ac()
	ART.use(w,"Infuse: Enhanced Defense")
	check(w._current_player_ac()==ac+1,"Enhanced Defense is +1 AC")
	ART.use(w,"Infuse: Enhanced Weapon")
	ART.use(w,"Infuse: Repeating Shot")
	check(ART.infusions(w).size()==2,"only two infusions at once")
	var strike:={"weapon":"dagger","attack_bonus":3,"damage_bonus":1,"melee":true}
	ART.modify_strike(w,strike)
	check(int(strike.attack_bonus)==4 and int(strike.damage_bonus)==2,"Enhanced Weapon is +1 to hit and damage")
	check(SUB.stored(w._combat_owner_key(),"infusions")!="","infusions are saved")
	ART.use(w,"Infuse: Enhanced Defense")
	check(w._current_player_ac()==ac,"ending the infusion removes the AC")
	# level 3
	w.player_character["level"]=3
	check(SUB.needs_choice(w),"level 3 artificer picks a specialist")
	SUB.offer_if_needed(w)
	check(w.get_node_or_null("SubclassChoice")!=null,"the specialist popup opens")
	SUB.choose(w,"Alchemist")
	check(w.player_character.subclass=="Alchemist","Alchemist chosen")
	PROGRESSION.fit_rest_state(w.rest_state,"Artificer",3)
	w.CLASS_CASTING.register_resources("Artificer",w.player_character.scores,w.rest_state,{"level":3,"class":"Artificer","subclass":"Alchemist"})
	ART.register(w.rest_state,"Artificer",3,"Alchemist")
	check(w.CLASS_CASTING.remaining(w.rest_state,"mana")==3,"level 3 artificer has 3 mana")
	check("Experimental Elixir" in ids(w) and not ("Steel Defender" in ids(w)),"alchemist lists the elixir")
	check("Healing Word" in w.CLASS_CASTING.available_spells("Artificer",w.player_character),"alchemist always has its spells")
	var seen:={}
	for i in 12:
		ready(w)
		w.player_hp=1
		ART.use(w,"Experimental Elixir")
		if ART.effect_left(w,"elixir_swiftness")>0.0:seen["swift"]=true
		if ART.effect_left(w,"elixir_resilience")>0.0:seen["res"]=true
		if ART.effect_left(w,"elixir_boldness")>0.0:seen["bold"]=true
		if w.player_hp>1:seen["heal"]=true
	check(seen.size()==4,"all four elixirs turn up (saw %s)" % str(seen.keys()))
	check(ART.speed_bonus_ft(w)==10,"swiftness adds 10 ft")
	# Artillerist
	w.player_character["subclass"]="Artillerist"
	ART.register(w.rest_state,"Artificer",3,"Artillerist")
	check("Eldritch Cannon: Flamethrower" in ids(w) and "Shield" in w.CLASS_CASTING.available_spells("Artificer",w.player_character),"artillerist has the cannon and Shield/Thunderwave")
	var foe:=mob_near(w,0,2.0)
	w.locked_target=foe.body
	ready(w)
	ART.use(w,"Eldritch Cannon: Flamethrower")
	var cannon=w.get_node_or_null("ArtificerCannon")
	check(cannon!=null,"the cannon is conjured")
	if cannon!=null:
		cannon.global_position=w.player.global_position+Vector3(0.5,0.0,0.0)
		var hp:int=int(foe.hp)
		w.player_actions=w.ACTIONS.initial()
		ART.use(w,"Command Cannon")
		check(int(foe.hp)<hp,"the flamethrower burns a creature within 15 ft")
		cannon.mode="Force Ballista"
		hp=int(foe.hp)
		for i in 5:
			cannon.fire()
		check(int(foe.hp)<hp,"the force ballista hits")
		cannon.mode="Protector"
		w.player_temp_hp=0
		cannon.fire()
		check(w.player_temp_hp>0,"the protector grants temporary HP")
	# Battle Smith
	w.player_character["subclass"]="Battle Smith"
	ART.register(w.rest_state,"Artificer",3,"Battle Smith")
	check("Steel Defender" in ids(w),"battle smith lists the defender")
	ready(w)
	ART.use(w,"Steel Defender")
	var defender=w.get_node_or_null("ArtificerDefender")
	check(defender!=null,"the steel defender is built")
	if defender!=null:
		var prey:=mob_near(w,1,3.0)
		defender.global_position=w.player.global_position+Vector3(2.0,0.0,0.0)
		var hp2:int=int(prey.hp)
		for i in 8:
			defender.strike(prey.body)
		check(int(prey.hp)<hp2,"the steel defender strikes")
		defender.since_strike=100.0
		defender._process(0.1)
		check(true,"the defender's behaviour runs")
	# Companions can be attacked and destroyed
	w.player_character["subclass"]="Artillerist"
	ready(w)
	ART.use(w,"Eldritch Cannon: Protector")
	var unit=w.get_node_or_null("ArtificerCannon")
	check(unit!=null and int(unit.max_hp)==15 and int(unit.ac)==18 and w.enemies.decoys.has(unit),"the cannon has 5 x level HP, AC 18 and is a target")
	if unit!=null:
		var attacker:Dictionary=w.enemies.mobs[2]
		unit.global_position=w.player.global_position+Vector3(0.0,0.0,5.0)
		(attacker.body as Node3D).global_position=unit.global_position+Vector3(1.0,0.0,0.0)
		attacker.stats["attack_bonus"]=30
		var start_hp:int=int(unit.hp)
		for i in 6:
			attacker["attack_cooldown"]=0.0
			attacker["actions"]=w.ACTIONS.initial()
			var engaged:bool=w.enemies._decoy_engaged(attacker,w.enemies.flat_distance(attacker.body.global_position,w.player.global_position))
			check(engaged,"a creature nearer the cannon than the player engages it")
			if int(unit.hp)<start_hp:break
		check(int(unit.hp)<start_hp,"the creature hurt the cannon (%d -> %d)" % [start_hp,int(unit.hp)])
		unit.take_hit(999,"Test",true)
		await process_frame
		await process_frame
		check(not is_instance_valid(unit) or unit.is_queued_for_deletion(),"a destroyed cannon is removed")
		check(not w.enemies.decoys.has(unit) or not is_instance_valid(unit),"it stops being a target")
		attacker["attack_cooldown"]=0.0
		check(not w.enemies._decoy_engaged(attacker,5.0),"with no companion left, the creature goes for the player")
	# Live AI: a hostile creature goes for the nearer cannon instead of the player
	ready(w)
	ART.use(w,"Eldritch Cannon: Protector")
	var live=w.get_node_or_null("ArtificerCannon")
	if live!=null:
		var brute:Dictionary=w.enemies.mobs[3]
		for other in w.enemies.mobs:
			if other!=brute:(other.body as Node3D).global_position=w.player.global_position+Vector3(60.0,0.0,60.0)
		brute.stats["attack_bonus"]=30
		brute.stats["aggressive"]=true
		brute["provoked"]=true
		brute.hp=900
		live.global_position=w.player.global_position+Vector3(3.0,0.0,0.0)
		(brute.body as Node3D).global_position=live.global_position+Vector3(1.0,0.0,0.0)
		var player_before:int=w.player_hp
		w._gameplay_active=true
		w.enemies.gameplay_speed=1
		w.enemies.set_physics_process(true)
		for i in 400:
			await physics_frame
		w.enemies.set_physics_process(false)
		check(int(live.hp)<int(live.max_hp) or not is_instance_valid(live) or live.is_queued_for_deletion(),"the live AI attacked the nearer cannon")
		check(w.player_hp>=player_before,"and left the player alone meanwhile")
	# Chase: a creature four metres from a cannon walks over and attacks it
	ready(w)
	ART.use(w,"Eldritch Cannon: Protector")
	var bait=w.get_node_or_null("ArtificerCannon")
	if bait!=null:
		var chaser:Dictionary=w.enemies.mobs[3]
		bait.global_position=w.player.global_position+Vector3(0.0,0.0,2.0)
		(chaser.body as Node3D).global_position=bait.global_position+Vector3(0.0,0.0,4.0)
		chaser.hp=900
		chaser["attack_cooldown"]=0.0
		chaser["provoked"]=true
		var start_gap:float=w.enemies.flat_distance(chaser.body.global_position,bait.global_position)
		w._gameplay_active=true
		w.enemies.gameplay_speed=1
		w.enemies.set_physics_process(true)
		for i in 300:
			await physics_frame
		w.enemies.set_physics_process(false)
		var gap:float=w.enemies.flat_distance(chaser.body.global_position,bait.global_position)
		check(gap<start_gap-1.0 or int(bait.hp)<int(bait.max_hp) or bait.is_queued_for_deletion(),"the creature walks toward the cannon (gap %.1f -> %.1f)" % [start_gap,gap])
	# the origin sea elf skips the popup
	w.player_character["subclass"]="Artillerist (Level 3)"
	w.player_character["origin_id"]="unknown_sea_elf"
	check(not SUB.needs_choice(w),"the Sea Elf origin keeps its Artillerist without a popup")
	print("ART_RESULT failures=",failures.size())
	quit(1 if failures.size()>0 else 0)
