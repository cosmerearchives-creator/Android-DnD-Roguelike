extends RefCounted
## Approved 2014-era D&D 5e level-one racial statistics and proficiency foundation.
## This is rules data, separate from the user-authored race APPEARANCE sheet.
## Choice-dependent grants are explicitly pending until character creation supports them.
const CATALOG = preload("res://race_catalog.gd")
const ABILITIES = ["STR", "DEX", "CON", "INT", "WIS", "CHA"]

const BASE := {
    "Aasimar": {"bonus":{"CHA":2}, "traits":["darkvision","celestial_resistance","healing_hands","light_bearer"],"languages":["Common","Celestial"]},
    "Bugbear": {"bonus":{"STR":2,"DEX":1}, "skills":["Stealth"],"traits":["darkvision","powerful_build","long_limbed","surprise_attack"],"languages":["Common","Goblin"]},
    "Dwarf": {"bonus":{"CON":2}, "speed_ft":25,"weapons":["battleaxe","handaxe","light_hammer","warhammer"],"tool_choices":["Smith's Tools","Brewer's Supplies","Mason's Tools"],"tool_choice_count":1,"traits":["darkvision","dwarven_resilience","stonecunning","dwarven_armor_movement"],"languages":["Common","Dwarvish"]},
    "Elf": {"bonus":{"DEX":2}, "skills":["Perception"],"traits":["darkvision","fey_ancestry","trance","keen_senses"],"languages":["Common","Elvish"]},
    "Firbolg": {"bonus":{"WIS":2,"STR":1}, "traits":["powerful_build","hidden_step","firbolg_magic","speech_of_beast_and_leaf"],"languages":["Common","Elvish","Giant"]},
    "Gith": {"languages":["Common","Gith"]},
    "Gnome": {"bonus":{"INT":2}, "size":"Small","speed_ft":25,"traits":["darkvision","gnome_cunning"],"languages":["Common","Gnomish"]},
    "Goblin": {"bonus":{"DEX":2,"CON":1}, "size":"Small","traits":["darkvision","fury_of_the_small","nimble_escape"],"languages":["Common","Goblin"]},
    "Goliath": {"bonus":{"STR":2,"CON":1}, "skills":["Athletics"],"traits":["powerful_build","stone_endurance","mountain_born"],"languages":["Common","Giant"]},
    "Half-Elf": {"bonus":{"CHA":2},"skill_choice_count":2,"ability_choice_count":2,"excluded_ability_choices":["CHA"],"traits":["darkvision","fey_ancestry","skill_versatility"],"languages":["Common","Elvish"],"language_choice_count":1},
    "Half-Orc": {"bonus":{"STR":2,"CON":1},"skills":["Intimidation"],"traits":["darkvision","menacing","relentless_endurance","savage_attacks"],"languages":["Common","Orc"]},
    "Halfling": {"bonus":{"DEX":2},"size":"Small","speed_ft":25,"traits":["lucky","brave","halfling_nimbleness"],"languages":["Common","Halfling"]},
    "Hobgoblin": {"bonus":{"CON":2,"INT":1},"armors":["light"],"martial_weapon_choice_count":2,"traits":["darkvision","saving_face","martial_training"],"languages":["Common","Goblin"]},
    "Human": {"bonus":{"STR":1,"DEX":1,"CON":1,"INT":1,"WIS":1,"CHA":1},"language_choice_count":1,"languages":["Common"]},
    "Orc": {"bonus":{"STR":2,"CON":1},"skills":["Intimidation"],"traits":["darkvision","menacing","powerful_build","aggressive"],"languages":["Common","Orc"]},
    "Shifter": {"bonus":{"DEX":1},"traits":["darkvision","shifting"],"languages":["Common"]},
    "Tiefling": {"bonus":{"CHA":2,"INT":1},"traits":["darkvision","hellish_resistance","infernal_legacy"],"languages":["Common","Infernal"]}
}
const SUB := {
    "Hill Dwarf":{"bonus":{"WIS":1},"traits":["dwarven_toughness"]},
    "Mountain Dwarf":{"bonus":{"STR":2},"armors":["light","medium"],"traits":["dwarven_armor_training"]},
    "High Elf":{"bonus":{"INT":1},"weapons":["longsword","shortsword","shortbow","longbow"],"language_choice_count":1,"traits":["elf_weapon_training","high_elf_cantrip"]},
    "Wood Elf":{"bonus":{"WIS":1},"speed_ft":35,"weapons":["longsword","shortsword","shortbow","longbow"],"traits":["fleet_of_foot","elf_weapon_training","mask_of_the_wild"]},
    "Drow":{"bonus":{"CHA":1},"weapons":["rapier","shortsword","hand_crossbow"],"traits":["superior_darkvision","sunlight_sensitivity","drow_magic","drow_weapon_training"]},
    "Eladrin":{"bonus":{"CHA":1},"traits":["fey_step"]},
    "Shadar-kai":{"bonus":{"CON":1},"traits":["necrotic_resistance","blessing_of_the_raven_queen"]},
    "Sea Elf":{"bonus":{"CON":1},"weapons":["spear","trident","light_crossbow","net"],"traits":["child_of_the_sea","friend_of_the_sea","sea_elf_training"],"languages":["Aquan"]},
    "Fallen Aasimar":{"bonus":{"STR":1},"traits":["necrotic_shroud"],"resistances":["radiant","necrotic"]},
    "Asmodeus Tiefling":{"bonus":{},"traits":[]},
    "Githyanki":{"bonus":{"STR":2,"INT":1},"armors":["light","medium"],"weapons":["shortsword","longsword","greatsword"],"skill_or_tool_choice_count":1,"language_choice_count":1,"traits":["decadent_mastery","martial_prodigy","githyanki_psionics"]},
    "Githzerai":{"bonus":{"WIS":2,"INT":1},"traits":["mental_discipline","githzerai_psionics"]},
    "Forest Gnome":{"bonus":{"DEX":1},"traits":["natural_illusionist","speak_with_small_beasts"]},
    "Rock Gnome":{"bonus":{"CON":1},"tools":["Tinker's Tools"],"traits":["artificers_lore","tinker"]},
    "Deep Gnome":{"bonus":{"DEX":1},"traits":["superior_darkvision","stone_camouflage"]},
    "Lightfoot":{"bonus":{"CHA":1},"traits":["naturally_stealthy"]},
    "Stout":{"bonus":{"CON":1},"traits":["stout_resilience"]},
    "Beasthide":{"bonus":{"CON":2},"skills":["Athletics"],"traits":["beasthide_shifting"]},
    "Longtooth":{"bonus":{"STR":2},"skills":["Intimidation"],"traits":["longtooth_shifting"]},
    "Swiftstride":{"bonus":{"DEX":1,"CHA":1},"speed_ft":35,"skills":["Acrobatics"],"traits":["swiftstride_shifting"]},
    "Wildhunt":{"bonus":{"WIS":2},"skills":["Survival"],"traits":["wildhunt_shifting"]}
}
## These options were accepted in planning, but the current creator does not select them yet.
const VARIANT_HUMAN := {"bonus":{},"ability_choice_count":2,"skill_choice_count":1,"feat_choice_count":1,"language_choice_count":1}

