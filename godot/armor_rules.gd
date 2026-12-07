extends RefCounted
## 2014 PHB armor scores, Dexterity caps, strength and stealth requirements.
const ARMOR = {
    "padded":{"ac":11,"dex_cap":99,"stealth_disadvantage":true,"class":"light"},
    "leather_armor":{"ac":11,"dex_cap":99,"class":"light"},
    "studded_leather":{"ac":12,"dex_cap":99,"class":"light"},
    "hide_armor":{"ac":12,"dex_cap":2,"class":"medium"},
    "chain_shirt":{"ac":13,"dex_cap":2,"class":"medium"},
    "scale_mail":{"ac":14,"dex_cap":2,"stealth_disadvantage":true,"class":"medium"},
    "breastplate":{"ac":14,"dex_cap":2,"class":"medium"},
    "half_plate":{"ac":15,"dex_cap":2,"stealth_disadvantage":true,"class":"medium"},
    "ring_mail":{"ac":14,"dex_cap":0,"stealth_disadvantage":true,"class":"heavy"},
    "chain_mail":{"ac":16,"dex_cap":0,"strength_min":13,"stealth_disadvantage":true,"class":"heavy"},
    "splint":{"ac":17,"dex_cap":0,"strength_min":15,"stealth_disadvantage":true,"class":"heavy"},
    "plate":{"ac":18,"dex_cap":0,"strength_min":15,"stealth_disadvantage":true,"class":"heavy"}
}
const CORE=preload("res://character_rules.gd")
static func data(id:String)->Dictionary:
    return ARMOR.get(id,{}).duplicate()
static func ac(body_id:String,shield:bool,dexterity:int,armor_enhancement:int=0,shield_enhancement:int=0,extra_bonus:int=0)->int:
    var armor:Dictionary=data(body_id)
    var dex_mod:int=CORE.modifier(dexterity)
    var base:int=10+dex_mod
    if not armor.is_empty():
        base=int(armor.ac)+(0 if str(armor.get("class",""))=="heavy" else mini(dex_mod,int(armor.dex_cap)))+clampi(armor_enhancement,0,3)
    return base+(2+clampi(shield_enhancement,0,3) if shield else 0)+extra_bonus
static func heavy_speed_penalty(body_id:String,strength:int,race:String)->int:
    var armor:Dictionary=data(body_id)
    if str(armor.get("class",""))!="heavy" or race=="Dwarf":return 0
    return 10 if strength<int(armor.get("strength_min",0)) else 0
static func stealth_disadvantage(body_id:String)->bool:
    return bool(data(body_id).get("stealth_disadvantage",false))
const CLASS_PROFICIENCIES={
    "Barbarian":["light","medium","shield"],"Bard":["light"],
    "Cleric":["light","medium","heavy","shield"],"Druid":["light","medium","shield"],
    "Fighter":["light","medium","heavy","shield"],"Monk":[],
    "Paladin":["light","medium","heavy","shield"],"Ranger":["light","medium","shield"],
    "Rogue":["light"],"Artificer":["light","medium","shield"],"Sorcerer":[],"Warlock":["light"],"Wizard":[]
}
static func proficient(body_id:String,shield:bool,character_class:String,racial:Array=[],subclass:String="")->bool:
    var granted:Array=["light","medium","shield"] if character_class=="Cleric" and subclass=="Light Domain" else CLASS_PROFICIENCIES.get(character_class,[])
    var body:Dictionary=data(body_id)
    var body_category:String=str(body.get("class",""))
    if body_category!="" and body_category not in granted and body_category not in racial:return false
    if shield and "shield" not in granted and "shield" not in racial:return false
    return true
