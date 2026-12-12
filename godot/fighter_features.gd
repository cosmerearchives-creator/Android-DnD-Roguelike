extends RefCounted
## Fighter levels 2 and 3 (2014 PHB): Action Surge and a Martial Archetype.
const REST=preload("res://rest_rules.gd")
const SURGE:="action_surge"
const DICE:="superiority_dice"
const ARCHETYPES:=[
	["Champion","Improved Critical: weapon attacks score a critical hit on a natural 19 or 20."],
	["Battle Master","Four d8 superiority dice (short rest) fuel maneuvers: Trip Attack, Menacing Attack, Pushing Attack, Precision Attack and Parry."],
	["Eldritch Knight","Spellcasting with Intelligence: two mana, two Wizard cantrips and three 1st-level Wizard spells of your choice. At least two must be abjuration or evocation."]]
const MANEUVERS:=["Trip Attack","Menacing Attack","Pushing Attack","Precision Attack"]

## An unarmed strike is 1 + Strength (2014 PHB). The Unarmed Fighting style (Tasha's)
## makes it 1d6, or 1d8 with no weapon or shield in either hand.
static func unarmed(game:Node,free_hands:bool)->Dictionary:
	var might:int=game.CORE.modifier(game.CHAR_PROFILE.score(game.player_character,"STR"))
	var style:bool=game._fighter_style()==UNARMED
	return {"attack_bonus":game.CORE.proficiency_bonus(level(game))+might,"damage_dice":1 if style else 0,"damage_sides":(8 if free_hands else 6) if style else 1,
		"damage_bonus":might+(0 if style else 1),"attack_type":"bludgeoning","melee":true,"reach_ft":5,"unarmed":true}

const UNARMED:="Unarmed Fighting"
## Unarmed Fighting: a creature you are grappling takes 1d4 at the start of each of your turns.
static func tick(game:Node,delta:float)->void:
	if game._fighter_style()!=UNARMED or not is_instance_valid(game.player_grappled_enemy):
		if game.has_meta("crush_left"):game.remove_meta("crush_left")
		return
	var left:float=float(game.get_meta("crush_left",6.0))-delta
	if left<=0.0:
		left=6.0
		if game.enemies.target_is_alive(game.player_grappled_enemy):
			var result:Dictionary=game.enemies.damage_target(game.player_grappled_enemy,{"damage_dice":1,"damage_sides":4,"damage_bonus":0,"attack_type":"bludgeoning","automatic_hit":true,"melee":true})
			game._show_combat_notice("Crushing grip: %d damage" % int(result.get("damage",0)))
	game.set_meta("crush_left",left)

static func archetype(game:Node)->String:
	if game._hero_class!="Fighter" or int(game.player_character.get("level",1))<3:return ""
	var name:String=str(game.player_character.get("subclass",""))
	for row in ARCHETYPES:
		if name.begins_with(str(row[0])):return str(row[0])
	return ""

static func level(game:Node)->int:
	return int(game.player_character.get("level",1))

static func register(state:Dictionary,character_class:String,fighter_level:int,subclass:String)->void:
	if character_class!="Fighter":return
	if fighter_level>=2:REST.register_resource(state,SURGE,1,"short")
	if fighter_level>=3 and subclass.begins_with("Battle Master"):REST.register_resource(state,DICE,4,"short")

static func catalog(character:Dictionary)->Array:
	var out:Array=[]
	var lvl:int=int(character.get("level",1))
	if lvl>=2:
		out.append({"id":"Action Surge","category":"free","Mana Cost":"0","Range/Area":"Self","Cost":"Free (once per rest)","School":"Martial","Counter":"—","Damage":"—","description":"Push yourself beyond your limits: take one additional action this turn. Regained on a short or long rest.","kind":"fighter"})
	if lvl>=3 and str(character.get("subclass","")).begins_with("Battle Master"):
		var text:={"Trip Attack":"Your next weapon hit adds a superiority die of damage, and a Large or smaller target makes a Strength save or is knocked prone.",
			"Menacing Attack":"Your next weapon hit adds a superiority die of damage, and the target makes a Wisdom save or is frightened and flees.",
			"Pushing Attack":"Your next weapon hit adds a superiority die of damage, and a Large or smaller target makes a Strength save or is pushed 15 ft.",
			"Precision Attack":"Your next weapon attack roll adds a superiority die."}
		for name in MANEUVERS:
			out.append({"id":name,"category":"free","Mana Cost":"0 (1 die)","Range/Area":"Weapon reach","Cost":"Free (superiority die)","School":"Martial","Counter":"STR save" if name in ["Trip Attack","Pushing Attack"] else "WIS save" if name=="Menacing Attack" else "AC","Damage":"+1d8","description":text[name]+" Select again to cancel.","kind":"fighter"})
		out.append({"id":"Parry","category":"free","Mana Cost":"0 (1 die)","Range/Area":"Self","Cost":"Reaction (superiority die)","School":"Martial","Counter":"—","Damage":"—","description":"Toggle: when a creature hits you with a melee attack, spend your reaction and a die to reduce the damage by 1d8 + your Dexterity modifier.","kind":"fighter"})
	return out

