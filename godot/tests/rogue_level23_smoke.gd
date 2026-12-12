extends SceneTree
## Rogue levels 2 and 3: Cunning Action as bonus actions, Sneak Attack dice, and the
## Assassin's Assassinate against a creature that has not noticed you.
const SHIFTER=preload("res://predefined_shifter.gd")
const EXPEDITION=preload("res://expedition_progress.gd")
var failures:Array[String]=[]
func _initialize()->void:call_deferred("run")
func check(ok:bool,why:String)->void:
	if not ok:failures.append(why);printerr("ROGUE_FAIL ",why)
func ids(w)->Array[String]:
	var out:Array[String]=[]
	for item in w._action_definitions():out.append(str(item.get("id","")))
	return out
func run()->void:
	var hero=ConfigFile.new()
	SHIFTER.write(hero)
	hero.set_value("hero","origin_id","unknown_sea_elf_archer")
	hero.set_value("hero","race","Elf")
	hero.set_value("hero","subrace","Sea Elf")
	hero.set_value("hero","class","Rogue")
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
	w._hero_class="Rogue"
	w.player_character["all_spells"]=true
	w.player_character["level"]=1
	check(not ("Cunning Dash" in ids(w)),"level 1 rogue has no Cunning Action")
	w.player_character["level"]=2
	var listed:=ids(w)
	check("Cunning Dash" in listed and "Cunning Disengage" in listed and "Cunning Hide" in listed,"level 2 lists Cunning Action")
	w.player_actions=w.ACTIONS.initial()
	check(w._general_ability_available("Cunning Dash"),"Cunning Dash is available")
	w._use_general_ability("Cunning Dash")
	check(float(w.player_actions.get("bonus",0.0))>0.0 and float(w.player_actions.get("action",0.0))<=0.0 and float(w.player_actions.get("dash",0.0))>0.0,"Cunning Dash spends the bonus action, not the action, and dashes")
	check(not w._general_ability_available("Cunning Disengage"),"only one bonus action at a time")
	w.player_actions=w.ACTIONS.initial()
	w._use_general_ability("Cunning Disengage")
	check(float(w.player_actions.get("disengage",0.0))>0.0 and float(w.player_actions.get("action",0.0))<=0.0,"Cunning Disengage uses the bonus action")
	# Sneak Attack dice and Assassinate.
	var mob:Dictionary=w.enemies.mobs[0]
	var body:CharacterBody3D=mob.body
	body.global_position=w.player.global_position+Vector3(1.2,0.0,0.0)
	var plain:Dictionary={"attack_bonus":100,"damage_dice":1,"damage_sides":1,"damage_bonus":0,"attack_type":"piercing","melee":true,"conditions":[],"rogue_sneak_attack":true,"advantage":true}
	var low:=999;var high:=0
	for i in 60:
		mob.hp=900;mob["provoked"]=false
		var strike:=plain.duplicate();strike["sneak_dice"]=2
		var result:Dictionary=w.enemies.damage_target(body,strike)
		if bool(result.critical) or not bool(result.hit):continue
		low=mini(low,int(result.damage));high=maxi(high,int(result.damage))
	check(low>=3 and high<=13,"two sneak dice give 3-13 damage (saw %d-%d)" % [low,high])
	var crits:=0
	var hits:=0
	for i in 20:
		mob.hp=900;mob["provoked"]=false;mob["awareness"]="unaware"
		var strike:=plain.duplicate();strike["assassinate"]=true;strike["advantage"]=false
		var result:Dictionary=w.enemies.damage_target(body,strike)
		if bool(result.hit):hits+=1
		if bool(result.hit) and bool(result.critical) and bool(result.get("assassinate",false)):crits+=1
	check(hits>=15 and crits==hits,"Assassinate: every hit on an unaware creature is a critical, got %d/%d" % [crits,hits])
	mob.hp=900;mob["provoked"]=true;mob["awareness"]="detected"
	var alert:=plain.duplicate();alert["assassinate"]=true;alert["advantage"]=false
	var after:Dictionary=w.enemies.damage_target(body,alert)
	check(not bool(after.get("assassinate",false)),"no Assassinate against a creature that already noticed you")
	# Archetypes (level 3)
	const SUB=preload("res://subclass_choice.gd")
	w.player_character["level"]=3
	w.player_character["subclass"]=""
	w.player_character["origin_id"]="unknown_shifter"
	check(SUB.needs_choice(w),"a level 3 rogue picks an archetype")
	SUB.offer_if_needed(w)
	check(w.get_node_or_null("SubclassChoice")!=null,"the archetype popup opens")
	SUB.choose(w,"Arcane Trickster")
	check(w.player_character.subclass=="Arcane Trickster","Arcane Trickster chosen")
	w.rest_state["resources"].erase("mana")
	w.CLASS_CASTING.register_resources("Rogue",w.player_character.scores,w.rest_state,w.player_character)
	check(w.CLASS_CASTING.remaining(w.rest_state,"mana")==2,"the trickster has 2 mana")
	var spells:Array=w.CLASS_CASTING.available_spells("Rogue",w.player_character)
	check("Sleep" in spells and "Shield" in spells and "Fire Bolt" in spells,"the trickster knows its spells")
	var names:Array[String]=[]
	for item in w._action_definitions():names.append(str(item.get("id","")))
	check("Sleep" in names and "Cunning Dash" in names,"spells and cunning action both listed")
	w.player_character["subclass"]="Thief"
	check(not ("Sleep" in w.CLASS_CASTING.available_spells("Rogue",w.player_character)),"a thief has no spells")
	w.player_character["subclass"]="Assassin"
	check(not SUB.needs_choice(w),"the choice is done once made")
	w.player_character["subclass"]=""
	w.player_character["origin_id"]="unknown_sea_elf_archer"
	check(not SUB.needs_choice(w),"the Sea Elf origin keeps its Assassin")
	print("ROGUE_RESULT failures=",failures.size())
	quit(1 if failures.size()>0 else 0)
