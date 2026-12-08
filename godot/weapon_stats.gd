extends RefCounted
const RACIAL_RULES=preload("res://racial_rules.gd")
## 2014 D&D 5e (PHB) ordinary weapon statistics. IDs mirror item_catalog.gd.
## Rules data and enhancements live in the small application, never downloaded GLBs.
## Fields: dice count/sides (0/0 for net; 1/1 for blowgun), damage type,
## category, gold-piece cost, properties, optional range and versatile die.
const RAW := {
    "club": [1,4,"bludgeoning","simple",0.1,["light"]],
    "dagger": [1,4,"piercing","simple",2.0,["finesse","light","thrown"],20,60],
    "greatclub": [1,8,"bludgeoning","simple",0.2,["two-handed"]],
    "handaxe": [1,6,"slashing","simple",5.0,["light","thrown"],20,60],
    "javelin": [1,6,"piercing","simple",0.5,["thrown"],30,120],
    "light_hammer": [1,4,"bludgeoning","simple",2.0,["light","thrown"],20,60],
    "mace": [1,6,"bludgeoning","simple",5.0,[]],
    "quarterstaff": [1,6,"bludgeoning","simple",0.2,["versatile"],0,0,8],
    # User-provided visual staff, no unapproved magical properties or bonuses.
    "sickle": [1,4,"slashing","simple",1.0,["light"]],
    "spear": [1,6,"piercing","simple",1.0,["thrown","versatile"],20,60,8],
    "light_crossbow": [1,8,"piercing","simple",25.0,["ammunition","loading","two-handed"],80,320],
    "dart": [1,4,"piercing","simple",0.05,["finesse","thrown"],20,60],
    "shortbow": [1,6,"piercing","simple",25.0,["ammunition","two-handed"],80,320],
    "sling": [1,4,"bludgeoning","simple",0.1,["ammunition"],30,120],
    "battleaxe": [1,8,"slashing","martial",10.0,["versatile"],0,0,10],
    "flail": [1,8,"bludgeoning","martial",10.0,[]],
    "glaive": [1,10,"slashing","martial",20.0,["heavy","reach","two-handed"]],
    "greataxe": [1,12,"slashing","martial",30.0,["heavy","two-handed"]],
    "greatsword": [2,6,"slashing","martial",50.0,["heavy","two-handed"]],
    "voidreaver_greatsword": [2,6,"slashing","martial",50.0,["heavy","two-handed"]],
    "azuremoon_bow": [1,6,"piercing","simple",25.0,["ammunition","two-handed"],80,320],
    "sunforged_scepter": [1,6,"bludgeoning","simple",5.0,[]],
    # Temporarily use light-crossbow mechanics; no invented firearm abilities.
    "azure_starforged_cannon": [1,8,"piercing","simple",25.0,["ammunition","loading","two-handed"],80,320],
    "halberd": [1,10,"slashing","martial",20.0,["heavy","reach","two-handed"]],
    "lance": [1,12,"piercing","martial",10.0,["reach","special"]],
    "longsword": [1,8,"slashing","martial",15.0,["versatile"],0,0,10],
    "maul": [2,6,"bludgeoning","martial",10.0,["heavy","two-handed"]],
    "morningstar": [1,8,"piercing","martial",15.0,[]],
    "pike": [1,10,"piercing","martial",5.0,["heavy","reach","two-handed"]],
    "rapier": [1,8,"piercing","martial",25.0,["finesse"]],
    "scimitar": [1,6,"slashing","martial",25.0,["finesse","light"]],
    "shortsword": [1,6,"piercing","martial",10.0,["finesse","light"]],
    "trident": [1,6,"piercing","martial",5.0,["thrown","versatile"],20,60,8],
    "war_pick": [1,8,"piercing","martial",5.0,[]],
    "warhammer": [1,8,"bludgeoning","martial",15.0,["versatile"],0,0,10],
    "whip": [1,4,"slashing","martial",2.0,["finesse","reach"]],
    "blowgun": [0,0,"piercing","martial",10.0,["ammunition","loading"],25,100],
    "hand_crossbow": [1,6,"piercing","martial",75.0,["ammunition","light","loading"],30,120],
    "heavy_crossbow": [1,10,"piercing","martial",50.0,["ammunition","heavy","loading","two-handed"],100,400],
    "longbow": [1,8,"piercing","martial",50.0,["ammunition","heavy","two-handed"],150,600],
    "net": [0,0,"none","martial",1.0,["special","thrown"],5,15],
}
## These are 2014 PHB starting proficiencies, not a new class-creation UI.
const CLASSES := {
    "Artificer":["simple"],
    "Barbarian":["simple","martial"],
    "Bard":["simple","hand_crossbow","longsword","rapier","shortsword"],
    "Cleric":["simple","martial"],
    "Druid":["club","dagger","dart","javelin","mace","quarterstaff","scimitar","sickle","sling","spear"],
    "Fighter":["simple","martial"],
    "Monk":["simple","shortsword"],
    "Paladin":["simple","martial"],
    "Ranger":["simple","martial"],
    "Rogue":["simple","hand_crossbow","longsword","rapier","shortsword"],
    "Sorcerer":["dagger","dart","sling","quarterstaff","light_crossbow"],
    "Warlock":["simple"],
    "Wizard":["dagger","dart","sling","quarterstaff","mindcrystal_staff","light_crossbow"]
}
const RACE_WEAPONS := {
    "High Elf":["longsword","shortsword","shortbow","longbow"],
    "Wood Elf":["longsword","shortsword","shortbow","longbow"],
    "Drow":["rapier","shortsword","hand_crossbow"],
    "Hill Dwarf":["battleaxe","handaxe","light_hammer","warhammer"],
    "Mountain Dwarf":["battleaxe","handaxe","light_hammer","warhammer"],
    "Dwarf":["battleaxe","handaxe","light_hammer","warhammer"],
    "Githyanki":["shortsword","longsword","greatsword"],
    "Sea Elf":["spear","trident","light_crossbow","net"]
}
## Hobgoblin's choice of two martial weapons is NOT auto-assigned.
static func data(id:String)->Dictionary:
    var row:Variant=RAW.get("quarterstaff" if id=="mindcrystal_staff" else id,[])
    if not row is Array or row.is_empty():return {}
    return {
        "damage_dice":int(row[0]),"damage_sides":int(row[1]),
        "damage_type":str(row[2]),"category":str(row[3]),"cost_gp":float(row[4]),
        "properties":(row[5] as Array).duplicate(),
        "range_normal":int(row[6]) if row.size()>6 else 0,
        "range_long":int(row[7]) if row.size()>7 else 0,
        "versatile_sides":int(row[8]) if row.size()>8 else 0,
        "reach_ft":10 if (row[5] as Array).has("reach") else 5
    }

