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
    if str(profile.get_value("hero","origin_id",""))=="unknown_shifter" and race=="Shifter" and subrace=="Longtooth" and valid_scores and valid_choices:
        final_scores=preload("res://predefined_shifter.gd").profile(assigned).get("scores",{})
    var selected_class:String=str(profile.get_value("hero","class","Fighter"))
    var background:String=str(profile.get_value("hero","background","Soldier"))
    var class_skills:Array=profile.get_value("hero","class_skills",[])
    var extra_skills:Array=profile.get_value("hero","background_skill_replacements",[])
    var fighting_style:String=str(profile.get_value("hero","fighting_style","Defense"))
    var spells:Array=profile.get_value("hero","spellbook",[])
    var cantrips:Array=profile.get_value("hero","cantrips",[])
    var prepared:Array=profile.get_value("hero","prepared_spells",[])
    var equipment:Dictionary=profile.get_value("hero","starting_equipment",{})
    var background_languages:Array=profile.get_value("hero","background_languages",[])
    var generation:String=str(profile.get_value("hero","generation",""))
    var origin_id:String=str(profile.get_value("hero","origin_id",""))
    var racial_skills:Array=profile.get_value("hero","racial_skills",[])
    return {"race":race,"subrace":subrace,"rolled":rolled,"assigned":assigned,"choices":choices,"origin_id":origin_id,"racial_skills":racial_skills,
        "scores":final_scores,"valid_scores":valid_scores,"valid_choices":valid_choices,"complete":not final_scores.is_empty(),
        "class":selected_class,"thieves_cant":bool(profile.get_value("hero","thieves_cant",selected_class=="Rogue")),"subclass":str(profile.get_value("hero","subclass","")),"background":background,"class_skills":class_skills,"expertise":profile.get_value("hero","expertise",[]),"background_skill_replacements":extra_skills,
        "fighting_style":fighting_style,"spellbook":spells,"cantrips":cantrips,"prepared_spells":prepared,"starting_equipment":equipment,"background_languages":background_languages,"generation":generation,
        "spell_rules":str(profile.get_value("hero","spell_rules",""))}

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
    for skill in record.get("class_skills",[]):
        if skill not in result:result.append(skill)
    var background:Dictionary=BACKGROUNDS.get(str(record.get("background","Soldier")),{})
    for skill in background.get("skills",[]):
        if skill not in result:result.append(skill)
    for skill in record.get("background_skill_replacements",[]):
        if skill not in result:result.append(skill)
    return result

static func expertise_options(record:Dictionary)->Array:
    var choices:=skills_for(record)
    if str(record.get("class",""))=="Rogue":choices.append("Thieves' Tools")
    return choices

static func expertise_valid(record:Dictionary)->bool:
    if str(record.get("class",""))!="Rogue":return true
    var chosen:Array=record.get("expertise",[])
    if chosen.size()!=2 or chosen[0]==chosen[1]:return false
    var options:=expertise_options(record)
    return chosen[0] in options and chosen[1] in options

static func score(record:Dictionary,ability:String)->int:
    return int(record.get("scores",{}).get(ability,10))

static func has_scores(record:Dictionary)->bool:
    return bool(record.get("complete",false))
const CLASS_SAVES={
    "Artificer":["CON","INT"],"Barbarian":["STR","CON"],"Bard":["DEX","CHA"],"Cleric":["WIS","CHA"],
    "Druid":["INT","WIS"],"Fighter":["STR","CON"],"Monk":["STR","DEX"],
    "Paladin":["WIS","CHA"],"Ranger":["STR","DEX"],"Rogue":["DEX","INT"],
    "Sorcerer":["CON","CHA"],"Warlock":["WIS","CHA"],"Wizard":["INT","WIS"]
}

static func saving_throw_bonus(record:Dictionary,character_class:String,ability:String,level:int=1)->int:
    var proficiency:Array=CLASS_SAVES.get(character_class,[])
    return CORE.modifier(score(record,ability))+(CORE.proficiency_bonus(level) if ability in proficiency else 0)
const CLASS_HIT_DICE={
    "Artificer":8,"Barbarian":12,"Bard":8,"Cleric":8,"Druid":8,"Fighter":10,"Monk":8,
    "Paladin":10,"Ranger":10,"Rogue":8,"Sorcerer":6,"Warlock":8,"Wizard":6
}
static func level_one_max_hp(record:Dictionary,character_class:String)->int:
    var maximum:int=int(CLASS_HIT_DICE.get(character_class,10))
    var constitution:int=CORE.modifier(score(record,"CON"))
    var level:int=maxi(1,int(record.get("level",1)))
    var result:int=maxi(1,maximum+constitution)
    # Each later level adds the 2014 fixed value of the Hit Die.
    result+=(level-1)*maxi(1,maximum/2+1+constitution)
    if str(record.get("subrace",""))=="Hill Dwarf":result+=level
    return result

