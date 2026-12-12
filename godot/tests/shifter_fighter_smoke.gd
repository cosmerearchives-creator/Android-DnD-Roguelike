extends SceneTree
## A newly made Shifter Fighter in the hub: class, hit points, armor, unarmed fighting, shifting bite, saved party record.
const SHIFTER=preload("res://predefined_shifter.gd")
const ROSTER=preload("res://hub_party_roster.gd")
var failures:Array[String]=[]
func _initialize()->void:call_deferred("run")
func check(ok:bool,why:String)->void:
	if not ok:failures.append(why);printerr("FIGHTER_FAIL ",why)
func run()->void:
	var hero:=ConfigFile.new()
	SHIFTER.write(hero,SHIFTER.BASE,"Fighter","Unarmed Fighting")
	hero.set_value("hero","spell_rules","2014")
	hero.set_value("hero","generation","shifter-fighter-test")
	hero.save("user://hero.cfg")
	var rig:=ConfigFile.new()
	rig.set_value("hero","legacy_model_migrated",true)
	rig.save("user://actual_gameplay_rigs.cfg")
	change_scene_to_file("res://world_hub.tscn")
	for i in 900:
		await process_frame
		if current_scene!=null and "_gameplay_started_once" in current_scene and current_scene._gameplay_started_once:break
	var w:=current_scene
	if w==null or not "_hero_class" in w:
		check(false,"the hub loaded");quit(1);return
	check(w._hero_class=="Fighter","class kept in the world: "+str(w._hero_class))
	check(w.player_max_hp==11,"11 HP at level 1, has %d" % w.player_max_hp)
	check(w._current_player_ac()==13,"AC 10 + DEX, has %d" % w._current_player_ac())
	var ids:Array[String]=[]
	for item in w._action_definitions():ids.append(str(item.get("id","")))
	check("Shifting" in ids and "Second Wind" in ids and "Unarmed Strike" in ids,"actions: "+str(ids))
	check("Martial Arts Bonus Strike" not in ids,"no Monk actions")
	var fist:Dictionary=preload("res://fighter_features.gd").unarmed(w,true)
	check(int(fist.damage_dice)==1 and int(fist.damage_sides)==8 and int(fist.damage_bonus)==1 and int(fist.attack_bonus)==3,"1d8 + STR with empty hands: "+str(fist))
	w.player_actions=w.ACTIONS.initial()
	w.origin_actions._shift_command("Shifting")
	check(not w.shifter_shift.is_empty(),"shifting starts")
	ids.clear()
	for item in w._action_definitions():ids.append(str(item.get("id","")))
	check("Longtooth Bite" in ids,"the bite opens while shifted")
	check(str(ROSTER.hero("unknown_shifter").get("class",""))=="Fighter","the hub party remembers the class")
	check(w.get_node_or_null("SpellChoice")==null,"a Fighter is never asked for spells")
	print("FIGHTER_RESULT failures=",failures.size())
	quit(1 if failures.size()>0 else 0)
