extends RefCounted
## Racial abilities that open at level 3 (2014): the Fallen Aasimar's Necrotic Shroud and
## the Tiefling's once-a-day Hellish Rebuke (Infernal Legacy).
const SHROUD:="necrotic_shroud"
const REBUKE:="infernal_rebuke"

static func is_fallen(record:Dictionary)->bool:
	return str(record.get("subrace",""))=="Fallen Aasimar" and int(record.get("level",1))>=3

static func is_tiefling(record:Dictionary)->bool:
	return str(record.get("race",""))=="Tiefling" and int(record.get("level",1))>=3

static func catalog(record:Dictionary,known:Array)->Array:
	var out:Array=[]
	if is_fallen(record):
		out.append({"id":"Necrotic Shroud","category":"action","Mana Cost":"0","Range/Area":"10 ft.","Cost":"Action (once per long rest)","School":"Aasimar","Counter":"CHA save","Damage":"+level Necrotic","DamageType":"necrotic","kind":"racial",
			"description":"Your eyes turn to pools of darkness and skeletal wings sprout for a minute. Creatures within 10 ft that can see you save or are frightened until the end of your next turn. Once each round, one hit deals extra necrotic damage equal to your level."})
	if is_tiefling(record) and "Hellish Rebuke" not in known:
		var row:Dictionary=preload("res://spell_rows.gd").rows("Hellish Rebuke")[0]
		row["Mana Cost"]="0"
		row["Cost"]="Reaction (once per long rest)"
		row["Damage"]="3d10 Fire"
		row["description"]="Infernal Legacy. Toggle: the next creature that hits you is scorched for 3d10 fire damage (Dexterity save for half). Once per long rest, no mana."
		out.append(row)
	return out

static func charisma_dc(game:Node)->int:
	return 8+game.CORE.proficiency_bonus(int(game.player_character.get("level",1)))+game.CORE.modifier(int(game.player_character.get("scores",{}).get("CHA",10)))

static func _left(game:Node,id:String)->int:
	if not (game.rest_state.get("resources",{}) as Dictionary).has(id):game.REST.register_resource(game.rest_state,id,1,"long")
	return game.CLASS_CASTING.remaining(game.rest_state,id)

static func infernal_rebuke_ready(game:Node)->bool:
	return is_tiefling(game.player_character) and _left(game,REBUKE)>0

static func use(game:Node,id:String)->void:
	if id!="Necrotic Shroud" or not is_fallen(game.player_character) or game.player_hp<=0:return
	if not game.ACTIONS.available(game.player_actions,game.player_conditions):
		game._show_combat_notice("No action available")
		return
	if _left(game,SHROUD)<=0:
		game._show_combat_notice("Necrotic Shroud returns after a long rest")
		return
	game.spend_rest_resource(SHROUD)
	game._spend_primary_action()
	game.class_spell_effects["Necrotic Shroud"]=60.0
	var save_dc:=charisma_dc(game)
	var scared:=0
	for mob in game.enemies.mobs:
		var body:CharacterBody3D=mob.body
		if not game.enemies.target_is_alive(body) or game.enemies.flat_distance(body.global_position,game.player.global_position)>10.0*game.FOOT:continue
		if not game.enemies.mob_raw_can_see_player(mob) or "frightened" in mob.get("stats",{}).get("condition_immunities",[]):continue
		if game.enemies._mob_saves_against_spell(mob,"CHA",save_dc):continue
		game.enemies.apply_target_condition(body,"frightened","player",2.0*game.ACTIONS.ROUND_SECONDS)
		scared+=1
	game._play_cantrip_visual("Necrotic Shroud",null,"necrotic")
	game._show_combat_notice("Necrotic Shroud (DC %d): %d frightened" % [save_dc,scared])
	game._save_combat_status()
	game._update_combat_hud()

## Once each round, one attack or spell attack deals extra necrotic damage equal to the level.
static func modify_strike(game:Node,strike:Dictionary)->void:
	if not game.class_effect_active("Necrotic Shroud") or Time.get_ticks_msec()<int(game.get_meta("shroud_spent",0)):return
	var more:Array=strike.get("bonus_damage",[])
	more.append([0,0,"necrotic",int(game.player_character.get("level",1))])
	strike["bonus_damage"]=more
	strike["shrouded"]=true

static func after_strike(game:Node,strike:Dictionary,hit:bool)->void:
	if hit and bool(strike.get("shrouded",false)):game.set_meta("shroud_spent",Time.get_ticks_msec()+int(game.ACTIONS.ROUND_SECONDS*1000.0))
