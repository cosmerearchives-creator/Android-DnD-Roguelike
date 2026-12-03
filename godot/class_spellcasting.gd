extends RefCounted
## Level-one shared casting and spell preparation rules.
const SPELLS=preload("res://level_one_spells.gd")
const CORE=preload("res://character_rules.gd")
const REST=preload("res://rest_rules.gd")
const FIRST_LEVEL_SLOTS:="spell_slots_1"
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

static func register_resources(class_id:String,scores:Dictionary,state:Dictionary)->void:
	if not is_caster(class_id):return
	REST.register_resource(state,FIRST_LEVEL_SLOTS,2,"long")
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

static func strike_profile(class_id:String,scores:Dictionary,spell:String)->Dictionary:
	var detail:=SPELLS.detail(spell)
	var damage:Array=detail.get("damage",[])
	if damage.is_empty():return {}
	return {"attack_bonus":attack_bonus(class_id,scores),"damage_dice":int(damage[0]),
		"damage_sides":int(damage[1]),"damage_bonus":0,"attack_type":str(damage[2]),
		"saving_throw":str(detail.get("save","")),"save_dc":save_dc(class_id,scores),
		"melee":bool(detail.get("attack",false)) and int(detail.range)==5}
