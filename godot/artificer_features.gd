extends RefCounted
## Artificer levels 2 and 3 (2014 Eberron rules): Infuse Item, and the Alchemist, Artillerist and Battle Smith specialists.
const SUB=preload("res://subclass_choice.gd")
const REST=preload("res://rest_rules.gd")
const COMPANION=preload("res://artificer_companion.gd")
const ELIXIR:="artificer_elixir"
const CANNON:="artificer_cannon"
const DEFENDER:="artificer_defender"
const INFUSIONS:=["Enhanced Weapon","Enhanced Defense","Repeating Shot"]
const SPECIALISTS:=[
	["Alchemist","Experimental Elixir after a long rest: a random healing, speed, armor or boldness boost. Spells: Healing Word, Ray of Sickness."],
	["Artillerist","Eldritch Cannon: a flamethrower, force ballista or protector for an hour. Spells: Shield, Thunderwave."],
	["Battle Smith","Steel Defender: a mechanical companion that fights beside you. Spell: Shield."]]

static func specialist(game_or_record)->String:
	var name:String=str(game_or_record.get("subclass","")) if game_or_record is Dictionary else ""
	for row in SPECIALISTS:
		if name.begins_with(str(row[0])):return str(row[0])
	return ""

static func level(game:Node)->int:
	return int(game.player_character.get("level",1))

static func intelligence(game:Node)->int:
	return game.CORE.modifier(int(game.player_character.get("scores",{}).get("INT",10)))

static func spell_dc(game:Node)->int:
	return 8+game.CORE.proficiency_bonus(level(game))+intelligence(game)

static func active(game:Node)->bool:
	return game._hero_class=="Artificer"

# ---- Infuse Item ----
static func infusions(game:Node)->Array:
	if not game.has_meta("infusions"):
		var saved:String=SUB.stored(game._combat_owner_key(),"infusions")
		game.set_meta("infusions",Array(saved.split(",",false)))
	return game.get_meta("infusions")

static func infusion_limit(game:Node)->int:
	return 2

static func toggle_infusion(game:Node,name:String)->void:
	var list:Array=infusions(game)
	if list.has(name):list.erase(name)
	elif list.size()>=infusion_limit(game):
		game._show_combat_notice("Only %d infusions at once; end one first" % infusion_limit(game))
		return
	else:list.append(name)
	game.set_meta("infusions",list)
	SUB.store(game._combat_owner_key(),"infusions",",".join(list))
	game._refresh_player_ac()
	game._show_combat_notice("%s %s" % [name,"infused" if list.has(name) else "ended"])

static func has_infusion(game:Node,name:String)->bool:
	return active(game) and level(game)>=2 and infusions(game).has(name)

# ---- Elixir and timed effects ----
static func effect_left(game:Node,key:String)->float:
	if not game.has_meta(key):return 0.0
	return maxf(0.0,float(int(game.get_meta(key))-Time.get_ticks_msec())/1000.0)

static func set_effect(game:Node,key:String,seconds:float)->void:
	game.set_meta(key,Time.get_ticks_msec()+int(seconds*1000.0))

static func ac_bonus(game:Node)->int:
	if not active(game):return 0
	return (1 if has_infusion(game,"Enhanced Defense") else 0)+(1 if effect_left(game,"elixir_resilience")>0.0 else 0)

static func speed_bonus_ft(game:Node)->int:
	return 10 if active(game) and effect_left(game,"elixir_swiftness")>0.0 else 0

static func modify_strike(game:Node,strike:Dictionary)->void:
	if not active(game) or strike.has("saving_throw"):return
	if str(strike.get("weapon",""))!="":
		if has_infusion(game,"Enhanced Weapon") or (has_infusion(game,"Repeating Shot") and not bool(strike.get("melee",true))):
			strike["attack_bonus"]=int(strike.get("attack_bonus",0))+1
			strike["damage_bonus"]=int(strike.get("damage_bonus",0))+1
	if effect_left(game,"elixir_boldness")>0.0:strike["attack_bonus"]=int(strike.get("attack_bonus",0))+game.rng.randi_range(1,4)

static func register(state:Dictionary,character_class:String,wizard_level:int,subclass:String)->void:
	if character_class!="Artificer" or wizard_level<3:return
	match specialist({"subclass":subclass}):
		"Alchemist":REST.register_resource(state,ELIXIR,1,"long")
		"Artillerist":REST.register_resource(state,CANNON,1,"long")
		"Battle Smith":REST.register_resource(state,DEFENDER,1,"long")

