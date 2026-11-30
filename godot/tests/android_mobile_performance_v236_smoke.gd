extends SceneTree
## Android performance regression: preserve world content and mobile proximity culling.
func _initialize() -> void:
    call_deferred("_run")
func fail(reason: String) -> void:
    printerr("ANDROID_MOBILE_PERFORMANCE_V236_FAILED: " + reason)
    quit(1)
func _run() -> void:
    var world := (load("res://world.tscn") as PackedScene).instantiate()
    root.add_child(world)
    if world.pc_mode or world.scenery_jobs.size() < 300:
        fail("Test did not exercise mobile world")
        return
    var frames := 0
    while world.is_processing() and frames < 700:
        await process_frame
        frames += 1
    if world.is_processing() or world.mobile_scenery.size() != 415:
        fail("World content removed or not ready")
        return
    if world.camera.far > 54.0 or not is_equal_approx(world.camera.far,float(world.phone_settings.get("camera_far",42.0))):
        fail("Phone camera does not follow the selected graphics preset")
        return
    var sun: DirectionalLight3D = null
    for node in world.get_children():
        if node is DirectionalLight3D: sun = node
    if sun == null or sun.shadow_enabled:
        fail("Mobile sun shadows remain expensive")
        return
    world._refresh_mobile_scenery(1.0)
    var before := 0
    for scene in world.mobile_scenery:
        if scene.visible: before += 1
    if before <= 0 or before >= world.mobile_scenery.size():
        fail("Initial scene visibility not culled")
        return
    world.player.global_position = Vector3(52,0,0)
    world._refresh_mobile_scenery(1.0)
    var after := 0
    for scene in world.mobile_scenery:
        if scene.visible: after += 1
    if after <= 0 or after >= world.mobile_scenery.size():
        fail("Distant scenery remained active after moving")
        return
    if not world.scenery_finished or world.ground_cover_layer.usable_variant_count != 40:
        fail("Original environment data changed")
        return
    for i in 180:
        await physics_frame
    if world.enemies.mobs.size() < 5:
        fail("Enemy population or runtime failed")
        return
    print("ANDROID_MOBILE_PERFORMANCE_V236_OK scenery=415 visible_spawn=%d visible_move=%d enemies=%d" % [before,after,world.enemies.mobs.size()])
    world.queue_free()
    await process_frame
    quit(0)
