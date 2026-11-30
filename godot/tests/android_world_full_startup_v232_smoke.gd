extends SceneTree
## Complete Android-equivalent forest bootstrap. No scenery truncation.
## CI runs with FOH_TEST_MOBILE_STARTUP=1 to preserve progress checkpoints.
func _initialize() -> void:
    call_deferred("_run")

func _fail(reason: String) -> void:
    printerr("ANDROID_WORLD_FULL_V232_FAILED: " + reason)
    quit(1)

func _run() -> void:
    var scene := load("res://world.tscn") as PackedScene
    if scene == null:
        _fail("World scene missing")
        return
    var world: Node3D = scene.instantiate()
    root.add_child(world)
    if world.pc_mode or world.scenery_jobs.size() < 300:
        _fail("Full mobile scenery queue not populated")
        return
    if world.enemies.player != null or world.ground_cover_layer.is_processing():
        _fail("Heavy content began before scenery gate")
        return
    var frame := 0
    var initial_total: int = world.scenery_jobs.size()
    var ground_cover_started := false
    while world.is_processing() and frame < 700:
        await process_frame
        frame += 1
        if world.scenery_finished and world.ground_cover_layer.is_processing():
            ground_cover_started = true
        if not world.scenery_finished and world.enemies.player != null:
            _fail("Enemies started before scenery finished")
            return
    if world.is_processing() or not world.scenery_finished or not world.ground_cover_layer.is_finished():
        _fail("World not ready after %d frames, scenery %d/%d cover %d" % [frame,world.scenery_placed,initial_total,world.ground_cover_layer._next_group])
        return
    if not ground_cover_started or world.scenery_placed != initial_total:
        _fail("Full scenery skipped or ground-cover gate bypassed")
        return
    if world.ground_cover_layer.usable_variant_count != 40:
        _fail("Ground-cover variant set changed")
        return
    var instances := 0
    for count in world.ground_cover_layer.instance_counts.values():
        instances += int(count)
    var density:float=float(world.ground_cover_layer.runtime_density)
    if density>=0.999 and instances!=1666:
        _fail("Full-quality ground-cover placement count changed: %d" % instances)
        return
    if density<0.999 and (instances<250 or instances>=1666):
        _fail("Mobile ground-cover reduction failed: %d at %.2f" % [instances,density])
        return
    if world.enemies.player != world.player or world.player.get_node_or_null("CharacterVisual") == null:
        _fail("Enemy scheduling or player model unavailable")
        return
    var cfg := ConfigFile.new()
    if OS.get_environment("FOH_TEST_MOBILE_STARTUP") == "1":
        if cfg.load(world.STARTUP_DIAGNOSTICS) != OK or str(cfg.get_value("world","stage","")) != "ready":
            _fail("Crash checkpoint did not reach ready")
            return
    print("ANDROID_WORLD_FULL_V232_OK scenery=%d cover=%d frames=%d enemies_gate=ready" % [initial_total,instances,frame])
    world.queue_free()
    await process_frame
    quit(0)
