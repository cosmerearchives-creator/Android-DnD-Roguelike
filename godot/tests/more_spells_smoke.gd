extends SceneTree
## Every spell added with 2014 spell selection, cast in a real area.
const SHIFTER=preload("res://predefined_shifter.gd")
const EXPEDITION=preload("res://expedition_progress.gd")
const SECOND=preload("res://second_level_spells.gd")
const M=preload("res://more_spells.gd")
const RACIAL=preload("res://racial_powers.gd")
const PICKER=preload("res://spell_picker.gd")
const LOADOUT=preload("res://spell_loadout.gd")
var failures:Array[String]=[]
var w
func _initialize()->void:call_deferred("run")
func check(ok:bool,why:String)->void:
	if not ok:failures.append(why);printerr("MORE_FAIL ",why)
func ids()->Array[String]:
	var out:Array[String]=[]
	for item in w._action_definitions():out.append(str(item.get("id","")))
	return out
func mob_at(index:int,offset:Vector3,weak:bool=true)->Dictionary:
	var mob:Dictionary=w.enemies.mobs[index]
	(mob.body as Node3D).global_position=w.player.global_position+offset
	mob.hp=900
	mob.stats=(mob.stats as Dictionary).duplicate(true)
	mob.stats["ac"]=1
	for ability in ["strength","dexterity","constitution","wisdom","charisma"]:mob.stats[ability]=-60 if weak else 60
	mob.stats["intelligence"]=-60 if weak else 60
	mob.stats["saving_throws"]={}
	mob.stats["hp"]=900
	mob["conditions"]=[]
	for key in ["pacified","reduced","enfeebled","command_active"]:mob.erase(key)
	return mob
func clear()->void:
	if not w.player_concentration.is_empty():w.end_concentration()
	await create_timer(0.7).timeout
	w.player_actions=w.ACTIONS.initial()
	w.player_conditions=[]
	w.class_spell_effects.clear()
	w.rest_state["resources"]["mana"]={"max":4,"remaining":4,"recharge":"long"}
	w.player_hp=maxi(1,w.player_max_hp)
func cast(id:String,mana:int)->void:
	await clear()
	SECOND.use(w,id)
	var left:int=w.CLASS_CASTING.remaining(w.rest_state,"mana")
	check(left==4-mana,"%s costs %d mana (left %d)" % [id,mana,left])
func ticker(spell:String)->Node:
	return w.get_node_or_null("Spell_"+spell.validate_node_name().replace(" ",""))
func step(spell:String)->void:
	var t:=ticker(spell)
	if t!=null:t._process(6.1/maxf(0.01,float(w.enemies.gameplay_speed)))
func has(mob:Dictionary,condition:String)->bool:
	return w.CONDITIONS.has_condition(mob.get("conditions",[]),condition)
