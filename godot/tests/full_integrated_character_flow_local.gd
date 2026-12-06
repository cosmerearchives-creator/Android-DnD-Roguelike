extends SceneTree
## Complete local package acceptance: menu -> visible origin choices -> ability
## selections -> verified save -> hub pawn -> back -> reload saved pawn.
## Run twice in isolated APPDATA, with -- --character=gnome or shifter.
const CHAR_PROFILE=preload("res://character_profile.gd")
const MODELS={
    "gnome":{"id":"unknown_gnome","index":3,"expected_class":"Wizard"},
    "shifter":{"id":"unknown_shifter","index":4,"expected_class":"Monk"}
}
var chosen:String="shifter"
func _initialize()->void:
    for arg in OS.get_cmdline_user_args():
        if arg=="--character=gnome":chosen="gnome"
        if arg=="--character=shifter":chosen="shifter"
    call_deferred("_run")
func _fail(message:String)->void:
    printerr("FULL_INTEGRATED_FAIL ",chosen,": ",message)
    quit(1)
func _frame_count(n:int=3)->void:
    for i in n:await process_frame
func _button(screen:Node,caption:String)->Button:
    for item in screen.find_children("*","Button",true,false):
        if (item as Button).text==caption:return item as Button
    return null
func _run()->void:
    if not MODELS.has(chosen):_fail("unknown test origin");return
    var info:Dictionary=MODELS[chosen]
    var result:=change_scene_to_file("res://front_menu.tscn")
    if result!=OK:_fail("front menu load failed "+str(result));return
    await _frame_count()
    var menu:=current_scene
    var new_button:=_button(menu,"New Character")
    var enter_button:=_button(menu,"Enter Hub")
    if new_button==null or enter_button==null:_fail("Main menu actions absent");return
    print("FULL_INTEGRATED_MENU_OK ",chosen)
    new_button.pressed.emit()
    await _frame_count(5)
    var selector:=current_scene
    if selector==null or selector.name!="OriginCharacterSelect":
        # The actual node name is not constrained, just must have the ROSTER.
        if selector==null or not selector.get("ROSTER") is Array:
            _fail("New Character did not reach creator: "+str(selector));return
    selector._select(int(info["index"]))
    if str(selector.ROSTER[selector.selection]["id"])!=str(info["id"]):
        _fail("Chosen origin missing from roster");return
    if selector.current_step!="Origin":_fail("selection did not open Origin");return
    for expected in ["Race","Subrace","Class"]:
        selector._proceed()
        if selector.current_step!=expected:_fail("creator did not reach "+expected+": "+selector.current_step);return
    if chosen=="gnome":
        selector._proceed()
        if selector.current_step!="Cantrips":_fail("Gnome Wizard cantrip step absent");return
        var cantrips:Array=selector.LEVEL_ONE_SPELLS.cantrips("Wizard")
        for i in 3:selector._toggle_wizard_cantrip(str(cantrips[i]))
        selector._proceed()
        if selector.current_step!="Spells":_fail("Wizard spellbook step absent");return
        var spells:Array=selector.LEVEL_ONE_SPELLS.first_level("Wizard")
        for i in 6:selector._toggle_wizard_spell(str(spells[i]))
        selector._proceed()
    else:
        selector._proceed()
    if selector.current_step!="Background":_fail("Hermit step absent: "+str(selector.current_step));return
    selector._proceed()
    if selector.current_step!="Abilities":_fail("Ability step absent");return
    if chosen=="gnome" and selector._points_remaining()!=0:_fail("Gnome default point buy incomplete");return
    selector._proceed()
    await _frame_count(7)
    var saved:=ConfigFile.new()
    if saved.load("user://hero.cfg")!=OK:_fail("hero.cfg not written");return
    if str(saved.get_value("hero","origin_id",""))!=str(info["id"]):
        _fail("wrong stored origin "+str(saved.get_value("hero","origin_id","")));return
    var sheet:Dictionary=CHAR_PROFILE.read(saved)
    if not bool(sheet.get("complete",false)) or str(sheet.get("class",""))!=str(info["expected_class"]):
        _fail("saved profile invalid or wrong class "+str(sheet));return
    if chosen=="gnome":
        if (sheet.get("cantrips",[]) as Array).size()!=3 or (sheet.get("spellbook",[]) as Array).size()!=6:
            _fail("Gnome Wizard choices not saved");return
    else:
        if (sheet.get("scores",{}) as Dictionary).get("DEX",0)!=17:_fail("Shifter scores not saved");return
    var hub:=current_scene
    if hub==null or not hub.has_method("_gnome_step"):
        _fail("Creator did not enter playable hub");return
    if str(hub.active_origin_id)!=str(info["id"]):
        _fail("Wrong playable pawn: "+str(hub.active_origin_id));return
    var rig:Skeleton3D=hub.gnome_rig
    if rig==null or rig.get_bone_count()!=28:
        _fail("Original 28-bone playable rig missing");return
    var start:Vector3=hub.gnome_actor.global_position
    hub._gnome_step(1.0/30.0,Vector2(0.0,1.0),false)
    if hub.gnome_actor.global_position.distance_to(start)<=0.01:
        _fail("Player did not walk");return
    print("FULL_INTEGRATED_CREATED_HUB_OK origin=",info["id"]," class=",sheet.get("class")," bones=",rig.get_bone_count()," saved=",saved.get_value("hero","generation"))
    hub._exit_hub()
    await _frame_count(5)
    menu=current_scene
    var enter_again:=_button(menu,"Enter Hub")
    if enter_again==null:_fail("Back to main menu missing");return
    enter_again.pressed.emit()
    await _frame_count(6)
    hub=current_scene
    if hub==null or not hub.has_method("_gnome_step") or str(hub.active_origin_id)!=str(info["id"]):
        _fail("Saved character not restored via Enter Hub");return
    print("FULL_INTEGRATED_PASS ",chosen," menu>creator>hub>menu>saved_hub with original rig and persistent class")
    # Test the normal in-game route out of the loaded hub, and only then
    # terminate the test SceneTree. Packed immediate scene quitting can race
    # rendering-resource destruction even though regular hub exit is clean.
    hub._exit_hub()
    await _frame_count(12)
    if current_scene==null or not is_instance_valid(_button(current_scene,"New Character")):
        _fail("Final return to main menu failed")
        return
    print("FULL_INTEGRATED_READY_FOR_ENGINE_SHUTDOWN ",chosen)
    # The acceptance command includes --quit-after 300. Godot owns shutdown,
    # avoiding an engine cleanup race from immediate SceneTree.quit().