# Level-one playable class and background data. Other class definitions remain deferred.
const CLASS_SKILLS={
    "Artificer":["Arcana","History","Investigation","Medicine","Nature","Perception","Sleight of Hand"],
    "Fighter":["Acrobatics","Animal Handling","Athletics","History","Insight","Intimidation","Perception","Survival"],
    "Wizard":["Arcana","History","Insight","Investigation","Medicine","Religion"],
    "Monk":["Acrobatics","Athletics","History","Insight","Religion","Stealth"],
    "Cleric":["History","Insight","Medicine","Persuasion","Religion"],
    "Paladin":["Athletics","Insight","Intimidation","Medicine","Persuasion","Religion"],
    "Rogue":["Acrobatics","Athletics","Deception","Insight","Intimidation","Investigation","Perception","Performance","Persuasion","Sleight of Hand","Stealth"]
}
const FIGHTING_STYLES=["Archery","Defense","Dueling","Great Weapon Fighting","Protection","Two-Weapon Fighting","Unarmed Fighting"]
const BACKGROUNDS={
    "Unselected":{"skills":[],"tools":[],"languages":0,"gold":0,"items":{}},
    "Soldier":{"skills":["Athletics","Intimidation"],"tools":["gaming set","land vehicles"],"languages":0,"gold":10,
        "items":{"rank_insignia":1,"common_clothes":1,"dice_set":1}},
    "Sage":{"skills":["Arcana","History"],"tools":[],"languages":2,"gold":10,
        "items":{"common_clothes":1}},
    "Acolyte":{"skills":["Insight","Religion"],"tools":[],"languages":2,"gold":15,
        "items":{"common_clothes":1,"incense":5,"vestments":1}},
    "Hermit":{"skills":["Medicine","Religion"],"tools":["herbalism kit"],"languages":1,"gold":5,
        "items":{}},
    "Guild Artisan":{"skills":["Insight","Persuasion"],"tools":["smith_tools"],"languages":1,"gold":15,
        "items":{"common_clothes":1}}
}
static func class_choice_valid(record:Dictionary)->bool:
    var name:String=str(record.get("class",""))
    if name not in CLASS_SKILLS:return false
    if str(record.get("background","")) not in BACKGROUNDS:return false
    var selected:Array=record.get("class_skills",[])
    var required_skills:int=4 if name=="Rogue" else 2
    if selected.size()!=required_skills:return false
    # An origin character keeps the same trained skills whatever class is picked.
    var origin_skills:Array=preload("res://hub_party_roster.gd").entry(str(record.get("origin_id",""))).get("skills",[])
    for skill in selected:
        if skill not in CLASS_SKILLS[name] and skill not in origin_skills:return false
    var replacement_count:int=duplicate_background_skills(record).size()
    var replacements:Array=record.get("background_skill_replacements",[])
    if replacements.size()!=replacement_count:return false
    var taken:Array=selected.duplicate()
    for racial_skill in record.get("racial_skills",[]):
        if racial_skill not in taken:taken.append(racial_skill)
    taken.append_array(BACKGROUNDS[str(record.get("background","Soldier"))]["skills"])
    for replacement in replacements:
        if not CORE.SKILLS.has(str(replacement)) or replacement in taken:return false
        taken.append(replacement)
    if name=="Fighter" and str(record.get("fighting_style","")) not in FIGHTING_STYLES:return false
    # Spell picks are checked by spell_loadout.gd; an empty place is filled with a suggestion.
    return true

# 2014 equipment choices use item IDs from the existing inventory catalog.
# Non-item PHB tools/items (component pouch, spellbook, arcane focus) require
# explicit catalog entries before production export.
const STARTING_EQUIPMENT_OPTIONS={
    "Fighter":[
        [{"chain_mail":1},{"leather_armor":1,"longbow":1,"arrow":20}],
        [{"longsword":1,"shield":1},{"greatsword":1}],
        [{"light_crossbow":1,"crossbow_bolt":20},{"handaxe":2}],
        [{"backpack":1,"bedroll":1,"ration":10,"waterskin":1,"rope_hemp":1}]
    ],
    "Wizard":[
        [{"quarterstaff":1},{"dagger":1}],
        [{},{}],
        [{"backpack":1,"bedroll":1,"ration":10,"waterskin":1}]
    ],
    "Cleric":[
        [{"mace":1},{"warhammer":1}],
        [{"scale_mail":1},{"leather_armor":1}]
    ],
    "Rogue":[
        [{"shortbow":1},{"rapier":1}],
        [{"leather_armor":1}],
        [{"thieves_tools":1},{"burglars_pack":1}]
    ],
    "Paladin":[
        [{"greatsword":1},{"longsword":1,"shield":1}],
        [{"chain_mail":1},{"scale_mail":1}]
    ],
    "Artificer":[
        [{"light_crossbow":1,"crossbow_bolt":20},{"mace":1}],
        [{"scale_mail":1},{"leather_armor":1}],
        [{"thieves_tools":1,"tinker_tools":1,"smith_tools":1}]
    ]
}
static func duplicate_background_skills(record:Dictionary)->Array:
    var background:Dictionary=BACKGROUNDS.get(str(record.get("background","Soldier")),{})
    var previous:Array=record.get("racial_skills",[]).duplicate()
    for skill in record.get("class_skills",[]):
        if skill not in previous:previous.append(skill)
    var duplicates:Array=[]
    for skill in background.get("skills",[]):
        if skill in previous:duplicates.append(skill)
        else:previous.append(skill)
    return duplicates

static func equipment_from_choices(character_class:String,selection:Array,background:String)->Dictionary:
    var groups:Array=STARTING_EQUIPMENT_OPTIONS.get(character_class,[])
    if selection.size()!=groups.size():return {}
    var result:Dictionary={}
    for i in groups.size():
        var options:Array=groups[i]
        var index:int=int(selection[i])
        if index<0 or index>=options.size():return {}
        for item in options[index]:
            result[item]=int(result.get(item,0))+int(options[index][item])
    if character_class=="Wizard":result["spellbook"]=1
    if character_class=="Cleric":
        result["shield"]=int(result.get("shield",0))+1
    for item in BACKGROUNDS.get(background,{}).get("items",{}):
        result[item]=int(result.get(item,0))+int(BACKGROUNDS[background]["items"][item])
    return result
