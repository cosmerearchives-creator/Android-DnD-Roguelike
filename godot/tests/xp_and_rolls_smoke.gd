extends SceneTree
## Experience is half of the Monster Manual amount (rounded up), and an
## attack is decided by its roll when it is made: moving afterwards changes nothing.
const SHIFTER=preload("res://predefined_shifter.gd")
const EXPEDITION=preload("res://expedition_progress.gd")
const PROGRESSION=preload("res://progression_rules.gd")
var failures:Array[String]=[]
func _initialize()->void:call_deferred("run")
func check(ok:bool,why:String)->void:
	if not ok:failures.append(why);printerr("XP_ROLLS_FAIL ",why)
func run()->void:
	for pair in [[0,0],[1,1],[10,5],[25,13],[50,25],[100,50],[450,225],[451,226]]:
		check(PROGRESSION.scaled_xp(pair[0])==pair[1],"%d xp scales to %d, got %d" % [pair[0],pair[1],PROGRESSION.scaled_xp(pair[0])])
	var hero=ConfigFile.new()
	SHIFTER.write(hero)
	hero.set_value("hero","generation","xp-rolls-test")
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
	# A kill is worth a tenth: a kobold (25) gives 3.
	var owner:String=w._combat_owner_key()
	PROGRESSION.start_mission(owner)
	PROGRESSION.award(w,25)
	check(PROGRESSION.xp(owner)==13,"a kobold kill awards 13 xp, got %d" % PROGRESSION.xp(owner))
	# Player attack: resolved on the press.
	w.set_physics_process(false)
	w.enemies.set_physics_process(false)
	var mob:Dictionary=w.enemies.mobs[0]
	var body:CharacterBody3D=mob.body
	body.global_position=w.player.global_position+Vector3(1.0,0,0)
	mob.hp=500
	mob["awareness"]="aware"
	w.locked_target=body
	w.lock_enabled=true
	w.player_actions=w.ACTIONS.initial()
	var swing:Dictionary={"weapon":"longsword","attack_bonus":100,"damage_dice":2,"damage_sides":6,"damage_bonus":3,"attack_type":"slashing","melee":true}
	var hp_before:int=int(mob.hp)
	var outcome:Dictionary={}
	for tries in 30:
		outcome=w.enemies.damage_target(body,swing.duplicate())
		if bool(outcome.hit):break
	check(bool(outcome.hit) and str(outcome.get("roll_text","")).begins_with("rolled"),"the attack reports its roll: "+str(outcome.get("roll_text","")))
	var hp_after:int=int(mob.hp)
	# Walk away afterwards: nothing more happens to either side.
	body.global_position=w.player.global_position+Vector3(30.0,0,0)
	for i in 30:await process_frame
	check(int(mob.hp)==hp_after and hp_after<hp_before,"hit points settle on the roll, not on later movement")
	# Enemy attack: the roll lands the moment the attack starts, even if the player steps away.
	body.global_position=w.player.global_position+Vector3(0.8,0,0)
	w.player_hp=w.player_max_hp
	mob["attack_cooldown"]=0.0
	var before:int=w.player_hp
	var attacked:bool=false
	for tries in 60:
		mob["attack_cooldown"]=0.0
		mob["actions"]=w.ACTIONS.initial()
		w.enemies._enemy_attack(mob)
		if w.player_hp<before:attacked=true;break
	check(attacked,"an enemy attack that hits lands immediately")
	check(w.enemies.last_attack_roll_text.begins_with("rolled"),"the enemy's roll is reported: "+w.enemies.last_attack_roll_text)
	var after_hit:int=w.player_hp
	w.player.global_position+=Vector3(-20,0,0)
	for i in 30:await process_frame
	check(w.player_hp==after_hit,"stepping away afterwards does not undo or add damage")
	# Level 3 at 900 XP, and the mana pool grows with it.
	check(PROGRESSION.level_for(299)==1 and PROGRESSION.level_for(300)==2 and PROGRESSION.level_for(899)==2 and PROGRESSION.level_for(900)==3,"levels at 300 and 900 XP")
	check(PROGRESSION.full_caster_mana(1)==2 and PROGRESSION.full_caster_mana(2)==3 and PROGRESSION.full_caster_mana(3)==4,"full caster mana 2, 3, 4")
	check(PROGRESSION.paladin_mana(2)==2 and PROGRESSION.paladin_mana(3)==3,"paladin mana 2, 3")
	print("XP_ROLLS_RESULT failures=",failures.size())
	quit(1 if failures.size()>0 else 0)
