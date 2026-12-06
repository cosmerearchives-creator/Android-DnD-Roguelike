extends SceneTree
const SCREEN=preload("res://origin_character_select.tscn")
const RACIAL=preload("res://racial_rules.gd")
func _initialize()->void:
    call_deferred("_run")
func _fail(why:String)->void:
    printerr("ORIGIN_RACE_SMOKE_FAIL ",why)
    quit(1)
func _run()->void:
    root.size=Vector2i(1600,900)
    var scene:=SCREEN.instantiate()
    root.add_child(scene)
    current_scene=scene
    await process_frame
    scene._select(3)
    var original_rig:=scene.model.find_child("Skeleton3D",true,false) as Skeleton3D
    if original_rig==null or original_rig.get_bone_count()!=28:
        _fail("Unknown Gnome original skeleton missing")
        return
    var before_model:Node3D=scene.model
    scene._proceed()
    if scene.current_step!="Race" or scene.race_view==null or not scene.race_view.visible or scene.origin_panel.visible:
        _fail("Proceed did not show Race")
        return
    if scene.model!=before_model or scene.camera==null or scene.preview_platform==null:
        _fail("Race changed the model/camera/platform")
        return
    var base:Dictionary=RACIAL.BASE["Gnome"]
    var actual:Dictionary=scene._base_race_profile("Gnome")
    if actual.get("bonus",{}).get("INT")!=2 or actual.get("size")!="Small" or actual.get("speed_ft")!=25:
        _fail("Gnome race stats diverge from catalog")
        return
    if actual.get("traits",[])!=base.get("traits",[]):
        _fail("Race feature list diverged")
        return
    var traits:int=scene.race_feature_list.get_child_count()
    if traits!=3:
        _fail("Race feature icon count mismatch")
        return
    var summary:Dictionary=scene.race_field_values
    var expected_scores:Dictionary={"STR":8,"DEX":16,"CON":14,"INT":17,"WIS":10,"CHA":8}
    for ability in RACIAL.ABILITIES:
        if (summary["ability_"+ability] as Label).text!=str(expected_scores[ability]):
            _fail("Approved initial point-buy ability missing "+ability)
            return
    if (summary["attack"] as Label).text!="+5" or (summary["health"] as Label).text!="8":
        _fail("Derived initial Wizard values incorrect")
        return
    var profs:String=(summary["proficiencies"] as RichTextLabel).text
    if not profs.contains("Arcana") or not profs.contains("Religion") or not profs.contains("Elvish"):
        _fail("Established proficiencies missing")
        return
    if (summary["starting_equipment"] as Label).text!="5 GP":
        _fail("Hermit gold not displayed from Race")
        return
    var expected_icons:=["Icon_movement_speed","Icon_darkvision","Icon_gnome_cunning"]
    for i in expected_icons.size():
        var icon_node:TextureRect=scene.race_feature_list.get_child(i).find_child(expected_icons[i],true,false) as TextureRect
        if icon_node==null or icon_node.texture==null:
            _fail("Icon missing "+expected_icons[i])
            return
    if not scene.action_button.disabled:
        scene._proceed()
    if scene.current_step!="Subrace" or scene.action_button.disabled:
        _fail("Gnome subrace step should permit Wizard Class progression")
        return
    scene._proceed()
    if scene.current_step!="Class" or not scene.wizard_class_view.visible:
        _fail("Gnome class progression failed")
        return
    if original_rig.get_bone_count()!=28:
        _fail("Original skeleton modified")
        return
    print("ORIGIN_RACE_SMOKE_OK base=",actual," feature_count=",traits," subrace=unassigned")
    quit(0)
