extends "res://encounter_person.gd"
## Someone standing about who has not noticed you. Sleight of Hand lifts something from them:
## a potion from a commoner, a weapon from clergy (Dexterity 12), a magic one from a seasoned
## adventurer (Dexterity 16). A Shifter fights bare-handed, so is given armour instead.
const POTIONS:=preload("res://healing_potions.gd")
const WEAPONS:=preload("res://origin_weapons.gd")
const DEXTERITY_NEEDED:={"commoner":0,"clergy":12,"adventurer":16}
## The heroes' own one-of-a-kind weapons are never lifted from strangers.
const SIGNATURE:=["sunforged_scepter","voidreaver_greatsword","azuremoon_bow","azure_starforged_cannon","mindcrystal_staff"]
const ARMOUR:=["leather_armor","studded_leather","chain_shirt","scale_mail","chain_mail"]
const MAGIC_ARMOUR:="robe_of_wisdom"

func prompt()->String:return "Slip up to the %s" % called().to_lower()

func _build()->void:
	_person("Idle_4","",2.25)

func dexterity_needed()->int:
	return int(DEXTERITY_NEEDED[kind()])

## Every weapon type one of the heroes can hold, and the shield.
## Types no hero's class can use under 2014 rules, though their model could hold them.
const UNUSABLE:=["longbow","heavy_crossbow","hand_crossbow"]

static func weapon_pool()->Array[String]:
	var pool:Array[String]=[]
	for hero in WEAPONS.ALLOWED:
		for id:String in WEAPONS.ALLOWED[hero]:
			if id not in SIGNATURE and id not in UNUSABLE and id not in pool:pool.append(id)
	pool.append("shield")
	return pool

## [item, how many pluses]
func roll_loot()->Array:
	return loot_for(kind(),str(game.player_character.get("race",""))=="Shifter",rng)

## The three steps of reward, shared with the old chest.
static func loot_for(step:String,shifter:bool,rng:RandomNumberGenerator)->Array:
	match step:
		"commoner":
			var pick:=rng.randi_range(1,100)
			for row in POTIONS.CHEST_ODDS:
				pick-=int(row[1])
				if pick<=0:return [str(row[0]),0]
			return ["potion_healing",0]
		"clergy":
			var pool:Array=ARMOUR.duplicate() if shifter else weapon_pool()+ARMOUR
			return [str(pool[rng.randi_range(0,pool.size()-1)]),0]
	if shifter:return [MAGIC_ARMOUR,0]
	var magic:Array=weapon_pool()
	magic.append(MAGIC_ARMOUR)
	var id:=str(magic[rng.randi_range(0,magic.size()-1)])
	return [id,0 if id==MAGIC_ARMOUR else 1]
func _use()->void:
	var words:="Lift something while they are not looking"
	var needed:=dexterity_needed()
	var choice:Array=skill_choice(words,_steal)
	if trained() and needed>0 and game.CHAR_PROFILE.score(game.player_character,"DEX")<needed:
		choice=["%s  (Sleight of Hand, needs Dexterity %d)" % [words,needed],_steal,false]
	TALK.open(game,called(),"They haven't noticed you. Their belongings hang loose at their side.",[choice,["Leave them be."]])

func _steal()->void:
	state="done"
	solved()
	var loot:=roll_loot()
	var bag=game.INVENTORY.new()
	bag.add_item(loot[0],0,loot[1])
	var named:=str(bag.detail(loot[0]).get("name",loot[0]))+(" +%d" % loot[1] if int(loot[1])>0 else "")
	game.get_node("TalkBox").say("Sleight of Hand","One light touch and they are none the wiser. You come away with: %s.\n\nWhatever is left of it turns into Essence when you get back to town." % named,[["Slip away."]])
