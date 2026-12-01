extends SceneTree
const RACES=preload("res://race_catalog.gd")
const RULES=preload("res://racial_rules.gd")
const WEAPON=preload("res://weapon_stats.gd")

func _initialize()->void:
    var count:int=0
    for race in RACES.races():
        var subs:Array=RACES.subraces(str(race))
        if subs.is_empty():subs=[""]
        for sub in subs:
            var p:Dictionary=RULES.profile(str(race),str(sub))
            assert(not p.is_empty())
            assert(p.race==race and p.subrace==sub)
            assert(p.size in ["Small","Medium"])
            assert(int(p.speed_ft) in [25,30,35])
            assert(p.bonus is Dictionary and p.skills is Array and p.weapons is Array)
            count+=1
    assert(count==30)
    assert(RULES.profile("Unknown","").is_empty())
    assert(RULES.profile("Elf","Bogus").is_empty())
    assert(RULES.profile("Gnome","").is_empty())
    assert(RULES.profile("Human","Variant Human").is_empty()) # selection not yet in creator
    assert(RULES.profile("Elf","Wood Elf").speed_ft==35)
    assert(RULES.profile("Dwarf","Hill Dwarf").speed_ft==25)
    assert(RULES.profile("Halfling","Stout").size=="Small")
    assert(RULES.profile("Shifter","Swiftstride").speed_ft==35)
    assert(RULES.profile("Dwarf","Mountain Dwarf").bonus.STR==2)
    assert(RULES.profile("Dwarf","Mountain Dwarf").bonus.CON==2)
    assert(RULES.profile("Elf","High Elf").bonus.INT==1)
    assert(RULES.profile("Tiefling").bonus.INT==1)
    assert(RULES.profile("Gith","Githzerai").bonus.WIS==2)
    assert(RULES.profile("Half-Elf").ability_choice_count==2)
    assert(RULES.profile("Hobgoblin").martial_weapon_choice_count==2)
    assert(RULES.profile("Gith","Githyanki").skill_or_tool_choice_count==1)
    assert(RULES.proficiency_bonus(1)==2 and RULES.proficiency_bonus(5)==3)
    assert(RULES.proficiency_bonus(9)==4 and RULES.proficiency_bonus(13)==5 and RULES.proficiency_bonus(17)==6)
    var scores:Dictionary={"STR":10,"DEX":10,"CON":10,"INT":10,"WIS":10,"CHA":10}
    var elf:Dictionary=RULES.adjusted_abilities(scores,"Elf","High Elf")
    assert(elf.DEX==12 and elf.INT==11 and scores.DEX==10)
    var half:Dictionary=RULES.adjusted_abilities(scores,"Half-Elf","",["STR","WIS"])
    assert(half.STR==11 and half.WIS==11 and half.CHA==12)
    assert(RULES.adjusted_abilities(scores,"Half-Elf","",["STR","STR"]).is_empty())
    assert(RULES.adjusted_abilities(scores,"Half-Elf","",["CHA","STR"]).is_empty())
    assert(WEAPON.is_proficient("longsword","Wizard","Elf","High Elf"))
    assert(WEAPON.is_proficient("net","Wizard","Elf","Sea Elf"))
    assert(WEAPON.is_proficient("battleaxe","Wizard","Dwarf","Hill Dwarf"))
    assert(WEAPON.is_proficient("greatsword","Wizard","Gith","Githyanki"))
    assert(not WEAPON.is_proficient("greataxe","Wizard","Elf","High Elf"))
    assert(not WEAPON.is_proficient("battleaxe","Wizard","Hobgoblin",""))
    assert(WEAPON.is_proficient("battleaxe","Wizard","Hobgoblin","",["battleaxe"]))
    print("RACIAL_PHASE1_SMOKE_OK: %d racial profiles, stats/skills/movement, choice safety, weapon proficiency" % count)
    quit(0)