static func dice_left(game:Node)->int:
	return game.CLASS_CASTING.remaining(game.rest_state,DICE)

static func save_dc(game:Node)->int:
	var scores:Dictionary=game.player_character.get("scores",{})
	return 8+game.CORE.proficiency_bonus(level(game))+maxi(game.CORE.modifier(int(scores.get("STR",10))),game.CORE.modifier(int(scores.get("DEX",10))))

static func use(game:Node,id:String)->void:
	if game.player_hp<=0 or game._hero_class!="Fighter":return
	if id=="Action Surge":
		if game.CLASS_CASTING.remaining(game.rest_state,SURGE)<=0:
			game._show_combat_notice("Action Surge is spent until you rest")
			return
		if float(game.player_actions.get("action",0.0))<=0.0:
			game._show_combat_notice("You still have your action")
			return
		game.spend_rest_resource(SURGE)
		game.player_actions["action"]=0.0
		game.last_action_spell_level=-1
		game._show_combat_notice("Action Surge: one more action")
	elif id in MANEUVERS:
		if game.get_meta("maneuver","")==id:
			game.remove_meta("maneuver")
			game._show_combat_notice(id+" cancelled")
		elif dice_left(game)<=0:game._show_combat_notice("No superiority dice left")
		else:
			game.set_meta("maneuver",id)
			game._show_combat_notice(id+" ready for your next weapon attack")
	elif id=="Parry":
		var on:bool=not bool(game.get_meta("parry",false))
		game.set_meta("parry",on)
		game._show_combat_notice("Parry "+("ready" if on else "off"))
	game._save_combat_status()
	game._update_combat_hud()

## Before a player strike: Improved Critical, Precision Attack and armed maneuvers.
static func modify_strike(game:Node,strike:Dictionary)->void:
	if game._hero_class!="Fighter" or strike.has("saving_throw") or (str(strike.get("weapon",""))=="" and not bool(strike.get("unarmed",false))):return
	var kind:=archetype(game)
	if kind=="Champion":strike["crit_on"]=19
	if kind!="Battle Master" or not game.has_meta("maneuver"):return
	var name:String=str(game.get_meta("maneuver"))
	game.remove_meta("maneuver")
	if dice_left(game)<=0:return
	if name=="Precision Attack":
		game.spend_rest_resource(DICE)
		strike["attack_bonus"]=int(strike.get("attack_bonus",0))+game.rng.randi_range(1,8)
		game._show_combat_notice("Precision Attack")
	else:
		strike["damage_bonus"]=int(strike.get("damage_bonus",0))+game.rng.randi_range(1,8)
		strike["maneuver"]=name

## After the strike resolves: spend the die and apply the maneuver's effect on a hit.
static func after_strike(game:Node,strike:Dictionary,target:CharacterBody3D,hit:bool)->void:
	if not strike.has("maneuver") or not hit:return
	var name:String=str(strike.maneuver)
	game.spend_rest_resource(DICE)
	var mob:Dictionary=game.enemies.mob_for_target(target)
	if mob.is_empty() or not game.enemies.target_is_alive(target):return
	var dc:int=save_dc(game)
	match name:
		"Trip Attack":
			if not game.enemies._mob_saves_against_spell(mob,"STR",dc):
				game.enemies.apply_target_condition(target,"prone","Trip Attack")
				game._show_combat_notice("Trip Attack: knocked prone")
		"Menacing Attack":
			var r:Dictionary=game.enemies.scare(10.0,dc,[],target)
			if int(r.turned)>0:game._show_combat_notice("Menacing Attack: frightened")
		"Pushing Attack":
			if not game.enemies._mob_saves_against_spell(mob,"STR",dc):
				var away:Vector3=target.global_position-game.player.global_position
				away.y=0.0
				if away.length_squared()>0.001:target.move_and_collide(away.normalized()*(15.0*game.FOOT))
				game._show_combat_notice("Pushing Attack: pushed 15 ft")

## Parry: returns the damage left after the reaction.
static func parry(game:Node,damage:int,ranged:bool)->int:
	if damage<=0 or ranged or not bool(game.get_meta("parry",false)) or archetype(game)!="Battle Master":return damage
	if dice_left(game)<=0 or not game.ACTIONS.available(game.player_actions,game.player_conditions,"reaction"):return damage
	game.spend_rest_resource(DICE)
	game.player_actions=game.ACTIONS.spend(game.player_actions,"reaction")
	var cut:int=game.rng.randi_range(1,8)+game.CORE.modifier(int(game.player_character.get("scores",{}).get("DEX",10)))
	game._show_combat_notice("Parry: -%d damage" % maxi(0,cut))
	return maxi(0,damage-maxi(0,cut))
