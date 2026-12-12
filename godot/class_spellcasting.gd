extends RefCounted
## Level-one shared casting and spell preparation rules.
const SPELLS=preload("res://level_one_spells.gd")
const CORE=preload("res://character_rules.gd")
const REST=preload("res://rest_rules.gd")
# Actual mana resource; the legacy constant name remains a migration alias.
const MANA:="mana"
const FIRST_LEVEL_SLOTS:=MANA
const ARCANE_RECOVERY:="wizard_arcane_recovery"
const WARDING_FLARE:="warding_flare_uses"
## Clerics gain Channel Divinity at level 2: one use, back after a short or long rest.
const CHANNEL_DIVINITY:="channel_divinity"
const WAR_PRIEST:="war_priest_uses"
const ONE_DAY:=86400.0

static func is_caster(class_id:String)->bool:
	return class_id in ["Wizard","Cleric","Artificer","Paladin"]

## Paladins gain spellcasting (and a mana pool) at level 2.
const PALADIN_CASTING_LEVEL:=2
const PALADIN_MANA:=2

static func casts_at_level(class_id:String,level:int)->bool:
	return is_caster(class_id) and (class_id!="Paladin" or level>=PALADIN_CASTING_LEVEL)

## Fighters casting as Eldritch Knights from level 3 (Intelligence, a small mana pool).
static func eldritch_knight(class_id:String,record:Dictionary)->bool:
	return (class_id=="Fighter" and int(record.get("level",1))>=3 and str(record.get("subclass","")).begins_with("Eldritch Knight")) \
		or (class_id=="Rogue" and int(record.get("level",1))>=3 and str(record.get("subclass","")).begins_with("Arcane Trickster"))
## Arcane Tricksters favour enchantment and illusion; Sleep is the one such spell that is live.
const ARCANE_TRICKSTER_SPELLS:=["Sleep","Shield","Magic Missile"]
const ARCANE_TRICKSTER_CANTRIPS:=["Minor Illusion","Fire Bolt"]
const ELDRITCH_KNIGHT_SPELLS:=["Shield","Magic Missile","Burning Hands","Thunderwave","Mage Armor"]
const ELDRITCH_KNIGHT_CANTRIPS:=["Fire Bolt","Shocking Grasp"]

static func light_domain(record:Dictionary)->bool:
	return str(record.get("subclass",""))=="Light Domain"

static func casting_modifier(class_id:String,scores:Dictionary)->int:
	return CORE.modifier(int(scores.get(SPELLS.ability(class_id),10)))

static func attack_bonus(class_id:String,scores:Dictionary)->int:
	return casting_modifier(class_id,scores)+CORE.proficiency_bonus(1)

static func save_dc(class_id:String,scores:Dictionary)->int:
	return 8+attack_bonus(class_id,scores)

## Forests of Hell custom 2014 rules: all level-eligible spells/cantrips
## are known and available. Legacy saved preparation lists never lock casts.
static func preparation_options(class_id:String,_spellbook:Array)->Array:
	return SPELLS.first_level(class_id) if is_caster(class_id) else []

static func listed(selected:Array,options:Array)->Array:
	var result:Array=[]
	for spell in selected:
		if spell in options and spell not in result:result.append(spell)
	return result

static func prepared(class_id:String,_scores:Dictionary,_spellbook:Array,_selected:Array)->Array:
	# Read-only compatibility with old saves; no per-day preparation mechanic.
	return SPELLS.first_level(class_id) if is_caster(class_id) else []

