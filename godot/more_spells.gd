extends RefCounted
## The spells added with 2014 spell selection, and the hooks their lasting effects need.
## Cast through second_level_spells.use; the list and numbers are in spell_rows.gd.
## The longer effects live in more_spell_effects.gd.
const ROWS=preload("res://spell_rows.gd")
const TICKER=preload("res://round_ticker.gd")
const CONCENTRATION_SECONDS:={"Detect Evil and Good":600.0,"Silent Image":600.0,"Darkness":600.0,"Silence":600.0,"Magic Weapon":3600.0,"Enhance Ability":3600.0,"Suggestion":28800.0}
const ROUND:=6.0

# ---------------------------------------------------------------- helpers
static func extra()->GDScript:
	return load("res://extra_spells.gd")

static func effects()->GDScript:
	return load("res://more_spell_effects.gd")

static func dc(game:Node)->int:
	return extra().dc(game)

static func ability_modifier(game:Node)->int:
	return extra().mod(game)

static func attack_bonus(game:Node)->int:
	return dc(game)-8

static func ahead(game:Node,feet:float)->Vector3:
	return game.player.global_position+facing(game)*(feet*game.FOOT)

## Directions are flat: towards the chosen target, or where the character faces.
static func facing(game:Node,target:CharacterBody3D=null)->Vector3:
	var way:Vector3=target.global_position-game.player.global_position if is_instance_valid(target) else game.player.global_transform.basis.z
	way.y=0.0
	return way.normalized() if way.length_squared()>0.0001 else Vector3(0,0,1)

static func saves(game:Node,target:CharacterBody3D,ability:String,save_dc:int,advantage:bool=false)->bool:
	var mob:Dictionary=game.enemies.mob_for_target(target)
	if mob.is_empty():return true
	if game.enemies._mob_saves_against_spell(mob,ability,save_dc):return true
	return advantage and game.enemies._mob_saves_against_spell(mob,ability,save_dc)

static func fighting(mob:Dictionary)->bool:
	return bool(mob.get("provoked",false)) or str(mob.get("awareness",""))=="detected"

static func immune(mob:Dictionary,condition:String)->bool:
	return condition in mob.get("stats",{}).get("condition_immunities",[])

## Damage that has already landed (an ongoing burn, a blade, a splash).
static func hurt(game:Node,target:CharacterBody3D,dice:int,sides:int,type:String,spell:String)->int:
	if not game.enemies.target_is_alive(target):return 0
	var result:Dictionary=game.enemies.damage_target(target,{"automatic_hit":true,"damage_dice":dice,"damage_sides":sides,"damage_bonus":0,"attack_type":type,"melee":false,"spell":spell,"spell_level":1})
	var amount:int=int(result.get("damage",0))
	game._show_combat_notice("%s: %d %s damage" % [spell,amount,type])
	return amount

static func each_round(game:Node,spell:String,on_step:Callable,cleanup:Callable=Callable(),seconds:float=60.0,concentrated:bool=true,step:float=ROUND)->Node:
	var ticker:Node=TICKER.new()
	ticker.name="Spell_"+spell.validate_node_name().replace(" ","")
	ticker.game=game
	ticker.concentrated=concentrated
	if concentrated:
		ticker.focus=game.player_concentration
		ticker.focus_spell=str(game.player_concentration.get("spell",""))
	ticker.left=seconds
	ticker.step=step
	ticker.on_step=on_step
	ticker.cleanup=cleanup
	game.add_child(ticker)
	return ticker

# ---------------------------------------------------------------- lasting effects other code asks about
static func concentrating(game:Node,spell:String)->bool:
	return str(game.player_concentration.get("spell",""))==spell

static func in_zone(game:Node,spell:String,point:Vector3,radius_ft:float)->bool:
	if not concentrating(game,spell) or not game.player_concentration.has("point"):return false
	var offset:Vector3=point-(game.player_concentration.point as Vector3)
	offset.y=0.0
	return offset.length()<=radius_ft*game.FOOT

static func silenced(game:Node,point:Vector3)->bool:
	return in_zone(game,"Silence",point,20.0)

static func darkened(game:Node,point:Vector3)->bool:
	return in_zone(game,"Darkness",point,15.0)

