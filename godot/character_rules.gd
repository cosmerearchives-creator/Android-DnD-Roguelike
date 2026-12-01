extends RefCounted
## 2014 D&D 5e core character checks and rolled-only ability generation.
const ABILITIES = ["STR","DEX","CON","INT","WIS","CHA"]
const SKILLS := {
    "Athletics":"STR","Acrobatics":"DEX","Sleight of Hand":"DEX","Stealth":"DEX",
    "Arcana":"INT","History":"INT","Investigation":"INT","Nature":"INT","Religion":"INT",
    "Animal Handling":"WIS","Insight":"WIS","Medicine":"WIS","Perception":"WIS","Survival":"WIS",
    "Deception":"CHA","Intimidation":"CHA","Performance":"CHA","Persuasion":"CHA"
}
const SAVES = ["STR","DEX","CON","INT","WIS","CHA"]
const DAMAGE_TYPES = ["acid","bludgeoning","cold","fire","force","lightning","necrotic","piercing","poison","psychic","radiant","slashing","thunder"]
const RACIAL_RESISTANCES = {
    "Tiefling":["fire"],"Aasimar":["radiant","necrotic"],
    "Shadar-kai":["necrotic"],"Dwarf":["poison"],"Stout":["poison"],
    "Goliath":["cold"]
}
static func roll_scores(rng:RandomNumberGenerator)->Array[int]:
    var results:Array[int]=[]
    for _index in 6:
        var dice:Array[int]=[]
        for _die in 4:dice.append(rng.randi_range(1,6))
        dice.sort()
        results.append(dice[1]+dice[2]+dice[3])
    return results

static func valid_assignment(rolls:Array,assigned:Array)->bool:
    if rolls.size()!=6 or assigned.size()!=6:return false
    var available:Array=rolls.duplicate()
    for value in assigned:
        if not value is int or int(value)<3 or int(value)>18 or not available.has(value):return false
        available.erase(value)
    return available.is_empty()

static func modifier(score:int)->int:
    return floori((score-10)/2.0)

static func proficiency_bonus(level:int)->int:
    return 2+int((clampi(level,1,20)-1)/4)

static func roll_d20(rng:RandomNumberGenerator,bonus:int=0,advantage:bool=false,disadvantage:bool=false,halfling_lucky:bool=false)->Dictionary:
    var first:int=rng.randi_range(1,20)
    var second:int=0
    if advantage!=disadvantage:second=rng.randi_range(1,20)
    # Halfling Lucky rerolls only ONE natural 1 per attack/check/save.
    if halfling_lucky:
        if first==1:first=rng.randi_range(1,20)
        elif second==1:second=rng.randi_range(1,20)
    var natural:int=first
    if second>0:
        natural=maxi(first,second) if advantage else mini(first,second)
    return {"natural":natural,"total":natural+bonus,"first":first,"second":second}

static func saving_throw(rng:RandomNumberGenerator,score:int,proficient:bool,level:int,dc:int,advantage:bool=false,disadvantage:bool=false)->Dictionary:
    var roll:Dictionary=roll_d20(rng,modifier(score)+(proficiency_bonus(level) if proficient else 0),advantage,disadvantage)
    roll["success"]=int(roll.total)>=dc
    return roll

static func skill_modifier(skill:String,abilities:Dictionary,skills:Array,level:int,expertise:Array=[])->int:
    if not SKILLS.has(skill):return 0
    var score:int=int(abilities.get(SKILLS[skill],10))
    var rank:int=2 if expertise.has(skill) else 1 if skills.has(skill) else 0
    return modifier(score)+rank*proficiency_bonus(level)

static func passive_check(skill:String,abilities:Dictionary,skills:Array,level:int,expertise:Array=[],advantage:bool=false,disadvantage:bool=false)->int:
    return 10+skill_modifier(skill,abilities,skills,level,expertise)+(5 if advantage and not disadvantage else -5 if disadvantage and not advantage else 0)

static func resistances(race:String,subrace:String)->Array:
    var result:Array=RACIAL_RESISTANCES.get(race,[]).duplicate()
    for entry in RACIAL_RESISTANCES.get(subrace,[]):
        if not result.has(entry):result.append(entry)
    return result

static func apply_damage(amount:int,damage_type:String,resistant:Array=[],vulnerable:Array=[],immune:Array=[])->int:
    if damage_type=="none":return 0
    if not DAMAGE_TYPES.has(damage_type):return maxi(0,amount) # legacy untyped attacks only
    if immune.has(damage_type):return 0
    var result:int=maxi(0,amount)
    if resistant.has(damage_type):result=int(result/2)
    if vulnerable.has(damage_type):result*=2
    return result

static func validate_choice(profile:Dictionary,choice:Dictionary)->bool:
    var skills:Array=choice.get("skills",[])
    var tools:Array=choice.get("tools",[])
    var weapons:Array=choice.get("weapons",[])
    var abilities:Array=choice.get("abilities",[])
    var languages:Array=choice.get("languages",[])
    var flexible:int=int(profile.get("skill_or_tool_choice_count",0))
    if skills.size()+tools.size()!=int(profile.get("skill_choice_count",0))+int(profile.get("tool_choice_count",0))+flexible:return false
    if flexible==0 and (skills.size()!=int(profile.get("skill_choice_count",0)) or tools.size()!=int(profile.get("tool_choice_count",0))):return false
    if weapons.size()!=int(profile.get("martial_weapon_choice_count",0)):return false
    if abilities.size()!=int(profile.get("ability_choice_count",0)) or languages.size()!=int(profile.get("language_choice_count",0)):return false
    for field in [skills,tools,weapons,abilities,languages]:
        var used:Array=[]
        for item in field:
            if item in used:return false
            used.append(item)
    for skill in skills:
        if not SKILLS.has(skill) or (profile.get("skills",[]) as Array).has(skill):return false
    for ability in abilities:
        if not ability in ABILITIES or ability in profile.get("excluded_ability_choices",[]):return false
    for lang in languages:
        if lang in profile.get("languages",[]):return false
    for tool in tools:
        if tool in profile.get("tools",[]):return false
        if profile.has("tool_choices") and not (tool in profile.get("tool_choices",[])):return false
    return true
