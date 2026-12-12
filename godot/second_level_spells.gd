extends RefCounted
## Cleric level 3: second-level spells. Each costs 2 mana. Scorching Ray and Flaming Sphere are the
## Light Domain's always-prepared spells; Spiritual Weapon is a general Cleric spell.
const SPHERE=preload("res://flaming_sphere.gd")
const COST:=2

static func light(game:Node)->bool:
	return game.CLASS_CASTING.light_domain(game.player_character)

static func catalog(character:Dictionary,character_class:String="Cleric")->Array:
	var out:Array=[]
	if int(character.get("level",1))<3:return out
	if str(character.get("subclass",""))=="Light Domain" or character_class=="Wizard":
		out.append({"id":"Scorching Ray","category":"action","Mana Cost":"2","Range/Area":"120 ft.","Cost":"Action","School":"Evocation","Counter":"AC","Damage":"3 x 2d6 Fire","description":"Fire three rays at your target. Each is a ranged spell attack for 2d6 fire damage.","kind":"second","DamageType":"fire"})
		out.append({"id":"Flaming Sphere","category":"action","Mana Cost":"2","Range/Area":"60 ft.","Cost":"Action (concentration)","School":"Conjuration","Counter":"DEX save","Damage":"2d6 Fire","description":"Conjure a fiery sphere for one minute. Creatures next to it take 2d6 fire damage (Dexterity save for half) every six seconds.","kind":"second","DamageType":"fire"})
		out.append({"id":"Move Flaming Sphere","category":"bonus","Mana Cost":"0","Range/Area":"30 ft.","Cost":"Bonus Action","School":"Conjuration","Counter":"DEX save","Damage":"2d6 Fire","description":"Roll the sphere up to 30 ft toward your target and ram it for 2d6 fire damage (Dexterity save for half).","kind":"second","DamageType":"fire"})
	if character_class=="Cleric":out.append({"id":"Spiritual Weapon","category":"bonus","Mana Cost":"2","Range/Area":"60 ft.","Cost":"Bonus Action","School":"Evocation","Counter":"AC","Damage":"1d8 + WIS Force","description":"Conjure a floating weapon for one minute. Casting it and each later bonus action strike a creature within 60 ft with a spell attack for 1d8 + your Wisdom modifier force damage.","kind":"second","DamageType":"force"})
	return out

static func _scores(game:Node)->Dictionary:
	return game.player_character.get("scores",{})

static func _wis(game:Node)->int:
	return game.CLASS_CASTING.casting_modifier(game._hero_class,_scores(game))

static func attack_bonus(game:Node)->int:
	return game.CORE.proficiency_bonus(int(game.player_character.get("level",1)))+_wis(game)

static func save_dc(game:Node)->int:
	return 8+attack_bonus(game)

static func _ready_to_cast(game:Node,spell:String,cost:String,mana:int)->bool:
	if game.player_hp<=0 or game._hero_class not in ["Cleric","Wizard","Paladin"] or int(game.player_character.get("level",1))<3:return false
	if not game.CONDITIONS.can_speak(game.player_conditions):
		game._show_combat_notice(spell+" — you cannot speak")
		return false
	if cost!="free" and not game.ACTIONS.available(game.player_actions,game.player_conditions,cost):
		game._show_combat_notice("No %s action available" % cost)
		return false
	if game.CLASS_CASTING.remaining(game.rest_state,game.CLASS_CASTING.MANA)<mana:
		game._show_combat_notice("%s needs %d mana" % [spell,mana])
		return false
	return true

static func _spend(game:Node,cost:String,mana:int)->void:
	if mana>0:
		game.CLASS_CASTING.spend_mana(game.rest_state,mana)
		game._persist_rest_state()
	if cost=="action":game._spend_primary_action()
	elif cost!="free":game.player_actions=game.ACTIONS.spend(game.player_actions,cost)
	preload("res://combat_sound.gd").cast_spell(game,str(game.get_meta("cast_id","")))
	game._reveal_attack_noise()

