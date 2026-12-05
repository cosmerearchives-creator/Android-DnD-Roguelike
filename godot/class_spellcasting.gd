extends RefCounted
## Level-one shared casting and spell preparation rules.
const SPELLS=preload("res://level_one_spells.gd")
const CORE=preload("res://character_rules.gd")
const REST=preload("res://rest_rules.gd")
# Actual mana resource; the legacy constant name remains a migration alias.
const MANA:="mana"
const FIRST_LEVEL_SLOTS:=MANA
const ARCANE_RECOVERY:="wizard_arcane_recovery"
const WAR_PRIEST:="war_priest_uses"
const ONE_DAY:=86400.0

static func is_caster(class_id:String)->bool:
	return class_id in ["Wizard","Cleric"]

static func casting_modifier(class_id:String,scores:Dictionary)->int:
	return CORE.modifier(int(scores.get(SPELLS.ability(class_id),10)))

static func attack_bonus(class_id:String,scores:Dictionary)->int:
	return casting_modifier(class_id,scores)+CORE.proficiency_bonus(1)

static func save_dc(class_id:String,scores:Dictionary)->int:
	return 8+attack_bonus(class_id,scores)

static func preparation_options(class_id:String,spellbook:Array)->Array:
	if class_id=="Wizard":return listed(spellbook,SPELLS.WIZARD_FIRST)
	if class_id=="Cleric":
		var eligible:=SPELLS.CLERIC_FIRST.duplicate()
		for spell in SPELLS.DOMAIN:eligible.erase(spell)
		return eligible
	return []

static func listed(selected:Array,options:Array)->Array:
	var result:Array=[]
	for spell in selected:
		if spell in options and spell not in result:result.append(spell)
	return result

static func prepared(class_id:String,scores:Dictionary,spellbook:Array,selected:Array)->Array:
	var options:=preparation_options(class_id,spellbook)
	return listed(selected,options).slice(0,SPELLS.prepare_limit(class_id,int(scores.get(SPELLS.ability(class_id),10))))

static func available_spells(class_id:String,record:Dictionary)->Array:
	if not is_caster(class_id):return []
	var cantrips:=listed(record.get("cantrips",[]),SPELLS.cantrips(class_id)).slice(0,3)
	var spells:=prepared(class_id,record.get("scores",{}),record.get("spellbook",[]),record.get("prepared_spells",[]))
	if class_id=="Cleric":spells.append_array(SPELLS.DOMAIN)
	cantrips.append_array(spells)
	return cantrips

const VERBAL_ONLY := ["Command", "Healing Word", "Thaumaturgy"]
const MATERIAL_SPELLS := [
	"Bane", "Bless", "Chromatic Orb", "Create or Destroy Water", "False Life", "Grease",
	"Jump", "Light", "Longstrider", "Mage Armor", "Protection from Evil and Good",
	"Resistance", "Sanctuary", "Shield of Faith", "Sleep", "Witch Bolt",
]

static func component_blocker(spell: String, can_speak: bool, gear: Dictionary) -> String:
	if spell != "True Strike" and not can_speak: return "Cannot speak"
	var somatic := spell != "Light" and spell not in VERBAL_ONLY
	var material := spell in MATERIAL_SPELLS
	var free_hand := bool(gear.get("free_hand", false))
	var held_focus := bool(gear.get("held_focus", false))
	var displayed_symbol := bool(gear.get("displayed_symbol", false))
	var pouch := bool(gear.get("pouch", false))
	var costly := spell == "Chromatic Orb" or spell == "Protection from Evil and Good"
	if costly:
		if spell == "Chromatic Orb" and not bool(gear.get("diamond", false)): return "50 gp diamond required"
		if spell == "Protection from Evil and Good" and not bool(gear.get("holy_water", false)): return "Holy water required"
		if not free_hand: return "Free a hand for the material"
	elif material and not (held_focus or displayed_symbol or (pouch and free_hand)):
		return "Free a hand for the component pouch" if pouch else "Equip a focus or component pouch"
	if somatic and not free_hand and not (material and not costly and held_focus):
		return "Free a hand"
	return ""

static func ritual_spells(class_id: String, record: Dictionary) -> Array:
	var candidates := available_spells(class_id, record)
	if class_id == "Wizard":
		candidates = listed(record.get("spellbook", []), SPELLS.WIZARD_FIRST)
	return candidates.filter(func(spell): return bool(SPELLS.detail(spell).get("ritual", false)))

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
	if not is_caster(class_id):return levels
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

static func register_resources(class_id:String,scores:Dictionary,state:Dictionary)->void:
	if not is_caster(class_id):return
	var resources:Dictionary=state.get("resources",{}).duplicate(true)
	# Preserve resources from older slot-based saves without duplicating points.
	if not resources.has(MANA) and resources.has("spell_slots_1"):
		resources[MANA]=resources["spell_slots_1"].duplicate(true)
	resources.erase("spell_slots_1")
	state["resources"]=resources
	REST.register_resource(state,MANA,2,"long")
	if class_id=="Cleric":
		REST.register_resource(state,WAR_PRIEST,maxi(1,casting_modifier(class_id,scores)),"long")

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
const LIVE := ["Fire Bolt","Poison Spray","Sacred Flame","Inflict Wounds","Cure Wounds","Healing Word","Blade Ward","Mage Armor","False Life","Shield of Faith","Divine Favor","Longstrider","Guiding Bolt","Ray of Frost","Ray of Sickness","Burning Hands","Thunderwave","Shield","Magic Missile","Sleep","Grease","Fog Cloud","Detect Magic","Bless","Resistance","Sanctuary","Shocking Grasp","Expeditious Retreat","Guidance","Light","Acid Splash","True Strike","Jump","Bane","Witch Bolt","Chromatic Orb","Protection from Evil and Good","Command","Chill Touch","Create or Destroy Water","Thaumaturgy"]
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
	return spell in ["Sleep","Grease","Fog Cloud"]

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
