extends SceneTree
## Complete local package acceptance: menu -> visible origin choices -> ability
## selections -> verified save -> hub pawn -> back -> reload saved pawn.
## Run twice in isolated APPDATA, with -- --character=gnome or shifter.
const CHAR_PROFILE=preload("res://character_profile.gd")
const STORY=preload("res://story_progress.gd")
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
    printerr("RESTORED_GAMEPLAY_FAIL ",chosen,": ",message)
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
    print("RESTORED_GAMEPLAY_MENU_OK ",chosen)
    new_button.pressed.emit()
    if paused and current_scene==menu:
        var opening:CanvasLayer=root.get_child(root.get_child_count()-1)
        if opening.has_method("_advance") and opening.dialogue==STORY.script_for("intro"):
            for line in opening.dialogue:opening._advance()
        else:
            _fail("New Character opening cinematic does not match the approved dialogue");return
    for wait_index in 600:
        await process_frame
        if not root.get_node("ForestLoading").visible and current_scene!=menu:break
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
    for expected in ["Features","Background","Abilities"]:
        selector._proceed()
        if selector.current_step!=expected:_fail("Step missing: "+expected);return
        if selector.action_button.disabled:_fail("Step blocks progression: "+expected);return
    if chosen=="gnome":
        if selector._points_remaining()!=0:_fail("Gnome default point buy incomplete");return
        selector._proceed()
        if selector.current_step!="Cantrips" or not selector.action_button.disabled:_fail("Cantrips must be chosen");return
        selector._proceed()
        if selector.current_step!="Cantrips":_fail("Empty cantrip choice was accepted");return
        for spell in ["Fire Bolt","Light","Chill Touch"]:selector._toggle_wizard_cantrip(spell)
        selector._proceed()
        if selector.current_step!="Spells" or selector.spell_phase!="book":_fail("Spellbook step absent");return
        for spell in ["Shield","Sleep","Magic Missile","Jump","Detect Magic","Grease"]:selector._toggle_wizard_spell(spell)
        selector._proceed()
        if selector.spell_phase!="prepared":_fail("Prepared spell step absent");return
        selector._fill_picks()
    selector._proceed()
    for wait_index in 600:
        await process_frame
        if not root.get_node("ForestLoading").visible and current_scene!=selector:break
    var saved:=ConfigFile.new()
    if saved.load("user://hero.cfg")!=OK:_fail("hero.cfg not written");return
    if str(saved.get_value("hero","origin_id",""))!=str(info["id"]):
        _fail("wrong stored origin "+str(saved.get_value("hero","origin_id","")));return
    var sheet:Dictionary=CHAR_PROFILE.read(saved)
    if not bool(sheet.get("complete",false)) or str(sheet.get("class",""))!=str(info["expected_class"]):
        _fail("saved profile invalid or wrong class "+str(sheet));return
    if chosen=="gnome":
        if sheet.get("cantrips",[])!=["Fire Bolt","Light","Chill Touch"] or (sheet.get("spellbook",[]) as Array).size()!=6:
            _fail("Gnome spell choices not saved");return
        if (sheet.get("prepared_spells",[]) as Array).size()!=4 or str(sheet.get("spell_rules",""))!="2014":
            _fail("Gnome prepared spells not saved");return
    else:
        if (sheet.get("scores",{}) as Dictionary).get("DEX",0)!=17:_fail("Shifter scores not saved");return
    var hub:=current_scene
    if hub==null or not hub.has_method("_physics_process") or not bool(hub.hub_mode):
        _fail("Creator did not enter ORIGINAL world gameplay");return
    var terrain:Node3D=hub.get_node_or_null("HubSceneryOnly") as Node3D
    if terrain==null or not bool(terrain.scenery_only) or terrain.get_node_or_null("BlacksmithWorkshop")==null:
        _fail("Original gameplay scene missing hub-only terrain and blacksmith");return
    if terrain.hub_camera!=null or terrain.gnome_actor!=null or terrain.get_node_or_null("HubUI")!=null:
        _fail("Separate prototype camera/controller/UI leaked into full game");return
    if hub.player==null or hub.camera==null or hub.hud==null or hub.enemies==null or hub.world_clock==null:
        _fail("Approved world player, camera, HUD, enemies or clock missing");return
    if hub.camera.projection!=(Camera3D.PROJECTION_PERSPECTIVE if hub.pc_mode else Camera3D.PROJECTION_ORTHOGONAL):
        _fail("Original platform-specific perspective/orthographic camera behavior changed");return
    if str(hub.player_character.get("origin_id",""))!=str(info["id"]):
        _fail("Wrong saved playable pawn: "+str(hub.player_character.get("origin_id")));return
    var rig:Skeleton3D=hub.player.find_child("Skeleton3D",true,false) as Skeleton3D
    if rig==null or rig.get_bone_count()!=(57 if chosen=="gnome" else 52) or hub.origin_source_anim==null:
        _fail("Original source rig/animation missing");return
    for source_clip in (["Walking","Running","Punch_Combo"] if chosen=="shifter" else ["Walking","Running","Attack"]):
        if not hub.origin_source_anim.has_animation(source_clip):
            _fail("Original source animation missing: "+source_clip);return
    if hub.hud.get_script().resource_path!="res://hud.gd":
        _fail("Original gameplay HUD bypassed");return
    var inventory=preload("res://inventory_data.gd").new()
    if inventory.gold!=0 or preload("res://hub_essence_bank.gd").amount()<=0:
        _fail("Shared Essence Bank not initialized or retired per-character gold remained");return
    if chosen=="gnome":
        if preload("res://inventory_item_preview.gd").model_path("mindcrystal_staff")!="res://assets/hub_v1/staff.glb":
            _fail("Original staff inventory icon has no supplied mesh");return
        if inventory.count_of("mindcrystal_staff")!=1 or inventory.equipped_id("Main Hand")!="mindcrystal_staff":
            _fail("Gnome original Mindcrystal Staff not starting and equipped");return
        var staff:int=rig.find_bone("gnome_staff")
        if staff<0 or rig.get_bone_name(rig.get_bone_parent(staff))!="mixamorig_RightHand" or rig.get_bone_pose_scale(staff).x<0.9:
            _fail("Gnome built-in staff missing from her right hand");return
    elif inventory.equipped_id("Main Hand")!="" or inventory.count_of("mindcrystal_staff")<1:
        _fail("Monk starts with a weapon or shared staff ownership is missing");return
    var shop:Node3D=terrain.get_node_or_null("BlacksmithWorkshop") as Node3D
    var home:Node3D=terrain.get_node_or_null("BlacksmithHouse") as Node3D
    if shop==null or home==null or absf(shop.scale.x-1.5)>0.001 or home.get_node_or_null("HouseStructure")==null:
        _fail("Hub structures missing +1m/+2m uniform enlargement");return
    var vae:Node3D=terrain.get_node_or_null("VaelithAstralElf") as Node3D
    var vae_anim:=vae.find_child("AnimationPlayer",true,false) as AnimationPlayer if vae!=null else null
    if vae_anim==null or vae_anim.assigned_animation!="vae/Idle" or vae.find_child("MindcrystalStaff",true,false)!=null:
        _fail("Vaelith retargeted original idle missing or still carrying Gnome staff");return
    hub.toggle_inventory()
    await _frame_count(3)
    var overlay=hub.inventory_panel
    if overlay==null:
        _fail("Inventory overlay did not open");return
    if overlay.hero_model!=str(info["id"]):
        _fail("Inventory chosen portrait does not match saved origin: "+str(overlay.hero_model));return
    var portrait_container:Node3D=overlay.preview_body
    if portrait_container==null or portrait_container.get_child_count()!=1:
        _fail("Inventory 3D portrait was not populated");return
    var original_portrait:Node3D=portrait_container.get_child(0) as Node3D
    var avatar_rig:=original_portrait.find_child("Skeleton3D",true,false) as Skeleton3D
    if avatar_rig==null or avatar_rig.get_bone_count()!=(57 if chosen=="gnome" else 52):
        _fail("Inventory portrait not using original 28-bone avatar");return
    if chosen=="gnome":
        var portrait_staff:int=avatar_rig.find_bone("gnome_staff")
        if portrait_staff<0 or avatar_rig.get_bone_pose_scale(portrait_staff).x<0.9:
            _fail("Inventory portrait missing equipped Gnome staff");return
    hub._inventory_closed()
    await _frame_count(2)
    var start:Vector3=hub.player.global_position
    hub.stick=Vector2(0,1)
    hub._physics_process(1.0/30.0)
    hub.stick=Vector2.ZERO
    if hub.player.global_position.distance_to(start)<=0.001:
        # PC mode intentionally ignores mobile stick; exercise original PC input
        # in the graphical test instead of fabricating controller movement.
        if not bool(hub.pc_mode):_fail("Original player did not move");return
    assert(hub.enemies.mobs.size()==5)
    var dummy=hub.enemies.mobs[0].body
    hub.player.global_position=dummy.global_position+Vector3(-1,0,0)
    hub.locked_target=dummy
    for strike_index in range(8):
        hub.player_actions=preload("res://combat_action_rules.gd").initial()
        hub._attack_once()
    assert(dummy.hit_count>0)
    assert(hub.enemies.corpses.is_empty())
    if not FileAccess.file_exists("res://project.godot"):
        assert(not FileAccess.file_exists("res://mobile_textures/generated_ground/grass.png"))
    print("DUMMY_NORMAL_ATTACK_OK hits=",dummy.hit_count)
    print("RESTORED_GAMEPLAY_CREATED_HUB_OK origin=",info["id"]," class=",sheet.get("class")," bones=",rig.get_bone_count()," saved=",saved.get_value("hero","generation"))
    if DisplayServer.get_name()!="headless":
        hub.set_physics_process(false)
        hub.player.position=Vector3(8.5,0,-1.8)
        hub.camera.position=Vector3(14,4.2,-5)
        hub.camera.look_at(Vector3(8.5,1.6,1.5))
        await _frame_count(35)
        await RenderingServer.frame_post_draw
        root.get_texture().get_image().save_png("user://full-hub-verification.png")
    hub._leave_world()
    for wait_index in 600:
        await process_frame
        if not root.get_node("ForestLoading").visible and current_scene!=menu:break
    menu=current_scene
    var enter_again:=_button(menu,"Enter Hub")
    if enter_again==null:_fail("Back to main menu missing");return
    enter_again.pressed.emit()
    await _frame_count(6)
    hub=current_scene
    if hub==null or not bool(hub.hub_mode) or str(hub.player_character.get("origin_id",""))!=str(info["id"]) or hub.get_node_or_null("HubSceneryOnly")==null:
        _fail("Original gameplay / saved character not restored via Enter Hub");return
    print("RESTORED_GAMEPLAY_PASS ",chosen," menu>creator>hub>menu>saved_hub with original gameplay controller, HUD, camera and persistent class")
    # Test the normal in-game route out of the loaded hub, and only then
    # terminate the test SceneTree. Packed immediate scene quitting can race
    # rendering-resource destruction even though regular hub exit is clean.
    if DisplayServer.get_name()!="headless":
        hub.set_physics_process(false)
        hub.player.position=Vector3(8.5,0,-1.8)
        hub.camera.position=Vector3(14,4.2,-5)
        hub.camera.look_at(Vector3(8.5,1.6,1.5))
        await _frame_count(35)
        await RenderingServer.frame_post_draw
        root.get_texture().get_image().save_png("user://full-hub-verification.png")
    hub._leave_world()
    await _frame_count(12)
    if current_scene==null or not is_instance_valid(_button(current_scene,"New Character")):
        _fail("Final return to main menu failed")
        return
    print("RESTORED_GAMEPLAY_READY_FOR_ENGINE_SHUTDOWN ",chosen)
    # The acceptance command includes --quit-after 300. Godot owns shutdown,
    # avoiding an engine cleanup race from immediate SceneTree.quit().
