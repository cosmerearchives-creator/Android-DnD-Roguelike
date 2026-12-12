extends SceneTree
## Wizard arcane traditions: the choice popup, Arcane Ward, Portent, Hypnotic Gaze, Grim Harvest.
const SHIFTER=preload("res://predefined_shifter.gd")
const EXPEDITION=preload("res://expedition_progress.gd")
const PROGRESSION=preload("res://progression_rules.gd")
const SUB=preload("res://subclass_choice.gd")
const SCHOOL=preload("res://wizard_school.gd")
var failures:Array[String]=[]
func _initialize()->void:call_deferred("run")
func check(ok:bool,why:String)->void:
	if not ok:failures.append(why);printerr("WIZARD_FAIL ",why)
func mob_far(w)->Dictionary:
	var mob:Dictionary=w.enemies.mobs[1]
	(mob.body as Node3D).global_position=w.player.global_position+w.player.global_transform.basis.z*8.0
	mob.hp=500
	return mob
func ids(w)->Array[String]:
	var out:Array[String]=[]
	for item in w._action_definitions():out.append(str(item.get("id","")))
	return out
func run()->void:
	var hero=ConfigFile.new()
	SHIFTER.write(hero)
	hero.set_value("hero","generation","wizard-school-test")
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
	w._hero_class="Wizard"
	w.player_character["all_spells"]=true
	w.player_character["scores"]={"STR":10,"DEX":14,"CON":14,"INT":16,"WIS":10,"CHA":8}
	w.player_character["level"]=1
	w.player_character["subclass"]=""
	check(not SUB.needs_choice(w),"level 1 wizard has no choice yet")
	w.player_character["level"]=2
	check(SUB.needs_choice(w),"level 2 wizard must choose a school")
	SUB.offer_if_needed(w)
	check(w.get_node_or_null("SubclassChoice")!=null,"the school popup opens")
	SUB.choose(w,"School of Abjuration")
	check(w.get_node_or_null("SubclassChoice")==null and w.player_character.subclass=="School of Abjuration","choosing closes the popup and applies the school")
	check(SCHOOL.SCHOOLS.size()==8,"all eight schools are offered")
	PROGRESSION.fit_rest_state(w.rest_state,"Wizard",2)
	w.CLASS_CASTING.register_resources("Wizard",w.player_character.scores,w.rest_state,{"level":2,"class":"Wizard"})
	# Arcane Ward
	var mana_before:int=w.CLASS_CASTING.remaining(w.rest_state,"mana")
	var cast:int=w._spend_casting_slot("Mage Armor")
	check(cast==1 and SCHOOL.ward(w).hp==SCHOOL.ward_max(w) and SCHOOL.ward_max(w)==7,"abjuration spell raises a ward of 2x level + INT (7)")
	w.player_hp=w.player_max_hp
	var hp:int=w.player_hp
	w._on_enemy_attack("Goblin",true,5,"Claws",Vector3.INF)
	check(w.player_hp==hp and SCHOOL.ward(w).hp==2,"the ward soaks a 5 damage hit")
	w._on_enemy_attack("Goblin",true,5,"Claws",Vector3.INF)
	check(w.player_hp==hp-3 and SCHOOL.ward(w).hp==0,"extra damage passes through")
	if w.CLASS_CASTING.remaining(w.rest_state,"mana")>0:w._spend_casting_slot("Shield")
	check(SCHOOL.ward(w).hp==2,"a later abjuration spell mends the ward by twice its level")
	# Divination: Portent
	w.player_character["subclass"]="School of Divination"
	SCHOOL.register(w.rest_state,2,"School of Divination")
	check(SCHOOL.portent_dice(w).size()==2 and ("Portent" in ids(w)),"divination has two portent dice and the action")
	var best:int=int(SCHOOL.portent_dice(w).max())
	SCHOOL.use(w,"Portent")
	check(w.has_meta("portent_roll") and int(w.get_meta("portent_roll"))==best and SCHOOL.portent_dice(w).size()==1,"Portent sets aside the best die")
	var foe:Dictionary=w.enemies.mobs[0]
	foe.stats["ac"]=15
	foe.hp=500
	foe.stats["hp"]=500
	var strike:Dictionary={"attack_bonus":0,"damage_dice":1,"damage_sides":4,"damage_bonus":0,"attack_type":"bludgeoning","melee":true,"conditions":[],"forced_roll":20}
	check(bool(w.enemies.damage_target(foe.body,strike).hit),"a foretold 20 always hits")
	strike["forced_roll"]=2
	check(not bool(w.enemies.damage_target(foe.body,strike).hit),"a foretold 2 misses AC 15")
	w.set_meta("portent_roll",20)
	w.player_combat.divine_smite_armed=false
	check(SCHOOL.take_portent_roll(w)==20 and not w.has_meta("portent_roll"),"the die is used once")
	# Enchantment: Hypnotic Gaze
	w.player_character["subclass"]="School of Enchantment"
	check("Hypnotic Gaze" in ids(w),"enchantment lists Hypnotic Gaze")
	(foe.body as Node3D).global_position=w.player.global_position+Vector3(1.0,0.0,0.0)
	foe.stats["wisdom"]=1
	foe.hp=500
	foe.stats["hp"]=500
	w.player_actions=w.ACTIONS.initial()
	w.locked_target=foe.body
	var gazed:=false
	for i in 25:
		w.player_actions=w.ACTIONS.initial()
		foe["conditions"]=[]
		SCHOOL.use(w,"Hypnotic Gaze")
		if w.CONDITIONS.has_condition(foe.conditions,"incapacitated"):gazed=true;break
	check(gazed,"Hypnotic Gaze can charm and incapacitate a target")
	if gazed:
		w.enemies.damage_target(foe.body,{"attack_bonus":100,"damage_dice":1,"damage_sides":1,"damage_bonus":0,"attack_type":"bludgeoning","melee":true,"conditions":[]})
		check(not w.CONDITIONS.has_condition(foe.conditions,"incapacitated"),"damage ends Hypnotic Gaze")
	# Necromancy: Grim Harvest
	w.player_character["subclass"]="School of Necromancy"
	w.player_hp=1
	SCHOOL.on_spell_kill(w,"Inflict Wounds",1,foe.body,false)
	check(w.player_hp==4,"Grim Harvest heals 3x for a necromancy spell (got %d)" % w.player_hp)
	w.player_hp=1
	SCHOOL.on_spell_kill(w,"Magic Missile",1,foe.body,false)
	check(w.player_hp==3,"2x for another school")
	w.player_hp=1
	SCHOOL.on_spell_kill(w,"Inflict Wounds",1,foe.body,true)
	check(w.player_hp==1,"nothing from undead")
	# Conjuration: Minor Conjuration
	w.player_character["subclass"]="School of Conjuration"
	check("Minor Conjuration" in ids(w),"conjuration lists Minor Conjuration")
	w.player_actions=w.ACTIONS.initial()
	SCHOOL.use(w,"Minor Conjuration")
	var crate=w.get_node_or_null("ConjuredCrate")
	check(crate!=null and crate is StaticBody3D,"a crate is conjured")
	# Illusion: Minor Illusion
	w.player_character["subclass"]="School of Illusion"
	var il:=ids(w)
	check("Minor Illusion: Sound and Image" in il and "Minor Illusion: Sound" in il,"illusion lists the improved illusion")
	var watcher:Dictionary=mob_far(w)
	w.player_actions=w.ACTIONS.initial()
	watcher["awareness"]="unaware"
	watcher.erase("last_known")
	SCHOOL.use(w,"Minor Illusion: Sound and Image")
	check(watcher.has("last_known") and str(watcher.awareness)!="unaware","a creature near the illusion goes to investigate")
	check(w.get_node_or_null("MinorIllusion")!=null,"the image appears")
	# Evocation: Sculpt Spells
	w.player_character["subclass"]="School of Evocation"
	var hit_mob:Dictionary=w.enemies.mobs[0]
	var spared:Dictionary=w.enemies.mobs[1]
	for pair in [[hit_mob,Vector3(1.8,0.0,0.0)],[spared,Vector3(1.8,0.0,0.4)]]:
		(pair[0].body as Node3D).global_position=w.player.global_position+pair[1]
		pair[0].hp=500
		pair[0].stats["hp"]=500
		pair[0].stats["dexterity"]=1
		pair[0]["conditions"]=[]
	w.enemies.apply_target_condition(spared.body,"charmed","Hypnotic Gaze",60.0)
	w.locked_target=hit_mob.body
	w.player_actions=w.ACTIONS.initial()
	w.spell_effects._cast_self_area("Burning Hands",Vector2(1.0,0.0),1)
	check(int(hit_mob.hp)<500 and int(spared.hp)==500,"Sculpt Spells spares a charmed creature (hp %d / %d)" % [int(hit_mob.hp),int(spared.hp)])
	w.player_character["subclass"]="School of Abjuration"
	w.player_actions=w.ACTIONS.initial()
	w.spell_effects._cast_self_area("Burning Hands",Vector2(1.0,0.0),1)
	check(int(spared.hp)<500,"other schools do not spare it")
	# Ward and portent reset on a long rest
	w.player_character["subclass"]="School of Abjuration"
	SCHOOL.ward(w).hp=5
	SCHOOL.ward(w).made=true
	SCHOOL.on_long_rest(w)
	check(SCHOOL.ward(w).hp==0 and not bool(SCHOOL.ward(w).made),"a long rest drops the ward")
	# Wizard second-level spells
	w.player_character["level"]=3
	w.player_character["subclass"]="School of Evocation"
	var l3:=ids(w)
	check("Scorching Ray" in l3 and "Flaming Sphere" in l3 and not ("Spiritual Weapon" in l3),"a level 3 wizard has Scorching Ray and Flaming Sphere only")
	print("WIZARD_RESULT failures=",failures.size())
	quit(1 if failures.size()>0 else 0)
