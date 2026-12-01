extends SceneTree
const CORE=preload("res://character_rules.gd")
const RACE=preload("res://racial_rules.gd")
const PROFILE=preload("res://character_profile.gd")
const ARMOR=preload("res://armor_rules.gd")
const CREATOR=preload("res://creator_workshop.gd")

func _initialize()->void:call_deferred("_run")

func _run()->void:
    var creator:Control=(load("res://creator_workshop.tscn") as PackedScene).instantiate()
    root.add_child(creator)
    await process_frame
    creator._select_page("Race")
    creator._choose_race("Half-Elf")
    creator._select_page("Abilities")
    creator._reroll_scores()
    assert(CORE.valid_assignment(creator._rolled_scores,creator._assigned_scores))
    var first:Array=creator._rolled_scores.duplicate()
    creator._swap_score(0,5)
    assert(CORE.valid_assignment(first,creator._assigned_scores))
    creator._add_choice("abilities","STR")
    creator._add_choice("abilities","WIS")
    assert((creator._racial_choices.abilities as Array).size()==2)
    creator._select_page("Proficiencies")
    creator._add_choice("skills","Arcana")
    creator._add_choice("skills","Stealth")
    creator._add_choice("languages","Sylvan")
    assert(PROFILE.choices_valid(RACE.profile("Half-Elf"),creator._racial_choices))
    creator._select_page("Review")
    assert(creator.active_page=="Review")
    creator.queue_free()
    await process_frame
    root.size=Vector2i(1600,900)
    var inventory:Control=(load("res://inventory_screen.tscn") as PackedScene).instantiate()
    root.add_child(inventory)
    for _frame in 4:await process_frame
    assert(inventory.desktop_layout)
    var scores:Dictionary={"STR":17,"DEX":14,"CON":13,"INT":12,"WIS":10,"CHA":16}
    var skill_mods:Dictionary={"Athletics":5,"Stealth":4,"Arcana":3}
    inventory.set_character_summary({"Race":"Half-Elf","Subrace":"","Class":"Fighter","Level":1,
        "HP":12,"MaxHP":12,"AC":18,"Speed":30,"Proficiency":2,"Abilities":scores,
        "Skills":skill_mods,"Saving Throws":{"STR":5,"CON":3},"Proficiencies":["Athletics","Stealth","Arcana"],
        "Features":["fey_ancestry"],"Resistances":[],"Attack":{"attack_bonus":5,"damage_dice":1,"damage_sides":8,"damage_bonus":3,"attack_type":"slashing","attack_label":"Longsword"}})
    inventory._open_character_sheet()
    assert(is_instance_valid(inventory._sheet_overlay) and inventory._sheet_overlay.visible)
    assert(inventory._sheet_text.text.contains("Half-Elf"))
    assert(inventory._sheet_text.text.contains("Athletics"))
    inventory.queue_free()
    await process_frame
    print("CHARACTER_RUNTIME_V256_OK: creator roll+assignment+choices and live inventory character sheet")
    quit(0)