static func available_spells(class_id:String,record:Dictionary)->Array:
	if eldritch_knight(class_id,record):
		return (ARCANE_TRICKSTER_CANTRIPS+ARCANE_TRICKSTER_SPELLS) if class_id=="Rogue" else (ELDRITCH_KNIGHT_CANTRIPS+ELDRITCH_KNIGHT_SPELLS)
	var unlocked:Array=SPELLS.cantrips(class_id)
	if str(record.get("race",""))=="Aasimar" and "Light" not in unlocked:unlocked.append("Light")
	if not is_caster(class_id) or not casts_at_level(class_id,int(record.get("level",1))):return unlocked
	# Preserve racial cantrips without needing Wizard cantrip selection.
	if str(record.get("subrace",""))=="Forest Gnome" or str(record.get("origin_id",""))=="unknown_gnome":
		if "Minor Illusion" not in unlocked:unlocked.append("Minor Illusion")
	if class_id=="Paladin" and int(record.get("level",1))>=3:
		var oath_spells:Array=["Sanctuary"] if str(record.get("subclass","")).begins_with("Oath of Devotion") else ["Bane"] if str(record.get("subclass","")).begins_with("Oath of Vengeance") else ["Inflict Wounds"] if str(record.get("subclass","")).begins_with("Oathbreaker") else []
		for spell in oath_spells:
			if spell not in unlocked:unlocked.append(spell)
	if class_id=="Artificer" and int(record.get("level",1))>=3:
		# Specialist spells are always prepared.
		var extra:Array=["Shield","Thunderwave"] if str(record.get("subclass","")).begins_with("Artillerist") else ["Healing Word","Ray of Sickness"] if str(record.get("subclass","")).begins_with("Alchemist") else ["Shield"] if str(record.get("subclass","")).begins_with("Battle Smith") else []
		for spell in extra:
			if spell not in unlocked:unlocked.append(spell)
	if int(record.get("level",1))>=1:
		var regular:Array=SPELLS.first_level(class_id)
		if class_id=="Cleric" and light_domain(record):
			regular.erase("Divine Favor")
			regular.append_array(["Burning Hands","Faerie Fire"])
		for spell in regular:
			if spell not in unlocked:unlocked.append(spell)
	return unlocked

const VERBAL_ONLY := ["Command", "Healing Word", "Thaumaturgy"]
const MATERIAL_SPELLS := [
	"Bane", "Bless", "Chromatic Orb", "Create or Destroy Water", "False Life", "Grease",
	"Jump", "Light", "Longstrider", "Mage Armor", "Protection from Evil and Good",
	"Resistance", "Sanctuary", "Shield of Faith", "Sleep", "Witch Bolt",
]

static func component_blocker(spell:String,can_speak:bool,gear:Dictionary)->String:
	# Material components, focus and prepared spells are removed by approval.
	# Retain the existing verbal/somatic rules without requiring those objects.
	if spell!="True Strike" and not can_speak:return "Cannot speak"
	var somatic:bool=spell!="Light" and spell not in VERBAL_ONLY
	if somatic and not bool(gear.get("free_hand",false)):return "Free a hand"
	return ""

static func ritual_spells(class_id:String,record:Dictionary)->Array:
	return available_spells(class_id,record).filter(func(spell):return bool(SPELLS.detail(spell).get("ritual",false)))

static func preparation_seconds(previous: Array, selected: Array) -> float:
	if previous.size() == selected.size() and selected.all(func(spell): return spell in previous):
		return 0.0
	# All spells selectable for these level-one preparations cost one minute.
	return selected.size() * 60.0

const SLOT_SELECTION := ["Lowest Available", "Highest Available", "Manual"]
const EXTRA_DAMAGE_DICE := ["Burning Hands","Chromatic Orb","Guiding Bolt","Inflict Wounds",
	"Ray of Sickness","Thunderwave","Witch Bolt"]
const EXTRA_TARGETS := ["Bane","Command","Magic Missile"]

