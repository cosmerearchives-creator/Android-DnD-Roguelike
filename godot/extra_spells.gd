extends RefCounted
## Further second-level spells for Wizards and Clerics, and the Paladin's oath spells.
## Cast through the "second" action kind; each spends mana.
const WEB=preload("res://web_zone.gd")
const HUMANOID_NAMES:=["Kobold","Goblin","Hobgoblin","Bandit","Adventurer"]

static func level(game:Node)->int:
	return int(game.player_character.get("level",1))

static func mod(game:Node)->int:
	return game.CLASS_CASTING.casting_modifier(game._hero_class,game.player_character.get("scores",{}))

static func dc(game:Node)->int:
	return 8+game.CORE.proficiency_bonus(level(game))+mod(game)

static func catalog(character:Dictionary,character_class:String)->Array:
	var out:Array=[]
	var lvl:int=int(character.get("level",1))
	if lvl>=3 and character_class in ["Wizard","Cleric"]:
		out.append(_row("Hold Person","action","2","60 ft.","WIS save","Paralyzed","A humanoid within 60 ft makes a Wisdom save or is paralyzed for a minute, repeating the save each round. Concentration."))
	if lvl>=3 and character_class=="Wizard":
		out.append(_row("Misty Step","bonus","2","30 ft.","—","—","Teleport up to 30 ft in the direction you face, stopping at any obstacle."))
		out.append(_row("Shatter","action","2","60 ft.","CON save","3d8 Thunder","A thunderous burst within 60 ft hits everything within 10 ft of the point (the selected target, or 30 ft ahead). Constitution save for half."))
		out.append(_row("Invisibility","action","2","Self","—","—","Become invisible for up to an hour. It ends when you attack or cast. Concentration."))
		out.append(_row("Web","action","2","60 ft.","DEX save","Restrained","Fill an area near the target with webs. Creatures inside make a Dexterity save or are restrained, repeating Strength saves. Concentration."))
	if lvl>=3 and character_class=="Cleric":
		out.append(_row("Lesser Restoration","action","2","Self","—","—","End the blinded, deafened, paralyzed or poisoned condition on you."))
		out.append(_row("Aid","action","2","Self","—","+5 HP","Raise your maximum and current hit points by 5 until your next long rest."))
	if lvl>=3 and character_class=="Paladin":
		match str(character.get("subclass","")).split(" (")[0]:
			"Oath of the Ancients":
				out.append(_row("Ensnaring Strike","bonus","1","Weapon","STR save","Restrained","Your next weapon hit may restrain the target (Strength save, repeated each round). The extra thorn damage each round is not built. Concentration."))
			"Oath of Vengeance":
				out.append(_row("Hunter's Mark","bonus","1","90 ft.","—","+1d6","Mark a creature within 90 ft: your weapon hits against it deal an extra 1d6 damage. Concentration."))
			"Oathbreaker":
				out.append(_row("Hellish Rebuke","free","1","60 ft.","DEX save","2d10 Fire","Toggle: when a creature hits you, your reaction and 1 mana scorch it for 2d10 fire damage (Dexterity save for half)."))
	return out

static func _row(id:String,cost:String,mana:String,range_text:String,counter:String,damage:String,text:String)->Dictionary:
	return {"id":id,"category":cost,"Mana Cost":mana,"Range/Area":range_text,"Cost":cost.capitalize()+(" (concentration)" if text.ends_with("Concentration.") else ""),"School":"Spell","Counter":counter,"Damage":damage,"description":text,"kind":"second"}

static func watch(game:Node,spell:String,cleanup:Callable)->void:
	var timer:=Timer.new()
	timer.wait_time=0.5
	timer.autostart=true
	game.add_child(timer)
	timer.timeout.connect(func():
		if not is_instance_valid(game) or str(game.player_concentration.get("spell",""))!=spell:
			cleanup.call()
			timer.queue_free())

static func humanoid(game:Node,target:CharacterBody3D)->bool:
	var mob:Dictionary=game.enemies.mob_for_target(target)
	var kind:String=str(mob.get("stats",{}).get("creature_type",""))
	if kind!="":return kind=="humanoid"
	for name in HUMANOID_NAMES:
		if str(mob.get("kind","")).contains(name):return true
	return false