static func catalog(character:Dictionary)->Array:
	var out:Array=[]
	var lvl:int=int(character.get("level",1))
	if lvl>=2:
		for name in INFUSIONS:
			out.append({"id":"Infuse: "+name,"category":"free","Mana Cost":"0","Range/Area":"Self","Cost":"Free (up to 2 at once)","School":"Artifice","Counter":"—","Damage":"—","description":{
				"Enhanced Weapon":"Your weapon becomes magical: +1 to attack and damage rolls.",
				"Enhanced Defense":"Your armor is infused: +1 AC.",
				"Repeating Shot":"Your ranged weapon gains +1 to attack and damage rolls."}[name]+" Select again to end it.","kind":"artificer"})
	if lvl>=3:
		match specialist(character):
			"Alchemist":
				out.append({"id":"Experimental Elixir","category":"action","Mana Cost":"0 (1 elixir)","Range/Area":"Self","Cost":"Action","School":"Artifice","Counter":"—","Damage":"2d4 + INT Healing","description":"Create and drink an elixir (one after each long rest, or spend 1 mana): healing (2d4 + Intelligence), swiftness (+10 ft speed for an hour), resilience (+1 AC for ten minutes) or boldness (+1d4 to attack rolls for a minute). Flight and transformation are not built, so they are re-rolled.","kind":"artificer"})
			"Artillerist":
				for mode in ["Flamethrower","Force Ballista","Protector"]:
					out.append({"id":"Eldritch Cannon: "+mode,"category":"action","Mana Cost":"0 (1 use)","Range/Area":"5 ft.","Cost":"Action","School":"Artifice","Counter":"DEX save" if mode=="Flamethrower" else "AC" if mode=="Force Ballista" else "—","Damage":"2d8 Fire" if mode=="Flamethrower" else "2d8 Force" if mode=="Force Ballista" else "1d8 + INT Temp HP","description":"Conjure a cannon for one hour (once per long rest, or spend 1 mana). Command Cannon fires it as a bonus action. Flamethrower: 15 ft cone, Dexterity save for half. Force Ballista: spell attack within 120 ft, pushes 5 ft. Protector: temporary hit points for you.","kind":"artificer"})
				out.append({"id":"Command Cannon","category":"bonus","Mana Cost":"0","Range/Area":"120 ft.","Cost":"Bonus Action","School":"Artifice","Counter":"—","Damage":"—","description":"Fire your Eldritch Cannon at the selected target.","kind":"artificer"})
			"Battle Smith":
				out.append({"id":"Steel Defender","category":"action","Mana Cost":"0 (1 use)","Range/Area":"5 ft.","Cost":"Action","School":"Artifice","Counter":"AC","Damage":"1d8 + prof Force","description":"Build a steel defender (once per long rest, or spend 1 mana). It follows you and strikes the nearest enemy every round for 1d8 + your proficiency bonus force damage, for one hour.","kind":"artificer"})
	return out

static func _pay(game:Node,pool:String)->bool:
	if game.CLASS_CASTING.remaining(game.rest_state,pool)>0:
		game.spend_rest_resource(pool)
		return true
	if game.CLASS_CASTING.spend_mana(game.rest_state,1):
		game._persist_rest_state()
		return true
	game._show_combat_notice("No uses left and no mana")
	return false

static func use(game:Node,id:String)->void:
	if game.player_hp<=0 or not active(game):return
	if id.begins_with("Infuse: "):
		toggle_infusion(game,id.trim_prefix("Infuse: "))
		return
	var bonus:bool=id=="Command Cannon"
	if not game.ACTIONS.available(game.player_actions,game.player_conditions,"bonus" if bonus else "action"):
		game._show_combat_notice("No action available")
		return
	match id:
		"Experimental Elixir":
			if not _pay(game,ELIXIR):return
			game._spend_primary_action()
			match game.rng.randi_range(1,4):
				1:
					var heal:int=maxi(1,game.COMBAT.damage_roll(game.rng,{"damage_dice":2,"damage_sides":4,"damage_bonus":intelligence(game)}))
					var before:int=game.player_hp
					game.player_hp=mini(game._effective_player_max_hp(),game.player_hp+heal)
					game._show_combat_notice("Elixir of Healing: +%d HP" % (game.player_hp-before))
				2:
					set_effect(game,"elixir_swiftness",3600.0)
					game._show_combat_notice("Elixir of Swiftness: +10 ft speed for an hour")
				3:
					set_effect(game,"elixir_resilience",600.0)
					game._refresh_player_ac()
					game.get_tree().create_timer(600.0).timeout.connect(func():if is_instance_valid(game):game._refresh_player_ac())
					game._show_combat_notice("Elixir of Resilience: +1 AC for ten minutes")
				_:
					set_effect(game,"elixir_boldness",60.0)
					game._show_combat_notice("Elixir of Boldness: +1d4 to attack rolls for a minute")
		"Eldritch Cannon: Flamethrower","Eldritch Cannon: Force Ballista","Eldritch Cannon: Protector":
			if specialist(game.player_character)!="Artillerist":return
			if not _pay(game,CANNON):return
			game._spend_primary_action()
			COMPANION.conjure(game,"cannon",id.trim_prefix("Eldritch Cannon: "))
			game._show_combat_notice("%s conjured" % id.trim_prefix("Eldritch Cannon: "))
		"Command Cannon":
			var cannon:Node3D=game.get_node_or_null("ArtificerCannon") as Node3D
			if cannon==null:
				game._show_combat_notice("No cannon to command")
				return
			game.player_actions=game.ACTIONS.spend(game.player_actions,"bonus")
			cannon.fire()
		"Steel Defender":
			if specialist(game.player_character)!="Battle Smith":return
			if not _pay(game,DEFENDER):return
			game._spend_primary_action()
			COMPANION.conjure(game,"defender","")
			game._show_combat_notice("Steel Defender built")
	game._reveal_attack_noise()
	game._save_combat_status()
	game._update_combat_hud()