static func available_slot_levels(class_id: String, state: Dictionary) -> Array[int]:
	# Only first-level spells are currently live. Higher levels must be
	# explicitly implemented; sufficient mana alone does not unlock a tier.
	var levels:Array[int]=[]
	if not is_caster(class_id) and not (class_id in ["Fighter","Rogue"] and state.get("resources",{}).has(MANA)):return levels
	var budget:int=remaining(state,MANA)
	for tier in state.get("mana_spell_levels",[1]):
		var n:int=int(tier)
		if n>0 and n<=9 and budget>=n and n not in levels:levels.append(n)
	levels.sort()
	return levels

static func slot_resource(_class_id: String, _level: int) -> String:
	return MANA

static func spend_mana(state:Dictionary,amount:int)->bool:
	if amount<=0:return true
	var resources:Dictionary=state.get("resources",{}).duplicate(true)
	var pool:Dictionary=resources.get(MANA,{})
	if int(pool.get("remaining",0))<amount:return false
	pool["remaining"]=int(pool.get("remaining",0))-amount
	resources[MANA]=pool
	state["resources"]=resources
	return true

static func slot_benefit(spell: String, level: int) -> String:
	var tiers := maxi(0, level - 1)
	if tiers == 0: return "base effect"
	if spell in EXTRA_DAMAGE_DICE: return "+%d damage dice" % tiers
	if spell in EXTRA_TARGETS: return "+%d %s" % [tiers, "darts" if spell == "Magic Missile" else "targets"]
	if spell in ["Bless", "Longstrider"]: return "additional targets require allies"
	if spell == "Create or Destroy Water": return "+%d ft area" % (5 * tiers)
	if spell in ["Cure Wounds","Healing Word"]: return "+%d healing dice" % tiers
	if spell == "Sleep": return "+%dd8 HP" % (2 * tiers)
	if spell == "Fog Cloud": return "+%d ft radius" % (20 * tiers)
	if spell == "False Life": return "+%d temporary HP" % (5 * tiers)
	return "base effect"

static func casting_cycles(seconds: float) -> int:
	return maxi(1, ceili(seconds / 6.0))

static func preferred_reaction(priority: Array[String], eligible: Array[String]) -> String:
	for name in priority:
		if name in eligible: return name
	return ""

static func register_resources(class_id:String,scores:Dictionary,state:Dictionary,record:Dictionary={})->void:
	if eldritch_knight(class_id,record):
		REST.register_resource(state,MANA,2,"long")
		return
	if not casts_at_level(class_id,int(record.get("level",1))):return
	var resources:Dictionary=state.get("resources",{}).duplicate(true)
	# Preserve resources from older slot-based saves without duplicating points.
	if not resources.has(MANA) and resources.has("spell_slots_1"):
		resources[MANA]=resources["spell_slots_1"].duplicate(true)
	resources.erase("spell_slots_1")
	state["resources"]=resources
	var level:int=int(record.get("level",1))
	var points:int=(2 if level<2 else 3 if level==2 else 4) if class_id in ["Bard","Cleric","Druid","Sorcerer","Wizard"] else (PALADIN_MANA if level<=2 else PALADIN_MANA+1) if class_id in ["Paladin","Artificer"] else 2
	REST.register_resource(state,MANA,points,"long")
	if class_id=="Cleric":
		var resource:=WARDING_FLARE if light_domain(record) else WAR_PRIEST
		REST.register_resource(state,resource,maxi(1,casting_modifier(class_id,scores)),"long")
		if int(record.get("level",1))>=2:REST.register_resource(state,CHANNEL_DIVINITY,1,"short")

static func remaining(state:Dictionary,id:String)->int:
	return int(state.get("resources",{}).get(id,{}).get("remaining",0))

static func can_recover_arcane_slot(state:Dictionary,elapsed:float)->bool:
	var slots:Dictionary=state.get("resources",{}).get(FIRST_LEVEL_SLOTS,{})
	return int(slots.get("remaining",0))<int(slots.get("max",0)) and floori(float(state.get(ARCANE_RECOVERY,-ONE_DAY))/ONE_DAY)<floori(elapsed/ONE_DAY)