static func use(game:Node,id:String,check:Callable,pay:Callable)->bool:
	var cost:String="bonus" if id in ["Misty Step","Ensnaring Strike","Hunter's Mark"] else "free" if id=="Hellish Rebuke" else "action"
	var mana:int=1 if id in ["Ensnaring Strike","Hunter's Mark","Hellish Rebuke"] else 2
	match id:
		"Hold Person":
			var target:CharacterBody3D=game._selected_enemy(60.0*game.FOOT)
			if not is_instance_valid(target) or not game._player_can_see(target) or not humanoid(game,target):
				game._show_combat_notice("Hold Person needs a visible humanoid within 60 ft")
				return true
			if not check.call(id,cost,mana):return true
			pay.call(cost,mana)
			game.start_concentration(id,60.0)
			var mob:Dictionary=game.enemies.mob_for_target(target)
			var save_dc:int=dc(game)
			if game.enemies._mob_saves_against_spell(mob,"WIS",save_dc):game._show_combat_notice("Hold Person: resisted")
			else:
				mob["conditions"]=game.CONDITIONS.add_condition(mob.get("conditions",[]),"paralyzed","Hold Person",60.0,"WIS",save_dc,true)
				game._show_combat_notice("Hold Person (DC %d): paralyzed" % save_dc)
				watch(game,id,func():
					if is_instance_valid(game) and is_instance_valid(target):game.enemies.clear_target_condition(target,"paralyzed","Hold Person"))
		"Misty Step":
			if not check.call(id,cost,mana):return true
			pay.call(cost,mana)
			var forward:Vector3=-game.player.global_transform.basis.z
			forward.y=0.0
			forward=forward.normalized()
			var goal:Vector3=game.player.global_position+forward*(30.0*game.FOOT)
			var query:=PhysicsRayQueryParameters3D.create(game.player.global_position+Vector3.UP,goal+Vector3.UP)
			query.exclude=[game.player.get_rid()]
			var hit:Dictionary=game.get_world_3d().direct_space_state.intersect_ray(query)
			if not hit.is_empty():goal=hit.position-forward*0.8
			goal.y=game.player.global_position.y
			game.player.global_position=goal
			game._show_combat_notice("Misty Step")
		"Shatter":
			var focus:CharacterBody3D=game._selected_enemy(60.0*game.FOOT)
			var point:Vector3=focus.global_position if is_instance_valid(focus) else game.player.global_position+(-game.player.global_transform.basis.z)*(30.0*game.FOOT)
			if not check.call(id,cost,mana):return true
			pay.call(cost,mana)
			var burst:Dictionary={"damage_dice":3,"damage_sides":8,"damage_bonus":0,"attack_type":"thunder","saving_throw":"CON","save_dc":dc(game),"half_damage_on_save":true,"melee":false,"spell":"Shatter","spell_level":2}
			burst["shared_damage"]=game.COMBAT.damage_roll(game.rng,burst)
			var count:=0
			var total:=0
			for entry in game.enemies.mobs.duplicate():
				var body:CharacterBody3D=entry.body
				if game.enemies.target_is_alive(body) and game.enemies.flat_distance(point,body.global_position)<=10.0*game.FOOT:
					total+=int(game.enemies.damage_target(body,burst.duplicate()).get("damage",0))
					count+=1
			game._show_combat_notice("Shatter (DC %d): %d creatures, %d thunder damage" % [dc(game),count,total])
		"Invisibility":
			if not check.call(id,cost,mana):return true
			pay.call(cost,mana)
			game.start_concentration(id,3600.0)
			game.player_conditions=game.CONDITIONS.add_condition(game.player_conditions,"invisible","Invisibility",3600.0)
			game._refresh_condition_icons()
			game._show_combat_notice("Invisibility")
			watch(game,id,func():
				if is_instance_valid(game):
					game.player_conditions=game.CONDITIONS.remove_condition(game.player_conditions,"invisible","Invisibility")
					game._refresh_condition_icons())
		"Web":
			var spot:CharacterBody3D=game._selected_enemy(60.0*game.FOOT)
			var at:Vector3=spot.global_position if is_instance_valid(spot) else game.player.global_position+(-game.player.global_transform.basis.z)*(20.0*game.FOOT)
			if not check.call(id,cost,mana):return true
			pay.call(cost,mana)
			game.start_concentration(id,3600.0)
			WEB.conjure(game,at,dc(game))
			game._show_combat_notice("Web (DC %d)" % dc(game))
		"Lesser Restoration":
			if not check.call(id,cost,mana):return true
			pay.call(cost,mana)
			var cured:=[]
			for condition in ["poisoned","blinded","deafened","paralyzed"]:
				if game.CONDITIONS.has_condition(game.player_conditions,condition):
					game.player_conditions=game.CONDITIONS.remove_condition(game.player_conditions,condition)
					cured.append(condition)
					break
			game._refresh_condition_icons()
			game._show_combat_notice("Lesser Restoration: "+(", ".join(cured) if not cured.is_empty() else "nothing to cure"))
		"Aid":
			if not check.call(id,cost,mana):return true
			pay.call(cost,mana)
			if not bool(game.get_meta("aid",false)):
				game.set_meta("aid",true)
				game.player_max_hp+=5
				game.player_hp+=5
			game._show_combat_notice("Aid: +5 maximum HP")
		"Hunter's Mark":
			var quarry:CharacterBody3D=game._selected_enemy(90.0*game.FOOT)
			if not is_instance_valid(quarry) or not game._player_can_see(quarry):
				game._show_combat_notice("Hunter's Mark needs a visible target within 90 ft")
				return true
			if not check.call(id,cost,mana):return true
			pay.call(cost,mana)
			game.start_concentration(id,3600.0)
			game.set_meta("hunters_mark",quarry)
			game._show_combat_notice("Hunter's Mark")
			watch(game,id,func():if is_instance_valid(game) and game.has_meta("hunters_mark"):game.remove_meta("hunters_mark"))
		"Ensnaring Strike":
			if not check.call(id,cost,mana):return true
			pay.call(cost,mana)
			game.start_concentration(id,60.0)
			game.set_meta("ensnaring_strike",true)
			game._show_combat_notice("Ensnaring Strike ready for your next weapon hit")
			watch(game,id,func():if is_instance_valid(game) and game.has_meta("ensnaring_strike"):game.remove_meta("ensnaring_strike"))
		"Hellish Rebuke":
			var on:bool=not bool(game.get_meta("hellish_rebuke",false))
			game.set_meta("hellish_rebuke",on)
			game._show_combat_notice("Hellish Rebuke "+("ready" if on else "off"))
		_:
			return false
	return true

