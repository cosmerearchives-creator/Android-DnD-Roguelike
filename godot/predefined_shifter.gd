extends RefCounted
## Approved predefined 2019 Eberron Longtooth Shifter: a Monk, or a Fighter.
## No invented character history, shifted model, skeleton or combat clips.
const CORE=preload("res://character_rules.gd")
const RACE=preload("res://racial_rules.gd")
const ACTIONS=preload("res://combat_action_rules.gd")
const ID="unknown_shifter"
const NAME="Unknown Shifter"
const MODEL="res://assets/origin_preview_local/unknown_shifter_source.glb"
const BASE=[12,15,13,8,14,10]
const ABILITIES=["STR","DEX","CON","INT","WIS","CHA"]
const CLASS_SKILLS=["Insight","Religion"]
const BACKGROUND_REPLACEMENTS=["Survival"]
const RACIAL_SKILL="Intimidation"
const BACKGROUND="Hermit"
const FEATURE="Tamed The Beast Within"
const DESCRIPTION="Through your search for spiritual peace, you have learned to harmonize your primal instincts with your inner discipline. Your Shifter abilities can scale with either Strength or Dexterity."
const SHIFT_SECONDS=60.0
const SHIFT_RESOURCE="longtooth_shifting"

static func valid_base(scores:Array)->bool:
    if scores.size()!=6:return false
    for ability in scores:
        if not ability is int or int(ability)<3 or int(ability)>18:return false
    return true

static func profile(base:Array=BASE,class_id:String="Monk")->Dictionary:
    if not valid_base(base):return {}
    var racial:=RACE.profile("Shifter","Longtooth")
    var values:Dictionary={}
    for i in 6:values[ABILITIES[i]]=base[i]
    # Explicit character sheet overrides the universal 2019 Longtooth bonuses:
    # this origin is +1 STR / +2 DEX to match the approved 13/17 starting totals.
    # Other Shifter characters continue using the catalog 2019 +2 STR/+1 DEX.
    var modified:=values.duplicate(true)
    modified["STR"]=int(modified["STR"])+1
    modified["DEX"]=int(modified["DEX"])+2
    var fighter:=class_id=="Fighter"
    var ac:int=10+CORE.modifier(int(modified["DEX"]))
    return {"origin_id":ID,"name":NAME,"race":"Shifter","subrace":"Longtooth","class":class_id,
        "background":BACKGROUND,"level":1,"base":base.duplicate(),"scores":modified,
        "skills":["Insight","Religion","Intimidation","Medicine","Survival"],
        "class_skills":CLASS_SKILLS.duplicate(),"background_skill_replacements":BACKGROUND_REPLACEMENTS.duplicate(),
        "racial_skills":[RACIAL_SKILL],"saving_throws":["STR","CON"] if fighter else ["STR","DEX"],
        "tools":["Woodcarver's Tools","Herbalism Kit"],"languages":["Common","Sylvan"],
        "speed_ft":30,"darkvision_ft":60,"starting_gold":5,
        "starting_equipment":{},"armor":["light","medium","heavy","shield"] if fighter else [],"weapons":["simple","martial"] if fighter else ["simple","shortsword"],
        "features":(["Fighting Style","Second Wind"] if fighter else ["Martial Arts","Unarmored Defense"])+["Shifting",FEATURE,"Discovery"],
        "passive_description":DESCRIPTION,"complete":true,"mana":0,
        "hp":(10 if fighter else 8)+CORE.modifier(int(modified["CON"])),"ac":ac if fighter else ac+CORE.modifier(int(modified["WIS"])),
        "proficiency_bonus":2,"initiative":CORE.modifier(int(modified["DEX"])),
        "unarmed_attack_bonus":CORE.proficiency_bonus(1)+(CORE.modifier(int(modified["STR"])) if fighter else maxi(CORE.modifier(int(modified["STR"])),CORE.modifier(int(modified["DEX"]))))}