static func recover_arcane_slot(state:Dictionary,elapsed:float)->bool:
	if not can_recover_arcane_slot(state,elapsed):return false
	var resources:Dictionary=state.get("resources",{}).duplicate(true)
	var slots:Dictionary=resources[FIRST_LEVEL_SLOTS]
	slots["remaining"]=int(slots.remaining)+1
	state["resources"]=resources
	state[ARCANE_RECOVERY]=elapsed
	return true

# An effect enters the menu only when its full base effect has a live resolver.
const LIVE := ["Fire Bolt","Poison Spray","Sacred Flame","Inflict Wounds","Cure Wounds","Healing Word","Blade Ward","Mage Armor","False Life","Shield of Faith","Divine Favor","Longstrider","Guiding Bolt","Ray of Frost","Ray of Sickness","Burning Hands","Thunderwave","Shield","Magic Missile","Sleep","Grease","Fog Cloud","Faerie Fire","Detect Magic","Bless","Resistance","Sanctuary","Shocking Grasp","Expeditious Retreat","Guidance","Light","Acid Splash","True Strike","Jump","Bane","Witch Bolt","Chromatic Orb","Protection from Evil and Good","Command","Chill Touch","Create or Destroy Water","Thaumaturgy"]
const COMMANDS := ["Approach","Drop","Flee","Grovel","Halt"]
const ORB_DAMAGE_TYPES := ["acid","cold","fire","lightning","poison","thunder"]
const PROTECTED_CREATURE_TYPES := ["aberration","celestial","elemental","fey","fiend","undead"]

static func action_cost(spell:String)->String:
	if bool(SPELLS.detail(spell).get("reaction",false)):return "reaction"
	return "bonus" if bool(SPELLS.detail(spell).get("bonus",false)) else "action"

static func in_self_area(spell:String,offset:Vector2,forward:Vector2,feet_to_meters:float)->bool:
	var depth:=offset.dot(forward)
	var side:=absf(offset.cross(forward))
	var reach:=15.0*feet_to_meters
	if depth<0.0 or depth>reach:return false
	if spell=="Burning Hands":return side<=depth*0.5
	return spell=="Thunderwave" and side<=reach*0.5

static func is_ground_spell(spell:String)->bool:
	return spell in ["Sleep","Grease","Fog Cloud","Faerie Fire"]

static func segment_intersects_sphere(origin:Vector3,destination:Vector3,center:Vector3,radius:float)->bool:
	var segment:=destination-origin
	var nearest:=origin
	var length_squared:=segment.length_squared()
	if length_squared>0.0:nearest+=segment*clampf((center-origin).dot(segment)/length_squared,0.0,1.0)
	return nearest.distance_squared_to(center)<=radius*radius

static func in_grease(point:Vector3,center:Vector3,feet_to_meters:float)->bool:
	var offset:=point-center
	return absf(offset.x)<=5.0*feet_to_meters and absf(offset.z)<=5.0*feet_to_meters and absf(offset.y)<=feet_to_meters*2.0

static func strike_profile(class_id:String,scores:Dictionary,spell:String,slot_level:=1,character_level:=1)->Dictionary:
	var detail:=SPELLS.detail(spell)
	var damage:Array=detail.get("damage",[])
	if damage.is_empty():return {}
	var dice := int(damage[0])
	if spell in EXTRA_DAMAGE_DICE: dice += maxi(0, slot_level - 1)
	elif bool(detail.get("cantrip", false)):
		for threshold in [5, 11, 17]:
			if character_level >= threshold: dice += 1
	return {"attack_bonus":attack_bonus(class_id,scores),"damage_dice":dice,
		"damage_sides":int(damage[1]),"damage_bonus":0,"attack_type":str(damage[2]),
		"saving_throw":str(detail.get("save","")),"save_dc":save_dc(class_id,scores),
		"melee":bool(detail.get("attack",false)) and int(detail.range)==5}
