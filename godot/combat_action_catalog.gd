extends RefCounted
## Only already-implemented level-one actions, bonus actions and spells.
const CAST=preload("res://class_spellcasting.gd")
const WEAPON=preload("res://weapon_stats.gd")
const ACTIONS=preload("res://combat_action_rules.gd")
const SCHOOLS={
    "Acid Splash":"Conjuration",
    "Chill Touch":"Necromancy",
    "Fire Bolt":"Evocation",
    "Poison Spray":"Conjuration",
    "Ray of Frost":"Evocation",
    "Shocking Grasp":"Evocation",
    "Blade Ward":"Abjuration",
    "True Strike":"Divination",
    "Light":"Evocation",
    "Minor Illusion":"Illusion",
    "Sacred Flame":"Evocation",
    "Guidance":"Divination",
    "Resistance":"Abjuration",
    "Spare the Dying":"Necromancy",
    "Thaumaturgy":"Transmutation",
    "Burning Hands":"Evocation",
    "Chromatic Orb":"Evocation",
    "Magic Missile":"Evocation",
    "Ray of Sickness":"Necromancy",
    "Thunderwave":"Evocation",
    "Witch Bolt":"Evocation",
    "Mage Armor":"Abjuration",
    "Shield":"Abjuration",
    "False Life":"Necromancy",
    "Protection from Evil and Good":"Abjuration",
    "Sleep":"Enchantment",
    "Grease":"Conjuration",
    "Fog Cloud":"Conjuration",
    "Expeditious Retreat":"Transmutation",
    "Longstrider":"Transmutation",
    "Jump":"Transmutation",
    "Detect Magic":"Divination",
    "Guiding Bolt":"Evocation",
    "Inflict Wounds":"Necromancy",
    "Divine Favor":"Evocation",
    "Cure Wounds":"Evocation",
    "Healing Word":"Evocation",
    "Bless":"Enchantment",
    "Shield of Faith":"Abjuration",
    "Sanctuary":"Abjuration",
    "Bane":"Enchantment",
    "Command":"Enchantment",
    "Create or Destroy Water":"Transmutation"
}
const GENERAL_DESCRIPTIONS={
	"Weapon Attack":"Attack a creature using your equipped weapon's damage, reach and proficiency.",
	"Unarmed Strike":"Strike a creature within melee reach without a weapon.",
	"Dodge":"Until your next turn, incoming attacks are hindered while you remain able to act.",
	"Dash":"Gain additional movement for this six-second round.",
	"Disengage":"Move away from opponents without provoking opportunity attacks.",
	"Grapple":"Contest a nearby opponent to restrain its movement.",
	"Shove":"Contest a nearby opponent to push it away.",
	"Knock Prone":"Contest a nearby opponent to knock it prone.",
	"Hide":"Attempt to conceal yourself when the environment permits it.",
	"Search":"Use your Perception to locate nearby hidden creatures.",
	"War Priest":"Following an eligible weapon attack, make another attack as a bonus action.",
	"Off-Hand Attack":"Make a permitted two-weapon fighting bonus attack.",
	"Second Wind":"Regain hit points using your fighter's bonus action.",
	"Retreat Dash":"Use the Expeditious Retreat spell's bonus-action Dash.",
	"Cunning Dash":"Rogue Cunning Action: take the Dash action as a bonus action.",
	"Cunning Disengage":"Rogue Cunning Action: take the Disengage action as a bonus action.",
	"Cunning Hide":"Rogue Cunning Action: take the Hide action as a bonus action.",
	"Sustain Witch Bolt":"Deal continuing damage to the tethered target."
}
const SPECIFIC_DESCRIPTIONS={
    "Faerie Fire":"Outline creatures in colored light after a failed Dexterity save. Attacks against a visible outlined target have advantage.",
    "Mage Hand":"Create a spectral hand that can manipulate objects at a distance.",
    "Mending":"Repair a break or tear in an object you touch.",
    "Acid Splash":"Hurl a bead of acid at a nearby creature. It must evade the splash or take acid damage.",
    "Chill Touch":"A ghostly skeletal hand lashes out from range, inflicting necrotic damage and temporarily preventing healing.",
    "Fire Bolt":"Send a bright flame toward a target, dealing fire damage on a successful spell attack.",
    "Poison Spray":"Release a burst of poisonous mist at a creature very close to you; Constitution resists the damage.",
    "Ray of Frost":"Launch icy energy at a creature, inflicting cold damage and briefly reducing its movement.",
    "Shocking Grasp":"Channel electrical energy through your hand, striking a nearby creature and hindering its reactions.",
    "Blade Ward":"Protect yourself briefly against ordinary bludgeoning, piercing and slashing blows.",
    "True Strike":"Concentrate on an opponent to improve your next eligible attack against it.",
    "Light":"Cause an object you touch to glow and illuminate nearby surroundings for one hour.",
    "Minor Illusion":"Create a harmless visual object or sound to deceive or distract observers.",
    "Sacred Flame":"Radiant fire descends onto a visible creature; a Dexterity save avoids its damage.",
    "Guidance":"Give a creature a small magical bonus to a forthcoming ability check while you concentrate.",
    "Resistance":"Help a creature resist a forthcoming saving throw with a small magical bonus.",
    "Spare the Dying":"Stabilize a dying creature within touch range; the downed-ally resolver is not yet implemented.",
    "Thaumaturgy":"Create a minor supernatural sign such as amplified voice, flickering flames or harmless tremors.",
    "Burning Hands":"Fan a cone of fire out from your fingers. Creatures within the cone make Dexterity saves.",
    "Chromatic Orb":"Launch a sphere of chosen elemental energy at a creature; damage depends on the selected element.",
    "Magic Missile":"Send three magical darts that automatically hit permitted targets for force damage.",
    "Ray of Sickness":"Fire an unhealthy green ray that inflicts poison damage and may temporarily poison the target.",
    "Thunderwave":"Release thunderous force around you, damaging creatures and potentially pushing them away.",
    "Witch Bolt":"Maintain a crackling electrical arc to an opponent; concentration can sustain follow-up damage.",
    "Mage Armor":"Surround an unarmored creature with durable magical protection.",
    "Shield":"React to an incoming blow with a brief ward that raises Armor Class.",
    "False Life":"Gain temporary hit points from an infusion of necromantic energy.",
    "Protection from Evil and Good":"Ward a creature against several supernatural creature types while maintaining concentration.",
    "Sleep":"Send creatures in an area into magical slumber according to remaining hit points.",
    "Grease":"Coat a patch of ground in slippery grease that may cause creatures to fall.",
    "Fog Cloud":"Create an obscuring fog sphere for as long as your concentration holds.",
    "Expeditious Retreat":"Move with supernatural urgency, gaining repeated bonus-action dashes while concentrating.",
    "Longstrider":"Increase a creature's walking speed for one hour.",
    "Jump":"Triple a creature's jumping distance for a short period.",
    "Detect Magic":"Concentrate to sense magical traces around you and inspect nearby auras.",
    "Guiding Bolt":"Strike a creature with radiant light that also exposes it to the next attack.",
    "Inflict Wounds":"Deliver severe necrotic damage through a touch-range spell attack.",
    "Divine Favor":"Enrich your weapon attacks with radiant energy while you concentrate.",
    "Cure Wounds":"Heal a nearby living creature by laying hands on it.",
    "Healing Word":"Heal a creature you can see with a quick spoken enchantment.",
    "Bless":"Bolster several allies' attacks and saving throws while you concentrate.",
    "Shield of Faith":"Surround a creature with a defensive ward that increases its AC while you concentrate.",
    "Sanctuary":"Guard a creature from hostile attacks until the ward is broken by an eligible action.",
    "Bane":"Weaken several creatures' attack rolls and saving throws if they fail to resist.",
    "Command":"Issue a brief instruction that a creature may obey if it fails its Wisdom save.",
    "Create or Destroy Water":"Create clean water or remove water within the spell's permitted area."
}

