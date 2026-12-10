extends SceneTree
const SCENE="res://procedural_expedition.tscn"
func _initialize()->void:call_deferred("_run")
func _fail(msg:String)->void:
    printerr("EXPEDITION_V292_FAIL "+msg)
    quit(1)
func _run()->void:
    if change_scene_to_file(SCENE)!=OK:_fail("scene load rejected");return
    for i in 12:await process_frame
    var world:Node3D=current_scene
    if world==null or not world.procedural_expedition_mode:_fail("world mode unavailable");return
    if world.procedural_expedition==null:_fail("terrain module absent");return
    var terrain:Node3D=world.procedural_expedition
    var report:Dictionary=terrain.report()
    if int(report.world_side_m)!=2048 or int(report.resident_chunks)<1:
        _fail("world bounds/chunks invalid: "+str(report));return
    if terrain.get_node_or_null("GeneratedSilverRiver")==null:
        _fail("generated river absent");return
    if terrain.get_node_or_null("ReturnPortal")==null:
        _fail("return gateway absent");return
    for bound in ["WorldBoundary_x_1","WorldBoundary_x_-1","WorldBoundary_z_1","WorldBoundary_z_-1"]:
        if terrain.get_node_or_null(bound)==null:
            _fail("world perimeter collision missing "+bound);return
    if world.expedition_controller==null:
        _fail("hub-return controller missing");return
    # A graphics showcase needs quick travel between distinct generated
    # landmarks, without changing hub state or character progression.
    var controller:Node=world.expedition_controller
    var tour_button:Button=controller.tour_button
    if tour_button==null or tour_button.disabled:
        _fail("tour landmark button missing");return
    tour_button.pressed.emit()
    if controller.tour_index!=0 or world.player.global_position.x<50.0:
        _fail("first generated viewpoint not reached");return
    var before:int=int(report.resident_chunks)
    world.player.global_position=Vector3(160,preload("res://procedural_expedition_data.gd").height_at(160,160)+1.5,160)
    # Sectors are generated on worker threads; wait in time, not frames.
    var deadline:int=Time.get_ticks_msec()+10000
    while int(terrain.report().created_chunks)<=before and Time.get_ticks_msec()<deadline:await process_frame
    var after:Dictionary=terrain.report()
    if int(after.created_chunks)<=before:
        _fail("streaming failed when player walked away");return
    if int(after.resident_chunks)>121:
        _fail("chunk residency exceeded desktop 11x11 budget");return
    var memory_mib:int=roundi(OS.get_static_memory_usage()/1048576.0)
    print("EXPEDITION_V292_OK mobile=",not world.pc_mode,
        " resident=",after.resident_chunks," created=",after.created_chunks,
        " grass=",after.grass_enabled," static_MiB=",memory_mib)
    quit(0)
