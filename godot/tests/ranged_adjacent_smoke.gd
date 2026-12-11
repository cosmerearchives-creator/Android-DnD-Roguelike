extends SceneTree
## 2014 rule: a ranged attack roll has disadvantage when a hostile creature that
## can see you and can act is within 5 feet. Checks the player's side (weapons and
## spell attacks share one test) and the enemy archers' and casters' side.
const SHIFTER=preload("res://predefined_shifter.gd")
const EXPEDITION=preload("res://expedition_progress.gd")
var failures:Array[String]=[]
func _initialize()->void:call_deferred("run")
func check(ok:bool,why:String)->void:
	if not ok:failures.append(why);printerr("RANGED_ADJACENT_FAIL ",why)
func run()->void:
	var hero=ConfigFile.new()
	SHIFTER.write(hero)
	hero.set_value("hero","generation","ranged-adjacent-test")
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
	var mob:Dictionary=w.enemies.mobs[0]
	var body:CharacterBody3D=mob.body
	var here:Vector3=w.player.global_position
	body.global_position=here+Vector3(1.2,0,0)
	mob["awareness"]="aware"
	mob["player_detected"]=true
	mob["spotted_by_player"]=true
	# Player side.
	check(w.enemies.mob_can_see_player(mob),"test kobold can see the player")
	check(w._has_adjacent_ranged_threat(),"player's ranged attacks are pressed by a kobold 4 feet away")
	body.global_position=here+Vector3(1.9,0,0)
	check(not w._has_adjacent_ranged_threat(),"a kobold 6 feet away does not press the player")
	body.global_position=here+Vector3(1.2,0,0)
	w.enemies.apply_target_condition(body,"stunned","test")
	check(not w._has_adjacent_ranged_threat(),"a stunned kobold cannot act, so it does not press the player")
	w.enemies.clear_target_condition(body,"stunned","test")
	check(w._has_adjacent_ranged_threat(),"pressure returns once the kobold can act again")
	# Enemy side.
	check(not w.enemies._ranged_attack_pressed(mob),"a melee creature is not a ranged attacker")
	mob.stats["ranged_attack"]=true
	check(w.enemies._ranged_attack_pressed(mob),"an archer or caster with the player 4 feet away has disadvantage")
	body.global_position=here+Vector3(1.9,0,0)
	check(not w.enemies._ranged_attack_pressed(mob),"an archer 6 feet away shoots normally")
	body.global_position=here+Vector3(1.2,0,0)
	w.enemies.player_conditions=w.CONDITIONS.add_condition(w.enemies.player_conditions,"stunned","test",60.0)
	check(not w.enemies._ranged_attack_pressed(mob),"a stunned player cannot press the archer")
	print("RANGED_ADJACENT_RESULT failures=",failures.size())
	quit(1 if failures.size()>0 else 0)