func run()->void:
	var hero=ConfigFile.new()
	SHIFTER.write(hero)
	hero.set_value("hero","generation","more-spells-test")
	hero.save("user://hero.cfg")
	EXPEDITION.set_current_floor(1)
	change_scene_to_file("res://sewer_area.tscn")
	for i in 500:
		await process_frame
		if current_scene!=null and current_scene.scene_file_path=="res://sewer_area.tscn" and current_scene.quest_controller!=null and current_scene._gameplay_started_once:
			w=current_scene
			break
	if w==null:check(false,"world ready");quit(1);return
	w.set_physics_process(false)
	w.enemies.set_physics_process(false)
	w.enemies.gameplay_speed=1
	w.player_character["scores"]={"STR":14,"DEX":14,"CON":14,"INT":16,"WIS":16,"CHA":16}
	w.player_character["level"]=3
	w.player_character["all_spells"]=true
	w._hero_class="Wizard"
	w.player_character["subclass"]="School of Evocation"
	var l:=ids()
	for name in ["Charm Person","Color Spray","Silent Image","Tasha's Hideous Laughter","Blur","Cloud of Daggers","Mirror Image","Enlarge/Reduce: Enlarge","Rope Trick"]:check(name in l,"wizard lists "+name)
	var ahead:Vector3=w.player.global_transform.basis.z
	ahead.y=0.0
	ahead=ahead.normalized()
	var start:Vector3=w.player.global_position
	for i in w.enemies.mobs.size():
		if i>1:(w.enemies.mobs[i].body as Node3D).global_position=start+Vector3(300+i*5,0,300)
	var foe:=mob_at(0,ahead*1.5)
	var other:=mob_at(1,ahead*200.0)
	w.locked_target=foe.body
	await cast("Charm Person",1)
	check(has(foe,"charmed") and foe.has("pacified"),"Charm Person charms")
	w.enemies.damage_target(foe.body,{"automatic_hit":true,"damage_dice":1,"damage_sides":4,"damage_bonus":1,"attack_type":"fire"})
	check(not foe.has("pacified") and not has(foe,"charmed"),"harm breaks the charm")
	foe=mob_at(0,ahead*1.5)
	foe.hp=3
	await cast("Color Spray",1)
	check(has(foe,"blinded"),"Color Spray blinds the weak")
	foe=mob_at(0,ahead*1.5)
	await cast("Silent Image",1)
	check(w.get_node_or_null("SilentImage")!=null and w.get_node("SilentImage").global_position.distance_to(w.player.global_position+ahead*13.7)<2.5,"Silent Image stands ahead")
	foe.stats["intelligence"]=10
	await cast("Tasha's Hideous Laughter",1)
	check(has(foe,"incapacitated") and has(foe,"prone"),"Hideous Laughter fells the target")
	w.end_concentration()
	await create_timer(0.8).timeout
	check(not has(foe,"incapacitated"),"and stops with concentration")
	foe=mob_at(0,ahead*1.5)
	await cast("Blindness/Deafness",2)
	check(has(foe,"blinded"),"Blindness")
	await cast("Blur",2)
	check(M.blurred(w,foe),"Blur is up")
	foe=mob_at(0,ahead*1.5)
	await cast("Cloud of Daggers",2)
	check(int(foe.hp)<900 and w.get_node_or_null("CloudOfDaggers")!=null,"Cloud of Daggers cuts at once")
	await cast("Continual Flame",2)
	check(w.class_effect_active("Continual Flame"),"Continual Flame burns")
	foe=mob_at(0,ahead*1.5)
	await cast("Crown of Madness",2)
	other=mob_at(1,ahead*1.5+Vector3(0.4,0,0))
	for i in 12:
		if int(other.hp)<900 or ticker("Crown of Madness")==null:break
		step("Crown of Madness")
	check(int(other.hp)<900,"a crowned creature strikes its ally")
	other=mob_at(1,ahead*200.0)
	foe=mob_at(0,ahead*1.5)
	await cast("Darkness",2)
	check(M.darkened(w,foe.body.global_position) and M.darkness_blocks(w,w.player.global_position-ahead*30.0+Vector3.UP,w.player.global_position+ahead*30.0+Vector3.UP),"Darkness covers the target and blocks sight")
	await cast("Darkvision",2)
	check("darkvision" in w.player_racial_profile.get("traits",[]) or w.class_effect_active("Darkvision"),"Darkvision")
	await cast("Enlarge/Reduce: Enlarge",2)
	check(M.check_advantage(w,"STR"),"Enlarge gives Strength advantage")
	var blow:={"weapon":"mace","attack_bonus":3,"damage_bonus":0,"melee":true}
	M.modify_strike(w,blow,foe.body)
	check(blow.has("bonus_damage"),"Enlarge adds a die to weapon hits")
	await cast("Enlarge/Reduce: Reduce",2)
	check(foe.has("reduced"),"Reduce shrinks the target")
	w.end_concentration()
	await create_timer(0.8).timeout
	check(not foe.has("reduced"),"Reduce ends")
	var before:Vector3=foe.body.global_position
	await cast("Gust of Wind",2)
	step("Gust of Wind")
	check(foe.body.global_position.distance_to(before)>0.2,"Gust of Wind pushes (%.2f)" % foe.body.global_position.distance_to(before))
	foe=mob_at(0,ahead*1.5)
	await cast("Magic Weapon",2)
	blow={"weapon":"mace","attack_bonus":3,"damage_bonus":0,"melee":true}
	M.modify_strike(w,blow,foe.body)
	check(int(blow.attack_bonus)==4 and int(blow.damage_bonus)==1,"Magic Weapon +1")
	foe=mob_at(0,ahead*3.0)
	await cast("Melf's Acid Arrow",2)
	check(int(foe.hp)<900,"Acid Arrow burns even on a miss")
	await cast("Mirror Image",2)
	check(int(w.get_meta("mirror_images",0))==3 and w.player.get_node_or_null("MirrorImages")!=null,"three copies")
	M.break_copy(w);M.break_copy(w);M.break_copy(w)
	check(not w.class_effect_active("Mirror Image"),"the last copy ends it")
	foe=mob_at(0,ahead*3.0)
	await cast("Phantasmal Force",2)
	step("Phantasmal Force")
	check(int(foe.hp)<900,"Phantasmal Force hurts each round")
	var weakened:=false
	for i in 12:
		foe=mob_at(0,ahead*3.0)
		await cast("Ray of Enfeeblement",2)
		if foe.has("enfeebled"):weakened=true;break
	check(weakened and M.enemy_damage(w.rng,foe,10,false)==5,"Ray of Enfeeblement halves blows")
	foe=mob_at(0,ahead*3.0)
	await cast("Suggestion",2)
	check(str(foe.get("command_active",""))=="Flee","Suggestion sends it away")
	# Rope Trick lets you rest with an enemy at your side.
	foe=mob_at(0,ahead*1.5)
	await clear()
	check(not w._rest_safe(),"an enemy beside you prevents rest")
	w.class_spell_effects["Rope Trick"]=3600.0
	w._begin_rest("short")
	check(w.rest_recovery._short_rest_in_progress,"Rope Trick: a short rest beside an enemy")
	w.advance_wait(10.0)
	# ---- Cleric ----
	w._hero_class="Cleric"
	w.player_character["subclass"]="War Domain"
	l=ids()
	check("Calm Emotions" in l and "Silence" in l and "Enhance Ability: Cat's Grace" in l and not "Blur" in l,"cleric list")
	foe=mob_at(0,ahead*2.0)
	await cast("Calm Emotions",2)
	check(foe.has("pacified") or not M.extra().humanoid(w,foe.body),"Calm Emotions calms humanoids")
	await cast("Enhance Ability: Cat's Grace",2)
	check(M.check_advantage(w,"DEX") and not M.check_advantage(w,"STR"),"Cat's Grace helps Dexterity only")
	await cast("Silence",2)
	check(M.silenced(w,foe.body.global_position),"Silence covers the target")
	await cast("Detect Evil and Good",1)
	w._hero_class="Paladin"
	w.player_character["subclass"]="Oath of Devotion"
	await cast("Heroism",1)
	check(w.player_temp_hp>=3,"Heroism gives temporary HP")
	for smite in ["Searing Smite","Thunderous Smite","Wrathful Smite"]:
		foe=mob_at(0,ahead*1.5)
		await cast(smite,1)
		check(str(w.get_meta("spell_smite",""))==smite,smite+" is readied")
		w._resolve_player_strike(foe.body,{"weapon":"mace","attack_bonus":60,"damage_dice":1,"damage_sides":6,"damage_bonus":0,"attack_type":"bludgeoning","melee":true})
		if w.has_meta("spell_smite"):w._resolve_player_strike(foe.body,{"weapon":"mace","attack_bonus":60,"damage_dice":1,"damage_sides":6,"damage_bonus":0,"attack_type":"bludgeoning","melee":true})
		check(not w.has_meta("spell_smite") and int(foe.hp)<899,smite+" lands")
		if smite=="Thunderous Smite":check(has(foe,"prone"),"it knocks down")
		if smite=="Wrathful Smite":check(has(foe,"frightened"),"it frightens")
	# ---- Artificer ----
	w._hero_class="Artificer"
	w.player_character["subclass"]="Artillerist (Level 3)"
	foe=mob_at(0,ahead*3.0)
	await cast("Catapult",1)
	check(int(foe.hp)<900,"Catapult")
	foe=mob_at(0,ahead*3.0)
	await cast("Tasha's Caustic Brew",1)
	step("Tasha's Caustic Brew")
	check(int(foe.hp)<900,"Caustic Brew burns")
	foe=mob_at(0,ahead*3.0)
	var hit:=false
	for i in 8:
		await cast("Thorn Whip",0)
		if int(foe.hp)<900:hit=true;break
	check(hit,"Thorn Whip")
	await cast("Dancing Lights",0)
	check(w.get_node_or_null("DancingLights")!=null,"Dancing Lights")
	w.end_concentration()
	for i in w.enemies.mobs.size():(w.enemies.mobs[i].body as Node3D).global_position=start+Vector3(300+i*5,0,300)
	w.locked_target=null
	await cast("Snare",1)
	check(w.get_node_or_null("SnareTrap")!=null,"Snare laid")
	foe=mob_at(0,Vector3(0.3,0,0))
	step("Snare")
	check(has(foe,"restrained"),"Snare catches")
	# ---- Racial powers ----
	w._hero_class="Paladin"
	w.player_character["race"]="Aasimar"
	w.player_character["subrace"]="Fallen Aasimar"
	check("Necrotic Shroud" in ids(),"the Fallen Aasimar lists Necrotic Shroud")
	await clear()
	foe=mob_at(0,ahead*1.5)
	w._execute_action_direct("Necrotic Shroud")
	check(w.class_effect_active("Necrotic Shroud"),"Necrotic Shroud is on")
	blow={"weapon":"mace","attack_bonus":3,"damage_bonus":0,"melee":true}
	RACIAL.modify_strike(w,blow)
	check(blow.has("bonus_damage") and int(blow.bonus_damage[0][3])==3,"+level necrotic damage")
	w.player_character["race"]="Tiefling"
	w.player_character["subrace"]="Asmodeus Tiefling"
	w._hero_class="Cleric"
	check("Hellish Rebuke" in ids() and RACIAL.infernal_rebuke_ready(w),"Tieflings have Hellish Rebuke at level 3")
	# ---- The picker ----
	w.player_character.erase("all_spells")
	w._hero_class="Wizard"
	w.player_character["subclass"]="School of Evocation"
	w.player_character["race"]="Gnome"
	w.player_character["subrace"]="Forest Gnome"
	check(LOADOUT.needs_choice(w),"a wizard with no picks must choose")
	PICKER.offer_if_needed(w)
	var box=w.get_node_or_null("SpellChoice")
	check(box!=null and w.get_tree().paused,"the window opens and pauses")
	check(box.find_child("Done",true,false).disabled,"it cannot be confirmed empty")
	PICKER.toggle(w,"cantrips","Chill Touch")
	PICKER.fill(w)
	await process_frame
	await process_frame
	check(not box.find_child("Done",true,false).disabled,"filled, it can be confirmed")
	PICKER.confirm(w)
	check(not LOADOUT.needs_choice(w) and "Chill Touch" in w.CLASS_CASTING.available_spells("Wizard",w.player_character) and not w.get_tree().paused,"picks are kept")
	w.player_character.erase("spell_picks")
	LOADOUT.apply(w)
	check("Chill Touch" in w.CLASS_CASTING.available_spells("Wizard",w.player_character),"and saved")
	w.player_character["level"]=1
	check(not LOADOUT.needs_choice(w),"a level-1 mission asks nothing again")
	print("MORE_RESULT failures=",failures.size())
	quit(1 if failures.size()>0 else 0)
