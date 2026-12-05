extends RefCounted
## Only already-implemented level-one actions, bonus actions and spells.
const CAST=preload("res://class_spellcasting.gd")
const WEAPON=preload("res://weapon_stats.gd")
const ACTIONS=preload("res://combat_action_rules.gd")
const SCHOOLS={
	"Sacred Flame":"Evocation","Guiding Bolt":"Evocation","Healing Word":"Evocation",
	"Cure Wounds":"Evocation","Divine Favor":"Evocation","Shield of Faith":"Abjuration",
	"Bless":"Enchantment","Bane":"Enchantment","Sanctuary":"Abjuration",
	"Command":"Enchantment","Inflict Wounds":"Necromancy","Resistance":"Abjuration",
	"Guidance":"Divination","Light":"Evocation","Thaumaturgy":"Transmutation",
	"Fire Bolt":"Evocation","Burning Hands":"Evocation","Thunderwave":"Evocation",
	"Sleep":"Enchantment","Grease":"Conjuration","Fog Cloud":"Conjuration",
	"Magic Missile":"Evocation","Ray of Frost":"Evocation","Chill Touch":"Necromancy",
	"Detect Magic":"Divination","Expeditious Retreat":"Transmutation"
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
	"Sustain Witch Bolt":"Deal continuing damage to the tethered target."
}
const GENERAL_ACTIONS=["Dodge","Dash","Disengage","Grapple","Shove","Knock Prone","Hide","Search"]

static func spell_description(spell:String,d:Dictionary)->String:
	if spell=="Sacred Flame":return "Flame-like radiance descends on a visible creature. The target makes a Dexterity saving throw or takes radiant damage. Cover does not grant its usual benefit."
	if spell=="Guiding Bolt":return "A flash of light strikes one target in range, dealing radiant damage and granting advantage on the next attack against it."
	if spell=="Healing Word":return "A creature you can see regains hit points using a bonus action."
	if spell=="Shield of Faith":return "A shimmering field protects a creature you choose, increasing Armor Class while concentration lasts."
	if spell=="War Priest":return GENERAL_DESCRIPTIONS[spell]
	var kind:String="target" if str(d.get("target",""))=="enemy" else "area" if bool(d.get("area",false)) else "caster"
	return "Cast %s, affecting the %s in range. All effects and saving throws use the existing spell rules." % [spell,kind]

static func spell_row(spell:String)->Dictionary:
	var d:Dictionary=CAST.SPELLS.detail(spell)
	var is_cantrip:bool=bool(d.get("cantrip",false))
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
	if damage.size()>=3:damage_text="%dd%d %s" % [int(damage[0]),int(damage[1]),str(damage[2])]
	return {"id":spell,"category":cost,
		"Mana Cost":"0" if is_cantrip else "1",
		"Range/Area":range_text,
		"Cost":"Bonus Action" if cost=="bonus" else "Action",
		"School":str(SCHOOLS.get(spell,"—")),
		"Counter":str(d.get("save","—"))+" Save" if d.has("save") else "Attack Roll" if bool(d.get("attack",false)) else "—",
		"Damage":damage_text,
		"description":spell_description(spell,d),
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
		"kind":"weapon"})
	for general in GENERAL_ACTIONS:
		result.append({"id":general,"category":"action","Mana Cost":"0","Range/Area":"Self" if general in ["Dodge","Dash","Disengage","Hide","Search"] else "5 ft.",
			"Cost":"Action","School":"Martial","Counter":"Contest" if general in ["Grapple","Shove","Knock Prone"] else "—",
			"Damage":"—","description":str(GENERAL_DESCRIPTIONS.get(general,"")),"kind":"general"})
	if character_class=="Cleric":
		result.append({"id":"War Priest","category":"bonus","Mana Cost":"0","Range/Area":"Weapon reach",
			"Cost":"Bonus Action","School":"Martial","Counter":"AC","Damage":"Weapon",
			"description":GENERAL_DESCRIPTIONS["War Priest"],"kind":"general"})
	if character_class=="Fighter":
		result.append({"id":"Second Wind","category":"bonus","Mana Cost":"0","Range/Area":"Self",
			"Cost":"Bonus Action","School":"Martial","Counter":"—","Damage":"1d10 + level healing",
			"description":GENERAL_DESCRIPTIONS["Second Wind"],"kind":"general"})
	for spell in CAST.available_spells(character_class,character):
		if str(spell) not in CAST.LIVE:continue
		if CAST.action_cost(str(spell))=="reaction":continue
		result.append(spell_row(str(spell)))
	return result
