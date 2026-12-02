extends SceneTree
## v244: same deterministic 24m scene chunks on desktop and Android.
func _initialize()->void:call_deferred("_run")
func fail(msg:String)->void:
    printerr("CHUNK_STREAMING_V244_FAILED: "+msg)
    quit(1)
func _drain(world:Node3D)->void:
    for i in 100:
        if world.chunk_pending.is_empty():return
        world._process_chunk_queue()
func _run()->void:
    var world:Node3D=(load("res://world.tscn") as PackedScene).instantiate()
    root.add_child(world)
    if world.pc_mode!=(OS.get_environment("FOH_TEST_PC")=="1"):
        fail("PC/Android test platform selection incorrect");return
    var frame:=0
    while world.is_processing() and frame<700:
        await process_frame
        frame+=1
    if world.pc_mode:
        # PC begins playing while vegetation sources finish in the background.
        for i in 180:
            if world.ground_cover_layer.is_finished():break
            await process_frame
    if world.is_processing() or not world.ground_cover_layer.is_finished() or world.scenery_jobs.size()!=420:
        fail("Full deterministic scenery plan or startup failed");return
    var resident:int=world.mobile_scenery.size()
    if resident<=0 or resident>=420 or world.chunk_nodes.size()>9 or not world.chunk_nodes.has(Vector2i(0,0)):
        fail("Initial chunk residency incorrect: "+str(resident));return
    if world.ground_cover_layer.chunk_sources.size()!=40 or world.ground_cover_layer.batches.size()>40:
        fail("Original vegetation source variants or merged draw batches missing");return
    var source_mesh:=world.terrain_chunk_mesh.multimesh.mesh as PlaneMesh
    if source_mesh==null or source_mesh.material!=world.terrain_layer.material or world.terrain_chunk_mesh.multimesh.instance_count!=81:
        fail("Original full-resolution terrain material not streamed in one GPU batch");return
    var start_chunk:Node3D=world.chunk_nodes[Vector2i(0,0)]
    if start_chunk.get_node_or_null("Tavern")!=null or world.mobile_landmark_nodes.has("tavern"):
        fail("Removed tavern still appears in the forest");return
    var start_campfire:Node3D=start_chunk.get_node_or_null("TavernCampfire")
    if not world.pc_mode:
        if world.mobile_landmark_jobs.size()!=1 or is_instance_valid(start_campfire):
            fail("Mobile must defer large original landmark assets until approached");return
        world.player.global_position=Vector3(19,0,11.4)
        world._sync_mobile_landmarks()
        start_campfire=world.mobile_landmark_nodes.get("campfire") as Node3D
        world.player.global_position=Vector3.ZERO
    if not is_instance_valid(start_campfire) or start_campfire.position.distance_to(Vector3(19,0,11.4))>0.01:
        fail("Campfire original placement not present on approach");return
    var initial_ground_batches:int=world.ground_cover_layer.batches.size()
    var previous_instances:int=world.scenery_placed
    world.player.global_position=Vector3(100,0,0)
    world._sync_mobile_landmarks()
    world._refresh_streamed_scenery(world.player.global_position,true)
    _drain(world)
    await process_frame
    if world.chunk_nodes.has(Vector2i(0,0)) or is_instance_valid(start_campfire):
        fail("Distant chunk mesh/collision remained resident");return
    if world.chunk_nodes.size()>25 or world.mobile_scenery.size()>=420:
        fail("Active chunk memory budget exceeded");return
    if world.ground_cover_layer.batches.size()!=0:
        fail("Distant groundcover GPU batches not unloaded");return
    if world.terrain_render_center!=Vector2i(4,0):
        fail("Terrain did not stream with 100m player movement");return
    var outside_tiles:MultiMesh=world.terrain_chunk_mesh.multimesh
    if outside_tiles.instance_count>=81:
        fail("Out-of-bounds terrain chunks still instantiated");return
    var tile_aabb:AABB=source_mesh.get_aabb()
    for i in outside_tiles.instance_count:
        var tile_transform:Transform3D=outside_tiles.get_instance_transform(i)
        for corner in 8:
            var edge:Vector3=tile_transform*tile_aabb.get_endpoint(corner)
            if absf(edge.x)>110.01 or absf(edge.z)>110.01:
                fail("Terrain exceeds original physics map boundary");return
    world.player.global_position=Vector3.ZERO
    world._refresh_streamed_scenery(world.player.global_position,true)
    _drain(world)
    await process_frame
    var restored:Node3D=(world.chunk_nodes[Vector2i(0,0)] as Node3D).get_node_or_null("TavernCampfire")
    if not world.pc_mode:
        world.player.global_position=Vector3(19,0,11.4)
        world._sync_mobile_landmarks()
        restored=world.mobile_landmark_nodes.get("campfire") as Node3D
        world.player.global_position=Vector3.ZERO
    if not is_instance_valid(restored) or restored.position.distance_to(Vector3(19,0,11.4))>0.01:
        fail("Reload changed deterministic campfire transform");return
    if world.ground_cover_layer.batches.size()!=initial_ground_batches or world.chunk_pending.size()>0:
        fail("Return failed to rebuild groundcover and scene");return
    if world.terrain_render_center!=Vector2i.ZERO or world.scenery_placed<=previous_instances:
        fail("Terrain or scenery did not reload");return
    print("CHUNK_STREAMING_V244_OK pc=",world.pc_mode," planned=420 initially=",resident," loaded_after=",world.mobile_scenery.size()," cover_sources=40")
    world.queue_free()
    await process_frame
    quit(0)
