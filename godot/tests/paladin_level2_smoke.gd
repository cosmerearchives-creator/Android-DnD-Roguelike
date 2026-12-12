extends SceneTree
## Paladin level 2: spellcasting from the mana pool, Great Weapon Fighting,
## and the Divine Smite toggle (2d8 radiant, +1d8 undead/fiend, doubled on a crit).
const SHIFTER=preload("res://predefined_shifter.gd")
const EXPEDITION=preload("res://expedition_progress.gd")
const PROGRESSION=preload("res://progression_rules.gd")
var failures:Array[String]=[]
func _initialize()->void:call_deferred("run")
func check(ok:bool,why:String)->void:
	if not ok:failures.append(why);printerr("PALADIN_L2_FAIL ",why)
func run()->void:
	var hero=ConfigFile.new()
	SHIFTER.write(hero)
	hero.set_value("hero","generation","paladin-l2-test")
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
	var CAST=w.CLASS_CASTING
	check(CAST.available_spells("Paladin",{"level":1}).is_empty(),"level 1 paladin has no spells")
	var spells:Array=CAST.available_spells("Paladin",{"level":2,"all_spells":true})
	for name in ["Bless","Cure Wounds","Command","Shield of Faith","Divine Favor"]:
		check(name in spells,"level 2 paladin knows "+name)
	check(CAST.SPELLS.ability("Paladin")=="CHA","paladin casts with Charisma")
	w._hero_class="Paladin"
	w.player_character["all_spells"]=true
	w.player_character["level"]=2
	PROGRESSION.fit_rest_state(w.rest_state,"Paladin",2)
	check(CAST.remaining(w.rest_state,CAST.MANA)==2,"level 2 paladin gets 2 mana")
	check(w._fighter_style()=="Great Weapon Fighting","paladin fighting style is Great Weapon Fighting")
	var ids:Array[String]=[]
	for item in w._action_definitions():ids.append(str(item.get("id","")))
	check("Divine Smite" in ids and "Bless" in ids,"actions list Divine Smite and paladin spells")
	w.player_character["level"]=1
	ids.clear()
	for item in w._action_definitions():ids.append(str(item.get("id","")))
	check(not ("Divine Smite" in ids) and w._fighter_style()=="","level 1 paladin has neither smite nor a fighting style")
	w.player_character["level"]=2
	var before_action:String=w.active_combat_action
	w._select_combat_action("Divine Smite")
	check(w.player_combat.divine_smite_armed and w.active_combat_action==before_action,"selecting Divine Smite arms it without changing the active attack")
	w._select_combat_action("Divine Smite")
	check(not w.player_combat.divine_smite_armed,"selecting it again stands it down")
	# Damage: a flat 1-damage swing, so everything above 1 is smite.
	var mob:Dictionary=w.enemies.mobs[0]
	var body:CharacterBody3D=mob.body
	var plain:Dictionary={"attack_bonus":100,"damage_dice":1,"damage_sides":1,"damage_bonus":0,"attack_type":"slashing","melee":true,"conditions":[]}
	var low:int=999;var high:int=0
	for i in 40:
		mob.hp=500
		var strike:=plain.duplicate()
		strike["divine_smite"]=true
		var result:Dictionary=w.enemies.damage_target(body,strike)
		if not bool(result.hit) or bool(result.critical):continue
		check(bool(result.get("smite",false)),"smite flagged")
		low=mini(low,int(result.damage));high=maxi(high,int(result.damage))
	check(low>=3 and high<=17,"2d8 smite plus 1 weapon damage stays within 3-17 (saw %d-%d)" % [low,high])
	mob.stats["creature_type"]="undead"
	low=999;high=0
	for i in 40:
		mob.hp=500
		var strike:=plain.duplicate()
		strike["divine_smite"]=true
		var result:Dictionary=w.enemies.damage_target(body,strike)
		if not bool(result.hit) or bool(result.critical):continue
		low=mini(low,int(result.damage));high=maxi(high,int(result.damage))
	check(low>=4 and high<=25,"3d8 against undead stays within 4-25 (saw %d-%d)" % [low,high])
	mob.stats["creature_type"]="humanoid"
	# End to end: a hit spends one mana and disarms; a miss spends nothing.
	var swing:Dictionary={"weapon":"longsword","attack_bonus":100,"damage_dice":1,"damage_sides":1,"damage_bonus":0,"attack_type":"slashing","melee":true}
	mob.hp=500
	w.player_combat.divine_smite_armed=true
	w.player_combat._resolve_player_strike(body,swing.duplicate())
	check(CAST.remaining(w.rest_state,CAST.MANA)==1 and not w.player_combat.divine_smite_armed,"a smiting hit spends 1 mana and disarms")
	var missed:=false
	for i in 80:
		mob.hp=500
		w.player_combat.divine_smite_armed=true
		var mana_before:int=CAST.remaining(w.rest_state,CAST.MANA)
		var miss_swing:=swing.duplicate()
		miss_swing["attack_bonus"]=-100
		if not w.player_combat._resolve_player_strike(body,miss_swing):
			missed=true
			check(CAST.remaining(w.rest_state,CAST.MANA)==mana_before and w.player_combat.divine_smite_armed,"a miss keeps the mana and the smite")
			break
	check(missed,"found a miss to test")
	# Out of mana: it cannot be armed.
	w.player_combat.divine_smite_armed=false
	CAST.spend_mana(w.rest_state,CAST.remaining(w.rest_state,CAST.MANA))
	w.player_combat.toggle_divine_smite()
	check(not w.player_combat.divine_smite_armed,"no mana, no smite")
	print("PALADIN_L2_RESULT failures=",failures.size())
	quit(1 if failures.size()>0 else 0)