static func write(cfg:ConfigFile,base:Array=BASE,class_id:String="Monk",fighting_style:String="Unarmed Fighting")->bool:
    var data=profile(base,class_id)
    if data.is_empty() or not preload("res://origin_weapons.gd").class_open(ID,class_id):return false
    cfg.set_value("hero","origin_id",ID)
    cfg.set_value("hero","name",NAME)
    cfg.set_value("hero","race","Shifter")
    cfg.set_value("hero","subrace","Longtooth")
    cfg.set_value("hero","class",class_id)
    if class_id=="Fighter":cfg.set_value("hero","fighting_style",fighting_style)
    cfg.set_value("hero","background",BACKGROUND)
    cfg.set_value("hero","level",1)
    cfg.set_value("hero","class_skills",CLASS_SKILLS.duplicate())
    cfg.set_value("hero","racial_skills",[RACIAL_SKILL])
    cfg.set_value("hero","background_skill_replacements",BACKGROUND_REPLACEMENTS.duplicate())
    cfg.set_value("hero","background_languages",["Sylvan"])
    cfg.set_value("hero","background_tools",["Woodcarver's Tools","Herbalism Kit"])
    cfg.set_value("hero","starting_equipment",{})
    cfg.set_value("hero","equipment_choices",[])
    cfg.set_value("hero","rolled_scores",base.duplicate())
    cfg.set_value("hero","assigned_scores",base.duplicate())
    cfg.set_value("hero","racial_choices",{"skills":[],"tools":[],"weapons":[],"abilities":[],"languages":[]})
    cfg.set_value("hero","ability_generation_method","origin_adjustable_default")
    cfg.set_value("hero","gold_only",true)
    cfg.set_value("hero","cantrips",[])
    cfg.set_value("hero","spellbook",[])
    cfg.set_value("hero","prepared_spells",[])
    cfg.set_value("hero","origin_features",[FEATURE])
    cfg.set_value("hero","starting_gold",5)
    return true

static func qualify_martial_arts(main_hand:String,off_hand:String,body_armor:String,weapon_properties:Array=[],weapon_category:String="")->bool:
    if body_armor!="" or off_hand=="shield":return false
    if main_hand=="":return true
    return not "two-handed" in weapon_properties and not "heavy" in weapon_properties and not "ammunition" in weapon_properties and main_hand not in ["dart","sling","shortbow","light_crossbow","blowgun"] and (main_hand=="shortsword" or weapon_category=="simple")

static func martial_die(level:int)->int:
    if level>=17:return 10
    if level>=11:return 8
    if level>=5:return 6
    return 4

static func ability_modifier(scores:Dictionary)->int:
    return maxi(CORE.modifier(int(scores.get("STR",10))),CORE.modifier(int(scores.get("DEX",10))))

static func attack(scores:Dictionary,level:int=1,bite:bool=false)->Dictionary:
    var die:=martial_die(level)
    return {"attack_bonus":CORE.proficiency_bonus(level)+ability_modifier(scores),
        "damage_dice":1,"damage_sides":maxi(6,die) if bite else die,
        "damage_bonus":ability_modifier(scores),
        "attack_type":"piercing" if bite else "bludgeoning",
        "melee":true,"reach_ft":5}

static func roll_attack(rng:RandomNumberGenerator,scores:Dictionary,enemy_ac:int,level:int=1,bite:bool=false)->Dictionary:
    var row:=attack(scores,level,bite)
    var roll:=CORE.roll_d20(rng,int(row.attack_bonus))
    var hit:=int(roll.natural)==20 or (int(roll.natural)!=1 and int(roll.total)>=enemy_ac)
    var damage:=maxi(0,rng.randi_range(1,int(row.damage_sides))+int(row.damage_bonus)) if hit else 0
    return {"roll":int(roll.natural),"total":int(roll.total),"hit":hit,"damage":damage,"type":str(row.attack_type),"bonus":int(row.attack_bonus)}

static func unarmored_ac(scores:Dictionary,armor:String="",shield:bool=false)->int:
    if armor!="" or shield:return -1
    return 10+CORE.modifier(int(scores.get("DEX",10)))+CORE.modifier(int(scores.get("WIS",10)))

static func temporary_hp(scores:Dictionary,level:int=1)->int:
    return maxi(1,level+CORE.modifier(int(scores.get("CON",10))))

static func new_shift_state()->Dictionary:
    return {"active":false,"seconds":0.0,"temp_hp":0,"uses":1}

static func begin_shifting(state:Dictionary,actions:Dictionary,scores:Dictionary,level:int=1)->bool:
    if bool(state.get("active",false)) or int(state.get("uses",0))<=0 or not ACTIONS.available(actions,[],"bonus"):return false
    state["active"]=true
    state["seconds"]=SHIFT_SECONDS
    state["temp_hp"]=temporary_hp(scores,level)
    state["uses"]=int(state["uses"])-1
    actions["bonus"]=ACTIONS.ROUND_SECONDS
    return true

static func stop_shifting(state:Dictionary)->void:
    state["active"]=false
    state["seconds"]=0.0
    state["temp_hp"]=0

static func tick_shifting(state:Dictionary,seconds:float)->void:
    if not bool(state.get("active",false)):return
    state["seconds"]=maxf(0.0,float(state.get("seconds",0))-maxf(0.0,seconds))
    if float(state["seconds"])<=0.0:stop_shifting(state)

static func absorb(state:Dictionary,damage:int)->int:
    var amount:=maxi(0,damage)
    var take:=mini(int(state.get("temp_hp",0)),amount)
    state["temp_hp"]=int(state.get("temp_hp",0))-take
    return amount-take
