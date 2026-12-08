extends SceneTree
func _initialize()->void:call_deferred("_run")
func _fail(reason:String)->void:
    printerr("MOBILE_V284_TACTICAL_FAIL "+reason)
    paused=false
    quit(1)
func _run()->void:
    root.size=Vector2i(1536,708)
    if change_scene_to_file("res://world_hub.tscn")!=OK:
        _fail("hub failed to open");return
    for i in 30:await process_frame
    var world:Node3D=current_scene
    if world==null or world.pc_mode or world.hud==null or world.targeting_controller==null:
        _fail("mobile hub setup failed");return
    world.hud_action("Tactical Strike")
    if not is_instance_valid(world.targeting_overlay) or not paused:
        _fail("Tactical Strike did not freeze simulation");return
    var overlay:Control=world.targeting_overlay
    if overlay.target_mode!="Mobile" or overlay.action_picker==null or overlay.action_picker.item_count<1:
        _fail("action selection missing");return
    if overlay.confirm_button.visible!=true or overlay.cancel_button.visible!=true:
        _fail("touch strike/abort buttons missing");return
    if not overlay.confirm_button.disabled:
        _fail("strike should require selected valid target");return
    var initial:String=overlay.selected_action
    if overlay.action_picker.item_count>1:
        var other:int=0 if overlay.action_picker.get_item_text(0)!=initial else 1
        overlay._mobile_action_changed(other)
        if overlay.selected_action!=overlay.action_picker.get_item_text(other) or world.target_action!=overlay.selected_action:
            _fail("paused action switch failed or execution action stale");return
    overlay._cancel()
    if paused or is_instance_valid(world.targeting_overlay):
        _fail("cancel did not restore live play");return
    print("MOBILE_V284_TACTICAL_OK paused, options=",overlay.action_picker.item_count if is_instance_valid(overlay) else "released"," cancelled safely")
    quit(0)
