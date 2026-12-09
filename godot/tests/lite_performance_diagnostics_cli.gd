extends SceneTree
## LITE-only integration gate: hub+expedition visible FPS and reversible controls.
const FPS=preload("res://fps_counter_settings.gd")
func _initialize()->void:call_deferred("_run")
func _fail(why:String)->void:
    printerr("LITE_DIAGNOSTICS_FAIL "+why)
    paused=false
    quit(1)
func _frames(n:int)->void:
    for i in n:await process_frame
func _check_common(world:Node3D,world_name:String)->bool:
    if world==null or not is_instance_valid(world.performance_diagnostics):
        _fail(world_name+" lacks LITE overlay");return false
    var diag:CanvasLayer=world.performance_diagnostics
    if not diag.has_method("open_panel") or not diag.has_method("_reset_experiments"):
        _fail(world_name+" lacks diagnostic actions");return false
    var label:Label=diag.find_child("LiteWorldFPS",true,false)
    var open:Button=world.menu_panel.find_child("OpenLiteDiagnostics",true,false)
    if label==null or open==null:
        _fail(world_name+" lacks FPS or mobile pause entry");return false
    if label.get_parent().visible!=FPS.enabled():
        _fail(world_name+" FPS does not respect saved visibility");return false
    if world._pc_pause!=null and world._pc_pause.find_child("LitePerformanceDiagnostics",true,false)==null:
        _fail(world_name+" lacks desktop settings access");return false
    open.pressed.emit()
    if not diag.panel_open or not diag.dialog.visible:
        _fail(world_name+" diagnostics panel failed to open");return false
    diag.close_panel()
    if diag.dialog.visible:_fail(world_name+" panel stayed open");return false
    return true
func _run()->void:
    if not FPS.save_enabled(true):_fail("cannot enable FPS in isolated user scope");return
    var old_cap:int=Engine.max_fps
    if change_scene_to_file("res://world_hub.tscn")!=OK:
        _fail("hub scene failed");return
    await _frames(12)
    var hub:Node3D=current_scene
    if hub==null or not hub.hub_mode:_fail("hub missing");return
    if not _check_common(hub,"hub"):return
    var diag:CanvasLayer=hub.performance_diagnostics
    var original_scale:float=hub.get_viewport().scaling_3d_scale
    diag._set_scale(0.5)
    if not is_equal_approx(hub.get_viewport().scaling_3d_scale,0.5):
        _fail("hub scaling did not apply live");return
    diag._set_toggle("shadows",false)
    if hub._sun.shadow_enabled:_fail("hub shadows did not switch off");return
    diag._reset_experiments()
    if not is_equal_approx(hub.get_viewport().scaling_3d_scale,original_scale):
        _fail("hub render scale not restored");return
    if Engine.max_fps!=old_cap:_fail("FPS cap changed unexpectedly");return
    print("LITE_HUB_DIAGNOSTICS_PASS live_FPS_panel=true scale_50=true sun_shadows_toggle=true reset=true")
    if change_scene_to_file("res://procedural_expedition.tscn")!=OK:
        _fail("expedition scene failed");return
    await _frames(15)
    var expedition:Node3D=current_scene
    if expedition==null or not expedition.procedural_expedition_mode:
        _fail("expedition missing");return
    if not _check_common(expedition,"expedition"):return
    var exp_diag:CanvasLayer=expedition.performance_diagnostics
    var terrain:Node3D=expedition.procedural_expedition
    if terrain.scenery_batches.is_empty():_fail("procedural scenery missing");return
    exp_diag._set_toggle("trees",false)
    var tree_count:int=0
    for batch in terrain.scenery_batches:
        if str(batch.kind) in exp_diag.TREE_KINDS:
            tree_count+=1
            if (batch.node as Node3D).visible:_fail("a tree remained rendered");return
    if tree_count==0:_fail("no trees found for test");return
    exp_diag._set_toggle("rocks",false)
    var rock_count:int=0
    for batch in terrain.scenery_batches:
        if str(batch.kind) in exp_diag.ROCK_KINDS:
            rock_count+=1
            if (batch.node as Node3D).visible:_fail("a rock remained rendered");return
    if rock_count==0:_fail("no rocks found for test");return
    exp_diag._set_toggle("enemy_sim",false)
    if expedition.enemies.is_processing() or expedition.enemies.is_physics_processing():
        _fail("enemy simulation did not turn off");return
    exp_diag._reset_experiments()
    if not exp_diag.toggles.trees or not exp_diag.toggles.rocks or not exp_diag.toggles.enemy_sim:
        _fail("full reset did not restore settings");return
    FPS.save_enabled(false)
    await _frames(1)
    if exp_diag.fps_label.get_parent().visible:
        _fail("FPS toggle did not turn off");return
    FPS.save_enabled(true)
    await _frames(1)
    if not exp_diag.fps_label.get_parent().visible:
        _fail("FPS toggle did not turn on");return
    print("LITE_EXPEDITION_DIAGNOSTICS_PASS tree_batches=",tree_count," rock_batches=",rock_count,
        " enemy_sim_toggle=true live_fps_visibility=true reset=true")
    FPS.save_enabled(false)
    quit(0)
