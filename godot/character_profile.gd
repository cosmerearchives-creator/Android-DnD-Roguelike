extends RefCounted
## Save-compatible level-one rolled ability and racial choice records.
const CORE=preload("res://character_rules.gd")
const RACE=preload("res://racial_rules.gd")
const WEAPONS=preload("res://weapon_stats.gd")
const LANGUAGES=["Abyssal","Celestial","Common","Deep Speech","Draconic","Dwarvish","Elvish","Giant","Gnomish","Goblin","Halfling","Infernal","Orc","Primordial","Aquan","Sylvan","Undercommon","Gith"]
const TOOLS=["Smith's Tools","Brewer's Supplies","Mason's Tools","Tinker's Tools","Herbalism Kit","Thieves' Tools","Calligrapher's Supplies","Cartographer's Tools","Carpenter's Tools","Cook's Utensils","Glassblower's Tools","Jeweler's Tools","Navigator's Tools","Weaver's Tools"]

static func read(profile:ConfigFile)->Dictionary:
    var race:String=str(profile.get_value("hero","race",""))
    var subrace:String=str(profile.get_value("hero","subrace",""))
    var rolled:Array=profile.get_value("hero","rolled_scores",[])
    var assigned:Array=profile.get_value("hero","assigned_scores",[])
    var choices:Dictionary=profile.get_value("hero","racial_choices",{})
    if not choices is Dictionary:choices={}
    var racial:Dictionary=RACE.profile(race,subrace)
    var valid_scores:bool=CORE.valid_assignment(rolled,assigned)
    var valid_choices:bool=not racial.is_empty() and choices_valid(racial,choices)
    var base:Dictionary={}
    if valid_scores:
        for i in 6:base[CORE.ABILITIES[i]]=int(assigned[i])
    var final_scores:Dictionary=RACE.adjusted_abilities(base,race,subrace,choices.get("abilities",[])) if valid_scores and valid_choices else {}
    return {"race":race,"subrace":subrace,"rolled":rolled,"assigned":assigned,"choices":choices,
        "scores":final_scores,"valid_scores":valid_scores,"valid_choices":valid_choices,"complete":not final_scores.is_empty()}

static func choices_valid(racial:Dictionary,choices:Dictionary)->bool:
    if not CORE.validate_choice(racial,choices):return false
    var skills:Array=choices.get("skills",[])
    var weapons:Array=choices.get("weapons",[])
    for weapon in weapons:
        if str(WEAPONS.data(str(weapon)).get("category",""))!="martial":return false
        if weapon in racial.get("weapons",[]):return false
    for tool in choices.get("tools",[]):
        if racial.has("tool_choices") and tool not in racial.tool_choices:return false
        if tool not in TOOLS:return false
    for lang in choices.get("languages",[]):
        if lang not in LANGUAGES:return false
    return true

static func default_choices(racial:Dictionary)->Dictionary:
    return {"skills":[],"tools":[],"weapons":[],"abilities":[],"languages":[]}

static func skills_for(record:Dictionary)->Array:
    var racial:Dictionary=RACE.profile(str(record.get("race","")),str(record.get("subrace","")))
    var result:Array=racial.get("skills",[]).duplicate()
    for skill in record.get("choices",{}).get("skills",[]):
        if skill not in result:result.append(skill)
    return result

static func score(record:Dictionary,ability:String)->int:
    return int(record.get("scores",{}).get(ability,10))

static func has_scores(record:Dictionary)->bool:
    return bool(record.get("complete",false))
const CLASS_SAVES={
    "Barbarian":["STR","CON"],"Bard":["DEX","CHA"],"Cleric":["WIS","CHA"],
    "Druid":["INT","WIS"],"Fighter":["STR","CON"],"Monk":["STR","DEX"],
    "Paladin":["WIS","CHA"],"Ranger":["STR","DEX"],"Rogue":["DEX","INT"],
    "Sorcerer":["CON","CHA"],"Warlock":["WIS","CHA"],"Wizard":["INT","WIS"]
}

static func saving_throw_bonus(record:Dictionary,character_class:String,ability:String,level:int=1)->int:
    var proficiency:Array=CLASS_SAVES.get(character_class,[])
    return CORE.modifier(score(record,ability))+(CORE.proficiency_bonus(level) if ability in proficiency else 0)
const CLASS_HIT_DICE={
    "Barbarian":12,"Bard":8,"Cleric":8,"Druid":8,"Fighter":10,"Monk":8,
    "Paladin":10,"Ranger":10,"Rogue":8,"Sorcerer":6,"Warlock":8,"Wizard":6
}
static func level_one_max_hp(record:Dictionary,character_class:String)->int:
    var maximum:int=int(CLASS_HIT_DICE.get(character_class,10))
    var result:int=maxi(1,maximum+CORE.modifier(score(record,"CON")))
    if str(record.get("subrace",""))=="Hill Dwarf":result+=1
    return result