static func ammunition_for(id:String)->String:
    if not (data(id).get("properties",[]) as Array).has("ammunition"):return ""
    if id.ends_with("crossbow") or id=="azure_starforged_cannon":return "crossbow_bolt"
    if id=="sling":return "sling_bullet"
    if id=="blowgun":return "blowgun_needle"
    return "arrow"

static func is_proficient(id:String,character_class:String="Fighter",race:String="",subrace:String="",granted:Array=[])->bool:
    var rule:Dictionary=data(id)
    if rule.is_empty():return false
    var options:Array=CLASSES.get(character_class,[])
    var racial:Dictionary=RACIAL_RULES.profile(race,subrace)
    var inherited:Array=racial.get("weapons",[])
    return options.has(str(rule.category)) or options.has(id) or inherited.has(id) or granted.has(id)

static func attack_profile(id:String,ability_modifier:int,proficiency_bonus:int=2,proficient:bool=true,enhancement:int=0,two_handed:bool=false)->Dictionary:
    var rule:Dictionary=data(id)
    if rule.is_empty():return {}
    var value:int=clampi(enhancement,0,3)
    var sides:int=int(rule.versatile_sides) if two_handed and int(rule.versatile_sides)>0 else int(rule.damage_sides)
    return {
        "attack_bonus":ability_modifier+(proficiency_bonus if proficient else 0)+value,
        "damage_dice":int(rule.damage_dice),
        "damage_sides":sides,
        "damage_bonus":ability_modifier+value+(1 if id=="blowgun" else 0),
        "attack_type":str(rule.damage_type),
        "attack_label":id.replace("_"," ").capitalize(),
        "reach_ft":int(rule.reach_ft),
        "enhancement":value
    }

static func roll_enhancement(rng:RandomNumberGenerator)->int:
    var value:int=rng.randi_range(1,100)
    if value<=75:return 0
    if value<=95:return 1
    if value<=99:return 2
    return 3

static func color_for(enhancement:int)->Color:
    match enhancement:
        1:return Color("#36d360")
        2:return Color("#298aff")
        3:return Color("#f4d52d")
        _:return Color.TRANSPARENT

static func label(id:String,enhancement:int)->String:
    var name:String=id.replace("_"," ").capitalize()
    return name+(" +%d" % enhancement if enhancement>0 else "")

static func damage_text(id:String,enhancement:int=0)->String:
    var rule:Dictionary=data(id)
    if rule.is_empty():return ""
    var dice:String="1" if id=="blowgun" else "Special (no hit point damage)" if int(rule.damage_dice)==0 else "%d-%d" % [int(rule.damage_dice),int(rule.damage_dice)*int(rule.damage_sides)]
    return "%s %s%s" % [dice,str(rule.damage_type).capitalize(),(" +%d" % enhancement if enhancement>0 else "")]

static func details_text(id:String,enhancement:int=0)->String:
    var rule:Dictionary=data(id)
    if rule.is_empty():return ""
    var result:String=damage_text(id,enhancement)
    if int(rule.versatile_sides)>0:result+="; versatile 1-%d" % int(rule.versatile_sides)
    if int(rule.range_normal)>0:result+="; %d/%d ft" % [int(rule.range_normal),int(rule.range_long)]
    if not (rule.properties as Array).is_empty():result+="; "+", ".join(rule.properties)
    result+="; %s; %.2f gp" % [str(rule.category),float(rule.cost_gp)]
    return result