static func profile(race:String,subrace:String="") -> Dictionary:
    if not CATALOG.GROUPS.has(race): return {}
    if CATALOG.has_subraces(race):
        if not (subrace in CATALOG.subraces(race)):return {}
    elif subrace!="":return {}
    var row:Dictionary=(BASE[race] as Dictionary).duplicate(true)
    if subrace!="":
        var addition:Dictionary=SUB.get(subrace,{})
        for key in addition:
            var value:Variant=addition[key]
            if key=="bonus":
                var merged:Dictionary=row.get("bonus",{}).duplicate()
                for ability in value:
                    merged[ability]=int(merged.get(ability,0))+int(value[ability])
                row[key]=merged
            elif key in ["weapons","armors","skills","tools","traits","languages"]:
                var combined:Array=row.get(key,[]).duplicate()
                for entry in value:
                    if not combined.has(entry):combined.append(entry)
                row[key]=combined
            else:row[key]=value
    row["race"]=race
    row["subrace"]=subrace
    if not row.has("speed_ft"):row["speed_ft"]=30
    if not row.has("size"):row["size"]="Medium"
    for key in ["bonus","weapons","armors","skills","tools","traits","languages"]:
        if not row.has(key):row[key]={} if key=="bonus" else []
    return row

static func adjusted_abilities(base:Dictionary,race:String,subrace:String="",chosen:Array=[]) -> Dictionary:
    var p:Dictionary=profile(race,subrace)
    if p.is_empty():return {}
    var results:Dictionary=base.duplicate(true)
    for ability in ABILITIES:
        if not results.has(ability):return {}
    for ability in p.bonus:
        results[ability]=int(results[ability])+int(p.bonus[ability])
    var needed:int=int(p.get("ability_choice_count",0))
    if chosen.size()!=needed:return results if needed==0 else {}
    var seen:Array=[]
    for ability in chosen:
        if not ability in ABILITIES or ability in seen or ability in p.get("excluded_ability_choices",[]):return {}
        seen.append(ability)
        results[ability]=int(results[ability])+1
    return results

static func proficiency_bonus(level:int)->int:
    return 2+int((clampi(level,1,20)-1)/4)

static func summary(race:String,subrace:String="")->String:
    var p:Dictionary=profile(race,subrace)
    if p.is_empty():return "Racial rules pending"
    var bits:Array=[]
    for ability in ABILITIES:
        if p.bonus.has(ability):bits.append("%s +%d" % [ability,int(p.bonus[ability])])
    var result:String=", ".join(bits)
    if int(p.get("ability_choice_count",0))>0:result+="; choose %d ability bonuses" % int(p.ability_choice_count)
    result+=" | %s | %d ft." % [str(p.size),int(p.speed_ft)]
    return result
