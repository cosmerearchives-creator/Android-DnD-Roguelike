extends RefCounted
## Paladin level 3: Channel Divinity and the sacred oath (2014 PHB, plus the Oathbreaker from the DMG).
const CATALOG=preload("res://combat_action_catalog.gd")
const OATHS:=[
	["Oath of Devotion","Channel Divinity: Sacred Weapon (add your Charisma to attack rolls for a minute) or Turn the Unholy (fiends and undead flee)."],
	["Oath of the Ancients","Channel Divinity: Nature's Wrath (restrain a creature for six seconds) or Turn the Faithless (fey and fiends flee)."],
	["Oath of Vengeance","Channel Divinity: Abjure Enemy (frighten a creature within 60 ft) or Vow of Enmity (advantage against one creature for a minute)."],
	["Oathbreaker","Channel Divinity: Control Undead (charm an undead creature within 30 ft) or Dreadful Aspect (creatures within 30 ft flee)."]]
const POOL:="channel_divinity"

static func oath(game:Node)->String:
	if game._hero_class!="Paladin" or int(game.player_character.get("level",1))<3:return ""
	var name:String=str(game.player_character.get("subclass",""))
	return "Oathbreaker" if name.begins_with("Oathbreaker") else name

static func dc(game:Node)->int:
	var scores:Dictionary=game.player_character.get("scores",{})
	return 8+game.CORE.proficiency_bonus(int(game.player_character.get("level",1)))+game.CORE.modifier(int(scores.get("CHA",10)))

static func register(state:Dictionary,character_class:String,level:int)->void:
	if character_class=="Paladin" and level>=3:preload("res://rest_rules.gd").register_resource(state,POOL,1,"short")

static func _entry(id:String,cost:String,range_text:String,counter:String,text:String)->Dictionary:
	return {"id":id,"category":"bonus" if cost=="Bonus Action" else "action","Mana Cost":"0","Range/Area":range_text,"Cost":cost+" (Channel Divinity)","School":"Divine","Counter":counter,"Damage":"—","description":"Channel Divinity (once per short or long rest): "+text,"kind":"oath"}

static func catalog(character:Dictionary)->Array:
	var out:Array=[]
	if int(character.get("level",1))<3:return out
	var name:String=str(character.get("subclass",""))
	if name.begins_with("Oathbreaker"):name="Oathbreaker"
	match name:
		"Oath of Devotion":
			out.append(_entry("Sacred Weapon","Action","Self","—","for one minute add your Charisma modifier to attack rolls."))
			out.append(_entry("Turn the Unholy","Action","30 ft.","WIS save","each fiend or undead within 30 ft makes a Wisdom save or flees for a minute."))
		"Oath of the Ancients":
			out.append(_entry("Nature's Wrath","Action","10 ft.","STR save","a creature within 10 ft makes a Strength save or is restrained for six seconds."))
			out.append(_entry("Turn the Faithless","Action","30 ft.","WIS save","each fey or fiend within 30 ft makes a Wisdom save or flees for a minute."))
		"Oath of Vengeance":
			out.append(_entry("Abjure Enemy","Action","60 ft.","WIS save","a creature within 60 ft makes a Wisdom save or is frightened and flees for a minute."))
			out.append(_entry("Vow of Enmity","Bonus Action","10 ft.","—","for one minute you have advantage on attack rolls against one creature within 10 ft."))
		"Oathbreaker":
			out.append(_entry("Control Undead","Action","30 ft.","WIS save","an undead creature within 30 ft makes a Wisdom save or is charmed by you for an hour."))
			out.append(_entry("Dreadful Aspect","Action","30 ft.","WIS save","every creature within 30 ft makes a Wisdom save or flees for a minute."))
	return out

static func effect_left(game:Node,key:String)->float:
	if not game.has_meta(key):return 0.0
	return maxf(0.0,float(game.get_meta(key)-Time.get_ticks_msec())/1000.0)