const GENERAL_ACTIONS=["Dodge","Dash","Disengage","Grapple","Shove","Knock Prone","Hide","Search"]

static func spell_description(spell:String,d:Dictionary)->String:
	if SPECIFIC_DESCRIPTIONS.has(spell):return str(SPECIFIC_DESCRIPTIONS[spell])
	var kind:String="target" if str(d.get("target",""))=="enemy" else "area" if bool(d.get("area",false)) else "caster"
	return "An available spell affecting the %s, using the existing level-specific spell rules." % kind

static func spell_row(spell:String)->Dictionary:
	var d:Dictionary=CAST.SPELLS.detail(spell)
	var is_cantrip:bool=bool(d.get("cantrip",false)) or spell in ["Minor Illusion","Mage Hand","Mending"]
	var cost:String=CAST.action_cost(spell)
	var range_text:String="%d ft." % int(d.get("range",0))
	if bool(d.get("area",false)):
		match spell:
			"Burning Hands":range_text="15 ft. cone"
			"Thunderwave":range_text="15 ft. cube"
			"Sleep","Fog Cloud":range_text="20 ft. radius"
			"Grease":range_text="10 ft. square"
	var damage:Array=d.get("damage",[])
	var damage_text:String="—"
	var damage_kind:String=""
	if damage.size()>=3:
		damage_kind=str(damage[2]).to_lower()
		damage_text="%dd%d %s" % [int(damage[0]),int(damage[1]),str(damage[2])]
	return {"id":spell,"category":cost,
		"Mana Cost":"0" if is_cantrip else "1",
		"Range/Area":range_text,
		"Cost":"Bonus Action" if cost=="bonus" else "Action",
		"School":str(SCHOOLS.get(spell,"—")),
		"Counter":str(d.get("save","—"))+" Save" if d.has("save") else "Attack Roll" if bool(d.get("attack",false)) else "—",
		"Damage":damage_text,"DamageType":damage_kind,
		"description":spell_description(spell,d),
		"implemented":spell in CAST.LIVE,
		"kind":"spell","target":str(d.get("target","")),"area":bool(d.get("area",false))}