static func _spell_strike(game:Node,spell:String,sides:int,count:int,kind:String,bonus_damage:int=0)->Dictionary:
	return {"attack_bonus":attack_bonus(game),"damage_dice":count,"damage_sides":sides,"damage_bonus":bonus_damage,"attack_type":kind,"melee":false,"spell":spell,"spell_level":2,"range_ft":120}

static func use(game:Node,id:String)->void:
	game.set_meta("cast_id",id)
	var check:=func(spell:String,cost:String,mana:int)->bool:return _ready_to_cast(game,spell,cost,mana)
	var pay:=func(cost:String,mana:int)->void:_spend(game,cost,mana)
	if preload("res://extra_spells.gd").use(game,id,check,pay):
		game._save_combat_status()
		game._update_combat_hud()
		return
	match id:
		"Scorching Ray":
			if not _ready_to_cast(game,id,"action",COST):return
			var target:CharacterBody3D=game._selected_enemy(120.0*game.FOOT)
			if not is_instance_valid(target) or not game.enemies.target_is_alive(target) or not game._player_can_see(target) or game._line_blocked(game.player,target):
				game._show_combat_notice("Scorching Ray needs a visible target")
				return
			_spend(game,"action",COST)
			var hits:=0
			for ray in 3:
				if not game.enemies.target_is_alive(target):break
				game._play_cantrip_visual("Fire Bolt",target,"fire")
				if game._resolve_player_strike(target,_spell_strike(game,id,6,2,"fire")):hits+=1
			game._show_combat_notice("Scorching Ray: %d of 3 rays hit" % hits)
		"Flaming Sphere":
			if not _ready_to_cast(game,id,"action",COST):return
			_spend(game,"action",COST)
			game.start_concentration("Flaming Sphere",60.0)
			var at:Vector3=game.player.global_position+(-game.player.global_transform.basis.z)*(5.0*game.FOOT)
			SPHERE.conjure(game,at,save_dc(game))
			game._show_combat_notice("Flaming Sphere (DC %d)" % save_dc(game))
		"Move Flaming Sphere":
			var sphere:Node3D=game.get_node_or_null("FlamingSphere") as Node3D
			if sphere==null or str(game.player_concentration.get("spell",""))!="Flaming Sphere":
				game._show_combat_notice("No Flaming Sphere to move")
				return
			if not game.ACTIONS.available(game.player_actions,game.player_conditions,"bonus"):
				game._show_combat_notice("No bonus action available")
				return
			var victim:CharacterBody3D=game._selected_enemy(60.0*game.FOOT)
			if not is_instance_valid(victim):
				game._show_combat_notice("Pick a target within 60 ft")
				return
			game.player_actions=game.ACTIONS.spend(game.player_actions,"bonus")
			sphere.ram(victim)
		"Spiritual Weapon":
			var live:bool=Time.get_ticks_msec()<int(game.get_meta("spiritual_weapon",0))
			if not live and not _ready_to_cast(game,id,"bonus",COST):return
			if live and (not game.ACTIONS.available(game.player_actions,game.player_conditions,"bonus")):
				game._show_combat_notice("No bonus action available")
				return
			var foe:CharacterBody3D=game._selected_enemy(60.0*game.FOOT)
			if not is_instance_valid(foe) or not game._player_can_see(foe):
				game._show_combat_notice("Spiritual Weapon needs a visible target within 60 ft")
				return
			if live:
				game.player_actions=game.ACTIONS.spend(game.player_actions,"bonus")
				game._reveal_attack_noise()
			else:
				_spend(game,"bonus",COST)
				game.set_meta("spiritual_weapon",Time.get_ticks_msec()+60000)
			var strike:=_spell_strike(game,id,8,1,"force",_wis(game))
			game._play_cantrip_visual("Fire Bolt",foe,"force")
			game._resolve_player_strike(foe,strike)
	game._save_combat_status()
	game._update_combat_hud()
