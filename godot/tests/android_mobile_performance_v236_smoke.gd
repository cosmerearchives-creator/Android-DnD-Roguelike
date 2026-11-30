extends SceneTree
## v244: both platforms load nearby scenery and unload/rebuild distant chunks.
func _initialize()->void:call_deferred("_run")
func fail(reason:String)->void:
    printerr("ANDROID_MOBILE_PERFORMANCE_V236_FAILED: "+reason)
    quit(1)
func _drain(world:Node3D)->void:
    for i in 110:
        if world.chunk_pending.is_empty():return
        world._process_chunk_queue()
func _run()->void:
    var world:Node3D=(load("res://world.tscn") as PackedScene).instantiate()
    root.add_child(world)
    if world.pc_mode or world.scenery_jobs.size()!=415:
        fail("Full authored forest unavailable");return
    var frames:=0
    while world.is_processing() and frames<700:
        await process_frame
        frames+=1
    if world.is_processing():
        fail("Streaming world startup never finished");return
    var initial:int=world.mobile_scenery.size()
    if initial<=0 or initial>=415 or world.chunk_nodes.size()>9:
        fail("Scenery was not spatially limited: "+str(initial));return
    if world.camera.far>54.0 or not is_equal_approx(world.camera.far,float(world.phone_settings.get("camera_far",42.0))):
        fail("Phone graphics preset camera far incorrect");return
    var sun:DirectionalLight3D=null
    for item in world.get_children():
        if item is DirectionalLight3D:sun=item
    if sun==null or sun.shadow_enabled:
        fail("Mobile sun shadows not disabled");return
    if not world.chunk_nodes.has(Vector2i(0,0)):
        fail("Spawn chunk not resident");return
    var original_node:Node3D=world.chunk_nodes[Vector2i(0,0)]
    var original_tavern:Node3D=original_node.get_node_or_null("Tavern")
    if original_tavern==null or original_tavern.global_position.distance_to(Vector3(21,0,0))>0.01:
        fail("Original tavern position lost");return
    var original_cover:int=world.ground_cover_layer.chunk_batches.size()
    for cycle in 3:
        world.player.global_position=Vector3(100,0,0)
        world._refresh_streamed_scenery(world.player.global_position,true)
        _drain(world)
        await process_frame
        if world.chunk_nodes.has(Vector2i(0,0)) or is_instance_valid(original_tavern):
            fail("Distant chunk retained its 3D instances");return
        if world.mobile_scenery.size()>=415 or world.chunk_nodes.size()>25:
            fail("Unloaded distant scenery remained in memory");return
        if world.terrain_render_center!=Vector2i(4,0):
            fail("Ground rendering did not stream to player");return
        world.player.global_position=Vector3.ZERO
        world._refresh_streamed_scenery(world.player.global_position,true)
        _drain(world)
        await process_frame
        if not world.chunk_nodes.has(Vector2i(0,0)):
            fail("Return did not reload original chunk");return
        var restored:Node3D=world.chunk_nodes[Vector2i(0,0)].get_node_or_null("Tavern")
        if not is_instance_valid(restored) or restored.global_position.distance_to(Vector3(21,0,0))>0.01:
            fail("Tavern did not return at original position");return
        if world.ground_cover_layer.chunk_batches.size()!=original_cover:
            fail("Groundcover chunk batches not restored");return
        if world.terrain_render_center!=Vector2i.ZERO:
            fail("Terrain origin not restored");return
    var cover_planned:=0
    for n in world.ground_cover_layer.instance_counts.values():cover_planned+=int(n)
    if cover_planned!=1666 or world.ground_cover_layer.chunk_sources.size()!=40:
        fail("Original vegetation sources/placements lost");return
    print("ANDROID_MOBILE_PERFORMANCE_V236_OK planned=415 start=%d loaded=%d cycles=3 cover=1666" % [initial,world.mobile_scenery.size()])
    world.queue_free()
    await process_frame
    quit(0)
