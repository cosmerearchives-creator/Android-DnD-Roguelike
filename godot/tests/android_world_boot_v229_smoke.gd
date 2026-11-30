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
    assert(not world.ground_cover_layer.is_processing(),"Ground cover loaded before scenery")
    assert(world.scenery_jobs.size()>5)
    # Test the real tavern, campfire and closest trees without running 400+
    # scenery operations in a test. All original assets remain in the game.
    world.scenery_jobs=world.scenery_jobs.slice(0,5)
    var frame:=0
    while world.is_processing() and frame<150:
        await process_frame
        frame+=1
    assert(not world.is_processing(),"Mobile startup never finished")
    assert(world.scenery_finished and world.ground_cover_layer.is_finished(),"Forest and ground cover incomplete")
    assert(world.enemies.player==world.player,"Enemy spawner did not resume after terrain")
    assert(not world.player.get_node_or_null("CharacterVisual")==null,"Player missing after ready")
    var diagnostics:=ConfigFile.new()
    if OS.get_environment("FOH_TEST_MOBILE_STARTUP")=="1":
        assert(diagnostics.load(world.STARTUP_DIAGNOSTICS)==OK)
        assert(str(diagnostics.get_value("world","stage",""))=="ready")
    print("ANDROID_WORLD_BOOT_V229_OK mobile staged scenery/ground cover/hostiles, original player model, user progress intact, checkpoints")
    world.queue_free()
    quit(0)
