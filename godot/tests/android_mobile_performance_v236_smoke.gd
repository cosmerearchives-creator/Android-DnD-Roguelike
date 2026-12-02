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
    if world.pc_mode or world.scenery_jobs.size()!=420:
        fail("Full authored forest unavailable");return
    var frames:=0
    while world.is_processing() and frames<700:
        await process_frame
        frames+=1
    if world.is_processing():
        fail("Streaming world startup never finished");return
    var initial:int=world.mobile_scenery.size()
    if initial<=0 or initial>=420 or world.chunk_nodes.size()>9:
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
    if original_node.get_node_or_null("Tavern")!=null or world.mobile_landmark_nodes.has("tavern"):
        fail("Removed tavern still appears in the forest");return
    var original_campfire:Node3D=original_node.get_node_or_null("TavernCampfire")
    if original_campfire!=null or world.mobile_landmark_jobs.size()!=1:
        fail("Mobile still allocates campfire beyond draw distance");return
    world.player.global_position=Vector3(19,0,11.4)
    world._sync_mobile_landmarks()
    original_campfire=world.mobile_landmark_nodes.get("campfire") as Node3D
    if original_campfire==null or original_campfire.global_position.distance_to(Vector3(19,0,11.4))>0.01:
        fail("Original campfire not streamed on player approach");return
    world.player.global_position=Vector3.ZERO
    var original_cover:int=world.ground_cover_layer.chunk_batches.size()
    for cycle in 3:
        world.player.global_position=Vector3(100,0,0)
        world._sync_mobile_landmarks()
        world._refresh_streamed_scenery(world.player.global_position,true)
        _drain(world)
        await process_frame
        if world.chunk_nodes.has(Vector2i(0,0)) or is_instance_valid(original_campfire):
            fail("Distant chunk retained its 3D instances");return
        if world.mobile_scenery.size()>=420 or world.chunk_nodes.size()>25:
            fail("Unloaded distant scenery remained in memory");return
        if world.terrain_render_center!=Vector2i(4,0):
            fail("Ground rendering did not stream to player");return
        world.player.global_position=Vector3.ZERO
        world._refresh_streamed_scenery(world.player.global_position,true)
        _drain(world)
        await process_frame
        if not world.chunk_nodes.has(Vector2i(0,0)):
            fail("Return did not reload original chunk");return
        if is_instance_valid(world.chunk_nodes[Vector2i(0,0)].get_node_or_null("TavernCampfire")):
            fail("Campfire unnecessarily loaded at distant mobile spawn");return
        world.player.global_position=Vector3(19,0,11.4)
        world._sync_mobile_landmarks()
        var restored:Node3D=world.mobile_landmark_nodes.get("campfire") as Node3D
        world.player.global_position=Vector3.ZERO
        if not is_instance_valid(restored) or restored.global_position.distance_to(Vector3(19,0,11.4))>0.01:
            fail("Campfire did not return at original position on approach");return
        if world.ground_cover_layer.chunk_batches.size()!=original_cover:
            fail("Groundcover chunk batches not restored");return
        if world.terrain_render_center!=Vector2i.ZERO:
            fail("Terrain origin not restored");return
    # The authored deterministic placements remain complete even on Balanced/
    # Performance phone presets, which intentionally thin runtime batches.
    # instance_counts measures visible-quality selections, not source positions.
    var source_placements:int=0
    for placements in world.ground_cover_layer._placements.values():
        source_placements+=(placements as Array).size()
    var selected_placements:int=0
    for n in world.ground_cover_layer.instance_counts.values():
        selected_placements+=int(n)
    var source_variants:int=world.ground_cover_layer.chunk_sources.size()
    if source_placements!=1666 or source_variants!=40 or not world.ground_cover_layer.is_finished():
        fail("Original vegetation sources/placements lost: authored=%d variants=%d finished=%s" % [source_placements,source_variants,str(world.ground_cover_layer.is_finished())]);return
    if selected_placements<=0 or selected_placements>source_placements:
        fail("Runtime vegetation density invalid: %d of %d" % [selected_placements,source_placements]);return
    print("ANDROID_MOBILE_PERFORMANCE_V236_OK planned=420 start=%d loaded=%d cycles=3 authored_cover=%d runtime_cover=%d variants=%d" % [initial,world.mobile_scenery.size(),source_placements,selected_placements,source_variants])
    world.queue_free()
    await process_frame
    quit(0)