static func build(character_class:String,character:Dictionary,weapon_id:String)->Array[Dictionary]:
	var result:Array[Dictionary]=[]
	var wd:Dictionary=WEAPON.data(weapon_id)
	var weapon_name:String=weapon_id.replace("_"," ").capitalize() if weapon_id!="" else "Unarmed"
	var range:int=int(wd.get("reach_ft",5))
	if range<=0:range=5
	result.append({"id":"Weapon Attack" if weapon_id!="" else "Unarmed Strike","category":"action",
		"weapon_id":weapon_id,"Mana Cost":"0","Range/Area":"%d ft." % range,
		"Cost":"Action","School":"Weapon","Counter":"AC",
		"Damage":"%d-%d %s" % [int(wd.get("damage_dice",1)),int(wd.get("damage_dice",1))*int(wd.get("damage_sides",4)),str(wd.get("damage_type","bludgeoning")).capitalize()] if not wd.is_empty() else "1 + STR",
		"description":"Attack using your equipped %s. Uses the weapon's existing proficiency, damage and attack animation." % weapon_name,
		"kind":"weapon","DamageType":str(wd.get("damage_type","bludgeoning")).to_lower()})
	for general in GENERAL_ACTIONS:
		result.append({"id":general,"category":"action","Mana Cost":"0","Range/Area":"Self" if general in ["Dodge","Dash","Disengage","Hide","Search"] else "5 ft.",
			"Cost":"Action","School":"Martial","Counter":"Contest" if general in ["Grapple","Shove","Knock Prone"] else "—",
			"Damage":"—","description":str(GENERAL_DESCRIPTIONS.get(general,"")),"kind":"general"})
	if character_class=="Cleric":
		result.append({"id":"War Priest","category":"bonus","Mana Cost":"0","Range/Area":"Weapon reach",
			"Cost":"Bonus Action","School":"Martial","Counter":"AC","Damage":"Weapon",
			"description":GENERAL_DESCRIPTIONS["War Priest"],"kind":"general"})
	if character_class=="Rogue" and int(character.get("level",1))>=2:
		for cunning in ["Cunning Dash","Cunning Disengage","Cunning Hide"]:
			result.append({"id":cunning,"category":"bonus","Mana Cost":"0","Range/Area":"Self",
				"Cost":"Bonus Action","School":"Martial","Counter":"—","Damage":"—",
				"description":str(GENERAL_DESCRIPTIONS[cunning]),"kind":"general"})
	if character_class=="Wizard" and int(character.get("level",1))>=2:
		match str(character.get("subclass","")):
			"School of Divination":
				result.append({"id":"Portent","category":"free","Mana Cost":"0","Range/Area":"Self","Cost":"Free (one Portent die)","School":"Divination","Counter":"—","Damage":"—","description":"Two d20 are foretold after each long rest. Spend the best one to replace your next attack roll.","kind":"school"})
			"School of Enchantment":
				result.append({"id":"Hypnotic Gaze","category":"action","Mana Cost":"0","Range/Area":"5 ft.","Cost":"Action","School":"Enchantment","Counter":"WIS save","Damage":"—","description":"A creature within 5 ft that fails a Wisdom save is charmed and incapacitated for six seconds. Damage ends it.","kind":"school"})
	if character_class=="Cleric" and int(character.get("level",1))>=2:
		result.append({"id":"Turn Undead","category":"action","Mana Cost":"0","Range/Area":"30 ft.",
			"Cost":"Action (Channel Divinity)","School":"Divine","Counter":"WIS save","Damage":"—",
			"description":"Channel Divinity (once per short or long rest): each undead within 30 ft makes a Wisdom save. On a failure it is turned for 1 minute or until it takes damage: it flees from you, cannot attack and takes no reactions.",
			"kind":"general"})
		if str(character.get("subclass",""))=="Light Domain":
			result.append({"id":"Radiance of the Dawn","category":"action","Mana Cost":"0","Range/Area":"30 ft.",
				"Cost":"Action (Channel Divinity)","School":"Divine","Counter":"WIS save","Damage":"2d10 + level Radiant",
				"description":"Channel Divinity (once per short or long rest): sunlight bursts from you. Every hostile creature within 30 ft that you can see takes 2d10 + your cleric level radiant damage, half on a successful Wisdom save. Magical darkness within 30 ft is dispelled (no such effects exist yet).",
				"kind":"general","DamageType":"radiant"})
	if character_class=="Wizard":result.append_array(preload("res://wizard_school.gd").catalog(character))
	if character_class in ["Cleric","Wizard"]:result.append_array(preload("res://second_level_spells.gd").catalog(character,character_class))
	if character_class in ["Cleric","Wizard","Paladin"]:result.append_array(preload("res://extra_spells.gd").catalog(character,character_class))
	if character_class=="Artificer":result.append_array(preload("res://artificer_features.gd").catalog(character))
	if character_class=="Paladin":result.append_array(preload("res://paladin_oath.gd").catalog(character))
	if character_class=="Paladin" and int(character.get("level",1))>=2:
		result.append({"id":"Divine Smite","category":"bonus","Mana Cost":"1","Range/Area":"Weapon reach",
			"Cost":"Free (on hit)","School":"Divine","Counter":"AC","Damage":"2d8 Radiant (+1d8 vs undead or fiends)",
			"description":"Toggle: your next melee weapon hit spends 1 mana to deal 2d8 extra radiant damage (3d8 against undead or fiends); dice double on a critical hit. A miss costs nothing and the smite stays ready.",
			"kind":"toggle","DamageType":"radiant"})
	if character_class=="Fighter":result.append_array(preload("res://fighter_features.gd").catalog(character))
	if character_class=="Fighter":
		result.append({"id":"Second Wind","category":"bonus","Mana Cost":"0","Range/Area":"Self",
			"Cost":"Bonus Action","School":"Martial","Counter":"—","Damage":"1d10 + level healing",
			"description":GENERAL_DESCRIPTIONS["Second Wind"],"kind":"general"})
	if character_class=="Monk":
		result.append({"id":"Martial Arts Bonus Strike","category":"bonus","Mana Cost":"0","Range/Area":"5 ft.","Cost":"Bonus Action","School":"Martial","Counter":"AC","Damage":"1d4 + ability Bludgeoning","description":"Bonus-action unarmed attack after an eligible Monk primary attack.","kind":"monk","DamageType":"bludgeoning"})
		if int(character.get("level",1))>=2:
			result.append({"id":"Flurry of Blows","category":"bonus","Mana Cost":"0 (1 ki)","Range/Area":"5 ft.","Cost":"Bonus Action (1 ki)","School":"Martial","Counter":"AC","Damage":"2 unarmed strikes","description":"Ki: after your Attack action, spend 1 ki to make two unarmed strikes as a bonus action. At level 3 (Way of the Open Hand) the first hit can knock the target prone (Dexterity save) and the second can push it 15 ft (Strength save).","kind":"monk"})
			result.append({"id":"Patient Defense","category":"bonus","Mana Cost":"0 (1 ki)","Range/Area":"Self","Cost":"Bonus Action (1 ki)","School":"Martial","Counter":"—","Damage":"—","description":"Ki: spend 1 ki to take the Dodge action as a bonus action.","kind":"monk"})
			result.append({"id":"Step of the Wind: Dash","category":"bonus","Mana Cost":"0 (1 ki)","Range/Area":"Self","Cost":"Bonus Action (1 ki)","School":"Martial","Counter":"—","Damage":"—","description":"Ki: spend 1 ki to take the Dash action as a bonus action.","kind":"monk"})
			result.append({"id":"Step of the Wind: Disengage","category":"bonus","Mana Cost":"0 (1 ki)","Range/Area":"Self","Cost":"Bonus Action (1 ki)","School":"Martial","Counter":"—","Damage":"—","description":"Ki: spend 1 ki to take the Disengage action as a bonus action.","kind":"monk"})
		if int(character.get("level",1))>=3:
			var way:String=str(character.get("subclass",""))
			if way=="Way of Shadow":
				result.append({"id":"Shadow Arts: Darkvision","category":"action","Mana Cost":"0 (2 ki)","Range/Area":"Self","Cost":"Action (2 ki)","School":"Shadow","Counter":"—","Damage":"—","description":"Spend 2 ki to gain darkvision out to 60 ft for one hour.","kind":"monk"})
				result.append({"id":"Shadow Arts: Pass without Trace","category":"action","Mana Cost":"0 (2 ki)","Range/Area":"Self","Cost":"Action (2 ki)","School":"Shadow","Counter":"—","Damage":"—","description":"Spend 2 ki to gain +10 to Stealth checks for one hour.","kind":"monk"})
			elif way=="Way of the Four Elements":
				var discipline:String=str(character.get("discipline",""))
				if discipline=="Fangs of the Fire Snake":
					result.append({"id":"Fangs of the Fire Snake","category":"free","Mana Cost":"0 (1 ki)","Range/Area":"Self","Cost":"Free (1 ki)","School":"Elemental","Counter":"AC","Damage":"+1d10 Fire","description":"Spend 1 ki: for six seconds your unarmed strikes deal an extra 1d10 fire damage. (The extra 10 ft of reach is not built.)","kind":"monk","DamageType":"fire"})
				elif discipline=="Fist of Four Thunders":
					result.append({"id":"Fist of Four Thunders","category":"action","Mana Cost":"0 (2 ki)","Range/Area":"15 ft.","Cost":"Action (2 ki)","School":"Elemental","Counter":"CON save","Damage":"2d8 Thunder","description":"Spend 2 ki: every creature within 15 ft makes a Constitution save or takes 2d8 thunder damage and is pushed 10 ft; half damage on a success.","kind":"monk","DamageType":"thunder","area":true})
				elif discipline=="Water Whip":
					result.append({"id":"Water Whip","category":"action","Mana Cost":"0 (2 ki)","Range/Area":"30 ft.","Cost":"Action (2 ki)","School":"Elemental","Counter":"DEX save","Damage":"3d10 Bludgeoning","description":"Spend 2 ki: a creature within 30 ft makes a Dexterity save or takes 3d10 bludgeoning damage and is pulled to you and knocked prone; half damage and no pull on a success.","kind":"monk","DamageType":"bludgeoning"})
		if str(character.get("origin_id",""))=="unknown_shifter":
			result.append({"id":"Shifting","category":"bonus","Mana Cost":"0","Range/Area":"Self","Cost":"Bonus Action","School":"Primal","Counter":"—","Damage":"Temporary HP","description":"Shift for 60 seconds once per short or long rest. Gain level + CON modifier temporary HP.","kind":"monk"})
			result.append({"id":"End Shifting","category":"free","Mana Cost":"0","Range/Area":"Self","Cost":"Free","School":"Primal","Counter":"—","Damage":"—","description":"End Shifting voluntarily.","kind":"monk"})
			result.append({"id":"Longtooth Bite","category":"bonus","Mana Cost":"0","Range/Area":"5 ft.","Cost":"Bonus Action","School":"Primal","Counter":"AC","Damage":"1d6 + ability Piercing","description":"While shifted, replace the Martial Arts bonus strike with a piercing bite.","kind":"monk"})
	for spell in CAST.available_spells(character_class,character):
		# Reaction spells are also visible; the normal Actions panel assigns
		# them to a separate information category until an appropriate trigger.
		# Keep all eligible spells visible. An effect not yet implemented
		# is informational and must not be executable in gameplay.
		result.append(spell_row(str(spell)))
	return result