## Sight that crosses magical darkness is blocked, darkvision or not.
static func darkness_blocks(game:Node,from:Vector3,to:Vector3)->bool:
	if not concentrating(game,"Darkness") or not game.player_concentration.has("point"):return false
	return game.CLASS_CASTING.segment_intersects_sphere(from,to,(game.player_concentration.point as Vector3)+Vector3.UP,15.0*game.FOOT)

## Enhance Ability and Enlarge: advantage on the player's ability checks.
static func check_advantage(game:Node,ability:String)->bool:
	if concentrating(game,"Enlarge/Reduce") and bool(game.get_meta("enlarged",false)):return ability=="STR"
	if not concentrating(game,"Enhance Ability"):return false
	return str({"Bull's Strength":"STR","Cat's Grace":"DEX","Owl's Wisdom":"WIS"}.get(str(game.get_meta("enhanced","")),""))==ability

static func _sightless(mob:Dictionary)->bool:
	return float(mob.get("stats",{}).get("blindsight_ft",0.0))>0.0

static func blurred(game:Node,mob:Dictionary)->bool:
	return game.class_effect_active("Blur") and not _sightless(mob)

## Mirror Image (2014): d20, 6+ with three copies, 8+ with two, 11+ with one, strikes a copy.
static func strikes_copy(game:Node,mob:Dictionary)->bool:
	if not game.class_effect_active("Mirror Image"):return false
	var copies:int=int(game.get_meta("mirror_images",0))
	if copies<=0 or _sightless(mob) or game.CONDITIONS.has_condition(mob.get("conditions",[]),"blinded"):return false
	return game.rng.randi_range(1,20)>=int([0,11,8,6][mini(3,copies)])

static func copy_ac(game:Node)->int:
	return 10+game.CORE.modifier(int(game.player_character.get("scores",{}).get("DEX",10)))

static func break_copy(game:Node)->void:
	var copies:int=maxi(0,int(game.get_meta("mirror_images",0))-1)
	game.set_meta("mirror_images",copies)
	var group:Node=game.player.get_node_or_null("MirrorImages")
	if group!=null and group.get_child_count()>copies:group.get_child(0).queue_free()
	if copies<=0:game.class_spell_effects.erase("Mirror Image")
	game._show_combat_notice("Mirror Image: a copy shatters (%d left)" % copies)

## Damage an enemy would deal, after Ray of Enfeeblement and Reduce.
static func enemy_damage(rng:RandomNumberGenerator,mob:Dictionary,amount:int,ranged:bool)->int:
	if amount<=0:return amount
	if mob.has("reduced"):amount=maxi(1,amount-rng.randi_range(1,4))
	if mob.has("enfeebled") and not ranged:amount=int(amount/2)
	return amount

## Called when an enemy takes damage: charms break and laughter may stop.
static func on_damaged(enemies:Node,mob:Dictionary)->void:
	if mob.has("pacified") and str(mob.pacified)!="Crown of Madness":
		var spell:String=str(mob.pacified)
		mob.erase("pacified")
		mob["conditions"]=enemies.CONDITIONS.remove_condition(mob.get("conditions",[]),"charmed",spell)
	for row in enemies.CONDITIONS.sources(mob.get("conditions",[]),"incapacitated"):
		if str(row.get("source",""))!="Hideous Laughter":continue
		# A new save with advantage for every wound.
		if enemies._mob_saves_against_spell(mob,"WIS",int(row.save_dc)) or enemies._mob_saves_against_spell(mob,"WIS",int(row.save_dc)):
			mob["conditions"]=enemies.CONDITIONS.remove_condition(mob.get("conditions",[]),"incapacitated","Hideous Laughter")

static func laughing(mob:Dictionary,conditions:GDScript)->bool:
	for row in conditions.sources(mob.get("conditions",[]),"incapacitated"):
		if str(row.get("source",""))=="Hideous Laughter":return true
	return false