## Paladin weapon strikes: Hunter's Mark damage and Ensnaring Strike.
static func modify_strike(game:Node,strike:Dictionary,target:CharacterBody3D)->void:
	if game._hero_class!="Paladin" or strike.has("saving_throw") or str(strike.get("weapon",""))=="":return
	if game.has_meta("hunters_mark") and game.get_meta("hunters_mark")==target:
		strike["damage_bonus"]=int(strike.get("damage_bonus",0))+game.rng.randi_range(1,6)
	if game.has_meta("ensnaring_strike"):strike["ensnaring"]=true

static func after_strike(game:Node,strike:Dictionary,target:CharacterBody3D,hit:bool)->void:
	if not bool(strike.get("ensnaring",false)) or not hit:return
	game.remove_meta("ensnaring_strike")
	var mob:Dictionary=game.enemies.mob_for_target(target)
	if mob.is_empty() or not game.enemies.target_is_alive(target):return
	var save_dc:int=dc(game)
	if game.enemies._mob_saves_against_spell(mob,"STR",save_dc):
		game._show_combat_notice("Ensnaring Strike: resisted")
	else:
		mob["conditions"]=game.CONDITIONS.add_condition(mob.get("conditions",[]),"restrained","Ensnaring Strike",60.0,"STR",save_dc,true)
		game._show_combat_notice("Ensnaring Strike (DC %d): restrained" % save_dc)

## A creature hit the player: Hellish Rebuke answers if armed.
static func rebuke(game:Node,attacker_position:Vector3)->void:
	if not bool(game.get_meta("hellish_rebuke",false)) or game._hero_class!="Paladin" or not attacker_position.is_finite():return
	if not game.ACTIONS.available(game.player_actions,game.player_conditions,"reaction"):return
	var near:CharacterBody3D=game.enemies.nearest_target(attacker_position,3.0)
	if near==null or not game.CLASS_CASTING.spend_mana(game.rest_state,1):return
	game._persist_rest_state()
	game.player_actions=game.ACTIONS.spend(game.player_actions,"reaction")
	var burn:Dictionary={"damage_dice":2,"damage_sides":10,"damage_bonus":0,"attack_type":"fire","saving_throw":"DEX","save_dc":dc(game),"half_damage_on_save":true,"melee":false,"spell":"Hellish Rebuke"}
	var result:Dictionary=game.enemies.damage_target(near,burn)
	game._show_combat_notice("Hellish Rebuke: %d fire damage" % int(result.get("damage",0)))
