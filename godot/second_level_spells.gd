extends RefCounted
## Casting for every spell listed in spell_rows.gd: the shared checks and costs, then
## Scorching Ray, Flaming Sphere and Spiritual Weapon. A spell costs mana equal to its level.
## The other spells are in extra_spells.gd and more_spells.gd.
const ROWS=preload("res://spell_rows.gd")
const SPHERE=preload("res://flaming_sphere.gd")
const COST:=2

static func light(game:Node)->bool:
	return game.CLASS_CASTING.light_domain(game.player_character)

static func _scores(game:Node)->Dictionary:
	return game.player_character.get("scores",{})

static func _wis(game:Node)->int:
	return game.CLASS_CASTING.casting_modifier(game._hero_class,_scores(game))

static func attack_bonus(game:Node)->int:
	return game.CORE.proficiency_bonus(int(game.player_character.get("level",1)))+_wis(game)

static func save_dc(game:Node)->int:
	return 8+attack_bonus(game)

static func knows(game:Node,spell:String)->bool:
	var name:String=ROWS.base(spell)
	return (name if name!="" else spell) in game.CLASS_CASTING.available_spells(game._hero_class,game.player_character)

static func _ready_to_cast(game:Node,spell:String,cost:String,_mana:int)->bool:
	var name:String=ROWS.base(spell)
	if cost=="free" and not knows(game,spell):return false
	var blocked:String=game.spellbook._cast_blocker(name if name!="" else spell)
	if blocked!="":game._show_combat_notice(spell+" — "+blocked)
	return blocked==""

static func _spend(game:Node,cost:String,mana:int)->void:
	var spell:String=str(game.get_meta("cast_id",""))
	if mana>0:
		game.CLASS_CASTING.spend_mana(game.rest_state,mana)
		game._persist_rest_state()
		preload("res://wizard_school.gd").on_spell_cast(game,ROWS.base(spell),mana)
	if cost=="action":
		game._spend_primary_action()
		game.last_action_spell_level=mana
	elif cost!="free":
		game.player_actions=game.ACTIONS.spend(game.player_actions,cost)
		if cost=="bonus":game.last_bonus_was_spell=true
	preload("res://combat_sound.gd").cast_spell(game,ROWS.base(spell) if ROWS.base(spell)!="" else spell)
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
			var at:Vector3=game.player.global_position+game.player.global_transform.basis.z*(5.0*game.FOOT)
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