## Player weapon hits: Magic Weapon, Enlarge and a readied smite spell.
static func modify_strike(game:Node,strike:Dictionary,_target:CharacterBody3D)->void:
	if strike.has("saving_throw") or str(strike.get("weapon",""))=="":return
	if concentrating(game,"Magic Weapon") and int(strike.get("enhancement",0))<=0:
		strike["attack_bonus"]=int(strike.get("attack_bonus",0))+1
		strike["damage_bonus"]=int(strike.get("damage_bonus",0))+1
	var more:Array=strike.get("bonus_damage",[])
	if concentrating(game,"Enlarge/Reduce") and bool(game.get_meta("enlarged",false)):more.append([1,4,str(strike.get("attack_type","bludgeoning"))])
	var smite:String=str(game.get_meta("spell_smite",""))
	var properties:Array=game.WEAPON_STATS.data(str(strike.weapon)).get("properties",[])
	if smite!="" and concentrating(game,smite) and bool(strike.get("melee",true)) and not properties.has("ammunition") and str(strike.weapon)!="dart":
		strike["spell_smite"]=smite
		more.append({"Searing Smite":[1,6,"fire"],"Thunderous Smite":[2,6,"thunder"],"Wrathful Smite":[1,6,"psychic"]}[smite])
	if not more.is_empty():strike["bonus_damage"]=more

static func after_strike(game:Node,strike:Dictionary,target:CharacterBody3D,hit:bool)->void:
	var smite:String=str(strike.get("spell_smite",""))
	if smite!="" and hit:effects().smite(game,smite,target,dc(game))

# ---------------------------------------------------------------- casting
static func use(game:Node,id:String,check:Callable,pay:Callable)->bool:
	var spell:String=ROWS.base(id)
	# These are resolved in second_level_spells.gd itself.
	if spell=="" or spell in ["Scorching Ray","Flaming Sphere","Spiritual Weapon"]:return false
	var data:Dictionary=ROWS.ROWS[spell]
	var form:String=id.substr(spell.length()+2) if id!=spell else ""
	if data.has("modes") and form=="":form=str((data.modes as Dictionary).keys()[0])
	var cost:String=str(data.cost)
	var mana:int=int(data.level)
	# Free follow-ups of a spell that is already running.
	if spell=="Continual Flame" and game.class_effect_active(spell):
		game.class_spell_effects.erase(spell)
		game._sync_spell_light()
		game._show_combat_notice("Continual Flame covered")
		return true
	if spell=="Dancing Lights" and concentrating(game,spell) and is_instance_valid(game.get_node_or_null("DancingLights")):
		if not game.ACTIONS.available(game.player_actions,game.player_conditions,"bonus"):
			game._show_combat_notice("No bonus action available")
			return true
		game.player_actions=game.ACTIONS.spend(game.player_actions,"bonus")
		effects().place_lights(game,aim(game,60.0,30.0))
		return true
	var target:CharacterBody3D=null
	if (str(data.get("target",""))=="enemy" and form!="Enlarge") or form=="Reduce":
		target=game._selected_enemy(float(data.range)*game.FOOT)
		if not is_instance_valid(target) or not game._player_can_see(target) or game._line_blocked(game.player,target):
			game._show_combat_notice("%s needs a visible target within %d ft" % [spell,int(data.range)])
			return true
		var victim:Dictionary=game.enemies.mob_for_target(target)
		if spell in ["Charm Person","Crown of Madness"] and not extra().humanoid(game,target):
			game._show_combat_notice(spell+" only works on humanoids")
			return true
		if spell in ["Charm Person","Crown of Madness","Suggestion"] and immune(victim,"charmed"):
			game._show_combat_notice("The target cannot be charmed")
			return true
	if data.has("seconds") and game.spellbook._spell_combat_active():
		game._show_combat_notice("%s takes too long to cast in a fight" % spell)
		return true
	if not check.call(id,cost,mana):return true
	pay.call(cost,mana)
	if bool(data.concentration):game.start_concentration(spell,float(CONCENTRATION_SECONDS.get(spell,60.0)))
	if data.has("seconds"):game.advance_wait(float(data.seconds))
	if game.player_hp<=0:return true
	effects().resolve(game,spell,form,target,dc(game))
	return true

## The target's position, or a point ahead when nobody is selected.
static func aim(game:Node,range_ft:float,default_ft:float)->Vector3:
	var target:CharacterBody3D=game._selected_enemy(range_ft*game.FOOT)
	return target.global_position if is_instance_valid(target) else ahead(game,default_ft)
