extends SceneTree
const SCREEN=preload("res://origin_character_select.tscn")
const PROFILE=preload("res://character_profile.gd")
func _initialize()->void:call_deferred("_run")
func _fail(why:String)->void:
    printerr("GNOME_WIZARD_CLASS_FAIL ",why)
    quit(1)
func _run()->void:
    root.size=Vector2i(1600,900)
    var screen:=SCREEN.instantiate()
    root.add_child(screen)
    current_scene=screen
    await process_frame
    screen._select(3)
    var original_model:Node3D=screen.model
    var original_rig:Skeleton3D=original_model.find_child("Skeleton3D",true,false) as Skeleton3D
    for step in ["Race","Subrace","Class"]:
        screen._proceed()
        if screen.current_step!=step:
            _fail("navigation failed at "+step)
            return
    if not screen.wizard_class_view.visible or not screen.race_view.visible:
        _fail("class panel not visible")
        return
    if not screen.wizard_class_features.text.contains("Arcane Recovery"):
        _fail("class features missing")
        return
    if screen.wizard_skill_summary.text!="Arcana  •  Investigation":
        _fail("wrong skills")
        return
    if not ("Arcana" in PROFILE.CLASS_SKILLS["Wizard"] and "Investigation" in PROFILE.CLASS_SKILLS["Wizard"]):
        _fail("skill source catalog mismatch")
        return
    var skills:String=(screen.race_field_values["proficiencies"] as RichTextLabel).text
    if not skills.contains("Skills - Arcana, Investigation"):
        _fail("summary not populated")
        return
    if screen.model!=original_model or original_rig.get_bone_count()!=28 or screen.preview_platform==null:
        _fail("original character changed")
        return
    if (screen.race_field_values["cantrips"] as Label).text!="Minor Illusion + 0 / 3 chosen":
        _fail("incorrect cantrip summary")
        return
    screen._proceed()
    if screen.current_step!="Cantrips" or not screen.action_button.disabled:
        _fail("cantrip selection gate is not held")
        return
    var expected:Dictionary={"STR":8,"DEX":16,"CON":14,"INT":17,"WIS":10,"CHA":8}
    for ability in expected:
        if (screen.race_field_values["ability_"+ability] as Label).text!=str(expected[ability]):
            _fail("approved point-buy score missing "+ability)
            return
    print("GNOME_WIZARD_CLASS_LOCAL_SMOKE_OK")
    quit(0)
