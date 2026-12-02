extends SceneTree
## v244: true chunk-based startup; retain original authored placement density.
func _initialize()->void:call_deferred("_run")
func _fail(why:String)->void:
    printerr("ANDROID_WORLD_FULL_V232_FAILED: "+why)
    quit(1)
func _run()->void:
    var world:Node3D=(load("res://world.tscn") as PackedScene).instantiate()
    root.add_child(world)
    if world.pc_mode or world.scenery_jobs.size()!=420 or world.chunk_jobs.size()<40:
        _fail("Expected 420 deterministic scenery positions not preserved");return
    if world.enemies.player!=null or world.ground_cover_layer.is_processing():
        _fail("Enemy and vegetation startup staged incorrectly");return
    var frame:=0
    var ground_started:=false
    while world.is_processing() and frame<700:
        await process_frame
        frame+=1
        if world.scenery_finished and world.ground_cover_layer.is_processing():
            ground_started=true
        if not world.scenery_finished and world.enemies.player!=null:
            _fail("Enemy scheduling started before near chunks");return
    if world.is_processing() or not world.scenery_finished or not world.ground_cover_layer.is_finished():
        _fail("Initial nearby chunks not ready: "+str(frame));return
    if not ground_started or world.ground_cover_layer.chunk_sources.size()!=40:
        _fail("Full unchanged groundcover sources not decoded");return
    var instances:=0
    for n in world.ground_cover_layer.instance_counts.values():instances+=int(n)
    var density:float=float(world.ground_cover_layer.runtime_density)
    if density>=0.999 and instances!=1666:
        _fail("Original source groundcover placements changed: "+str(instances));return
    if density<0.999 and (instances<int(1666.0*density*0.65) or instances>=1666):
        _fail("Incorrect configured groundcover density");return
    var resident:int=world.mobile_scenery.size()
    if resident<=0 or resident>=world.scenery_jobs.size() or world.chunk_nodes.size()>9:
        _fail("Entire world loaded rather than nine nearby chunks: "+str(resident));return
    if world.ground_cover_layer.chunk_batches.size()>9 or world.ground_cover_layer.chunk_batches.size()==0:
        _fail("Vegetation not limited to nearby chunks");return
    if world.terrain_chunk_mesh.multimesh.instance_count!=81:
        _fail("Terrain missing nine-by-nine streamed mesh buffer");return
    if world.enemies.player!=world.player:
        _fail("Enemies did not resume after initial chunk load");return
    var cfg:=ConfigFile.new()
    if OS.get_environment("FOH_TEST_MOBILE_STARTUP")=="1":
        if cfg.load(world.STARTUP_DIAGNOSTICS)!=OK or str(cfg.get_value("world","stage",""))!="ready":
            _fail("Mobile checkpoint not ready");return
    print("ANDROID_WORLD_FULL_V232_OK planned=420 resident=%d cover=%d chunks=%d frames=%d enemies_gate=ready" % [resident,instances,world.chunk_nodes.size(),frame])
    world.queue_free()
    await process_frame
    quit(0)
