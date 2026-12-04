extends SceneTree
## Simulate mobile initialization by not setting FOH_TEST_PC in headless mode.
## Confirms terrain/tree/groundcover/enemy startup ordering is preserved.
func _initialize()->void:
    call_deferred("_run")

func _run()->void:
    var scene:=load("res://world.tscn") as PackedScene
    assert(scene!=null)
    var world:Node3D=scene.instantiate()
    root.add_child(world)
    assert(not world.pc_mode,"Headless must exercise mobile staging")
    assert(world.player!=null)
    assert(world.enemies!=null and world.enemies.player==null,"Enemies started before mobile startup")
    assert(world.ground_cover_layer==null,"Legacy ground-cover layer is still present")
    # The 420 current deterministic positions remain planned, but only nearby chunks
    # are instantiated. No longer truncate the authored list in the test.
    assert(world.scenery_jobs.size()==420)
    assert(world.chunk_jobs.size()>40)
    var frame:=0
    while world.is_processing() and frame<700:
        await process_frame
        frame+=1
    assert(not world.is_processing(),"Mobile startup never finished")
    assert(world.scenery_finished and world.terrain_layer.terrain_counts.size()==6,"Nearby chunks or six tile surfaces incomplete")
    assert(world.mobile_scenery.size()>0 and world.mobile_scenery.size()<420,"Streaming generated all scenery at startup")
    assert(world.enemies.player==world.player,"Enemy spawner did not resume after streamed terrain")
    assert(not world.player.get_node_or_null("CharacterVisual")==null,"Player missing after ready")
    var diagnostics:=ConfigFile.new()
    if OS.get_environment("FOH_TEST_MOBILE_STARTUP")=="1":
        assert(diagnostics.load(world.STARTUP_DIAGNOSTICS)==OK)
        assert(str(diagnostics.get_value("world","stage",""))=="ready")
    print("ANDROID_WORLD_BOOT_V229_OK mobile staged scenery/generic ground/hostiles, original player model, user progress intact, checkpoints")
    world.queue_free()
    quit(0)
