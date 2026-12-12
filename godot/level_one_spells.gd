extends RefCounted
## Approved 2014 level-one spell catalog. Entries are data, not proof every effect executes.
const WIZARD_CANTRIPS=["Acid Splash","Chill Touch","Fire Bolt","Poison Spray","Ray of Frost","Shocking Grasp","Blade Ward","True Strike","Light"]
const CLERIC_CANTRIPS=["Sacred Flame","Guidance","Resistance","Spare the Dying","Light","Thaumaturgy"]
const ARTIFICER_CANTRIPS=["Acid Splash","Fire Bolt","Guidance","Light","Mage Hand","Mending","Shocking Grasp"]
const WIZARD_FIRST=["Burning Hands","Chromatic Orb","Magic Missile","Ray of Sickness","Thunderwave","Witch Bolt",
    "Mage Armor","Shield","False Life","Protection from Evil and Good","Sleep","Grease","Fog Cloud",
    "Expeditious Retreat","Longstrider","Jump","Detect Magic"]
const CLERIC_FIRST=["Guiding Bolt","Inflict Wounds","Divine Favor","Cure Wounds","Healing Word","Bless",
    "Shield of Faith","Protection from Evil and Good","Sanctuary","Bane","Command","Detect Magic","Create or Destroy Water"]
const ARTIFICER_FIRST=["Cure Wounds","Detect Magic","Expeditious Retreat","False Life","Grease","Jump","Longstrider","Sanctuary","Faerie Fire"]
# Paladin spells (2014 list, only those with a live resolver). Casting starts at level 2.
const PALADIN_FIRST=["Bless","Command","Cure Wounds","Detect Magic","Divine Favor","Protection from Evil and Good","Shield of Faith"]
const DOMAIN=["Divine Favor","Shield of Faith"]
const SPELLS={
    "Acid Splash":{"cantrip":true,"range":60,"save":"DEX","damage":[1,6,"acid"],"target":"enemy"},
    "Chill Touch":{"cantrip":true,"range":120,"attack":true,"damage":[1,8,"necrotic"],"target":"enemy"},
    "Fire Bolt":{"cantrip":true,"range":120,"attack":true,"damage":[1,10,"fire"],"target":"enemy"},
    "Poison Spray":{"cantrip":true,"range":10,"save":"CON","damage":[1,12,"poison"],"target":"enemy"},
    "Ray of Frost":{"cantrip":true,"range":60,"attack":true,"damage":[1,8,"cold"],"target":"enemy"},
    "Shocking Grasp":{"cantrip":true,"range":5,"attack":true,"damage":[1,8,"lightning"],"target":"enemy"},
    "Blade Ward":{"cantrip":true,"range":0,"duration":6.0,"target":"self"},
    "True Strike":{"cantrip":true,"range":30,"duration":6.0,"concentration":true,"target":"enemy"},
    "Light":{"cantrip":true,"range":5,"duration":3600.0,"target":"self"},
    "Sacred Flame":{"cantrip":true,"range":60,"save":"DEX","damage":[1,8,"radiant"],"target":"enemy"},
    "Guidance":{"cantrip":true,"range":5,"duration":60.0,"concentration":true,"target":"self"},
    "Resistance":{"cantrip":true,"range":5,"duration":60.0,"concentration":true,"target":"self"},
    "Spare the Dying":{"cantrip":true,"range":5,"target":"friendly"},
    "Thaumaturgy":{"cantrip":true,"range":30,"target":"self"},
    "Burning Hands":{"range":15,"save":"DEX","damage":[3,6,"fire"],"area":true},
    "Chromatic Orb":{"range":90,"attack":true,"damage":[3,8,"fire"],"target":"enemy","material":"50gp diamond"},
    "Magic Missile":{"range":120,"damage":[3,4,"force"],"target":"enemy","auto_hit":true},
    "Ray of Sickness":{"range":60,"attack":true,"damage":[2,8,"poison"],"target":"enemy"},
    "Thunderwave":{"range":15,"save":"CON","damage":[2,8,"thunder"],"area":true},
    "Witch Bolt":{"range":30,"attack":true,"damage":[1,12,"lightning"],"target":"enemy","concentration":true,"duration":60.0},
    "Mage Armor":{"range":5,"duration":28800.0,"target":"self"},
    "Shield":{"range":0,"duration":6.0,"target":"self","reaction":true},
    "False Life":{"range":0,"duration":3600.0,"target":"self"},
    "Protection from Evil and Good":{"range":5,"duration":600.0,"concentration":true,"target":"self"},
    "Sleep":{"range":90,"area":true},
    "Grease":{"range":60,"area":true,"duration":60.0},
    "Faerie Fire":{"range":60,"area":true,"save":"DEX","concentration":true,"duration":60.0},
    "Fog Cloud":{"range":120,"area":true,"concentration":true,"duration":3600.0},
    "Expeditious Retreat":{"range":0,"target":"self","concentration":true,"duration":600.0,"bonus":true},
    "Longstrider":{"range":5,"target":"self","duration":3600.0},
    "Jump":{"range":5,"target":"self","duration":60.0},
    "Guiding Bolt":{"range":120,"attack":true,"damage":[4,6,"radiant"],"target":"enemy"},
    "Inflict Wounds":{"range":5,"attack":true,"damage":[3,10,"necrotic"],"target":"enemy"},
    "Divine Favor":{"range":0,"target":"self","concentration":true,"duration":60.0,"bonus":true},
    "Cure Wounds":{"range":5,"target":"self","heal":[1,8]},
    "Healing Word":{"range":60,"target":"self","heal":[1,4],"bonus":true},
    "Bless":{"range":30,"target":"self","concentration":true,"duration":60.0},
    "Shield of Faith":{"range":60,"target":"self","concentration":true,"duration":600.0,"bonus":true},
    "Sanctuary":{"range":30,"target":"self","bonus":true,"duration":60.0},
    "Bane":{"range":30,"save":"CHA","area":true,"concentration":true,"duration":60.0},
    "Command":{"range":60,"save":"WIS","target":"enemy"},
    "Detect Magic":{"range":0,"target":"self","concentration":true,"duration":600.0,"ritual":true},
    "Create or Destroy Water":{"range":30,"target":"self"}
}
static func cantrips(character_class:String)->Array:
    return WIZARD_CANTRIPS.duplicate() if character_class=="Wizard" else CLERIC_CANTRIPS.duplicate() if character_class=="Cleric" else ARTIFICER_CANTRIPS.duplicate() if character_class=="Artificer" else []
static func first_level(character_class:String)->Array:
    return WIZARD_FIRST.duplicate() if character_class=="Wizard" else CLERIC_FIRST.duplicate() if character_class=="Cleric" else ARTIFICER_FIRST.duplicate() if character_class=="Artificer" else PALADIN_FIRST.duplicate() if character_class=="Paladin" else []
static func detail(spell:String)->Dictionary:
    return SPELLS.get(spell,{}).duplicate(true)
static func ability(character_class:String)->String:
    return "INT" if character_class in ["Wizard","Artificer","Fighter","Rogue"] else "CHA" if character_class=="Paladin" else "WIS"
static func prepare_limit(character_class:String,ability_score:int)->int:
    return maxi(1,1+int(floor((ability_score-10)/2.0)))