static func use(game:Node,id:String)->void:
	if game.player_hp<=0 or oath(game)=="":return
	var bonus:bool=id=="Vow of Enmity"
	if game.CLASS_CASTING.remaining(game.rest_state,POOL)<=0 or not game.ACTIONS.available(game.player_actions,game.player_conditions,"bonus" if bonus else "action"):
		game._show_combat_notice("Channel Divinity unavailable")
		return
	var target:CharacterBody3D=null
	match id:
		"Nature's Wrath":target=game._selected_enemy(10.0*game.FOOT)
		"Abjure Enemy":target=game._selected_enemy(60.0*game.FOOT)
		"Vow of Enmity":target=game._selected_enemy(10.0*game.FOOT)
	if id in ["Nature's Wrath","Abjure Enemy","Vow of Enmity"] and not is_instance_valid(target):
		game._show_combat_notice("%s needs a target in range" % id)
		return
	if id=="Control Undead":
		target=game._selected_enemy(30.0*game.FOOT)
		if not is_instance_valid(target) or str(game.enemies.mob_for_target(target).get("stats",{}).get("creature_type",""))!="undead":
			game._show_combat_notice("Control Undead needs an undead target within 30 ft")
			return
	game.spend_rest_resource(POOL)
	if bonus:game.player_actions=game.ACTIONS.spend(game.player_actions,"bonus")
	else:game._spend_primary_action()
	var save_dc:int=dc(game)
	match id:
		"Sacred Weapon":
			game.set_meta("sacred_weapon",Time.get_ticks_msec()+60000)
			game._show_combat_notice("Sacred Weapon: +%d to attack rolls for a minute" % maxi(1,game.CORE.modifier(int(game.player_character.get("scores",{}).get("CHA",10)))))
		"Turn the Unholy":
			var r:Dictionary=game.enemies.scare(30.0,save_dc,["fiend","undead"])
			game._show_combat_notice("Turn the Unholy (DC %d): %d of %d turned" % [save_dc,int(r.turned),int(r.undead)])
		"Turn the Faithless":
			var r2:Dictionary=game.enemies.scare(30.0,save_dc,["fey","fiend"])
			game._show_combat_notice("Turn the Faithless (DC %d): %d of %d turned" % [save_dc,int(r2.turned),int(r2.undead)])
		"Dreadful Aspect":
			var r3:Dictionary=game.enemies.scare(30.0,save_dc,[])
			game._show_combat_notice("Dreadful Aspect (DC %d): %d of %d frightened" % [save_dc,int(r3.turned),int(r3.undead)])
		"Abjure Enemy":
			var r4:Dictionary=game.enemies.scare(60.0,save_dc,[],target)
			game._show_combat_notice("Abjure Enemy (DC %d): %s" % [save_dc,"frightened" if int(r4.turned)>0 else "resisted"])
		"Nature's Wrath":
			var mob:Dictionary=game.enemies.mob_for_target(target)
			if game.enemies._mob_saves_against_spell(mob,"STR",save_dc):game._show_combat_notice("Nature's Wrath: resisted")
			else:
				game.enemies.apply_target_condition(target,"restrained","Nature's Wrath",game.ACTIONS.ROUND_SECONDS)
				game._show_combat_notice("Nature's Wrath: restrained")
		"Vow of Enmity":
			game.set_meta("vow_target",target)
			game.set_meta("vow_of_enmity",Time.get_ticks_msec()+60000)
			game._show_combat_notice("Vow of Enmity: advantage against this creature")
		"Control Undead":
			var mob2:Dictionary=game.enemies.mob_for_target(target)
			if game.enemies._mob_saves_against_spell(mob2,"WIS",save_dc):game._show_combat_notice("Control Undead: resisted")
			else:
				game.enemies.apply_target_condition(target,"charmed","Control Undead",3600.0)
				game._show_combat_notice("Control Undead: charmed for an hour")
	game._reveal_attack_noise()
	game._save_combat_status()
	game._update_combat_hud()

## Called for every player strike: Sacred Weapon and Vow of Enmity.
static func modify_strike(game:Node,strike:Dictionary,target:CharacterBody3D)->void:
	if game._hero_class!="Paladin":return
	if strike.has("saving_throw") or str(strike.get("weapon",""))=="":return
	if effect_left(game,"sacred_weapon")>0.0:
		strike["attack_bonus"]=int(strike.get("attack_bonus",0))+maxi(1,game.CORE.modifier(int(game.player_character.get("scores",{}).get("CHA",10))))
	if effect_left(game,"vow_of_enmity")>0.0 and game.get_meta("vow_target",null)==target:strike["advantage"]=true
