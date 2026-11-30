extends SceneTree
## Exercise gameplay after the world reports ready, including player idle,
## movement, combat animation and staged enemy creation. No scenery truncation.
func _initialize() -> void:
    call_deferred("_run")

func _fail(reason: String) -> void:
    printerr("ANDROID_POST_READY_V234_FAILED: " + reason)
    quit(1)

func _run() -> void:
    var scene := load("res://world.tscn") as PackedScene
    if scene == null:
        _fail("Missing world")
        return
    var world: Node3D = scene.instantiate()
    root.add_child(world)
    var frame := 0
    while world.is_processing() and frame < 700:
        await process_frame
        frame += 1
    if world.is_processing() or world.enemies.player != world.player:
        _fail("World did not reach ready")
        return
    var visual := world.player.get_node_or_null("CharacterVisual") as Node3D
    if visual == null:
        _fail("Player visual missing")
        return
    var animation := visual.get_node_or_null("SharedHumanoidAnimations") as AnimationPlayer
    if animation == null:
        _fail("Player animations missing")
        return
    var first_clip: String = ""
    for i in 270:
        if i == 60:
            world.stick = Vector2(0.5,0.5)
        if i == 120:
            world.stick = Vector2.ZERO
        if i == 150:
            world.action("Attack")
        if i == 210:
            world.sneaking = true
        await physics_frame
        if i == 40:
            first_clip = world._last_fitted_clip
        if i == 50 and world._last_fitted_clip != first_clip:
            _fail("Idle clip unexpectedly changed")
            return
    if world.enemies.mobs.size() < 5:
        _fail("Enemy population stalled after ready: %d" % world.enemies.mobs.size())
        return
    if world._last_fitted_clip.is_empty():
        _fail("Animation fitting never initialized")
        return
    print("ANDROID_POST_READY_V234_OK world frames=%d enemies=%d fitted_clip=%s" % [frame,world.enemies.mobs.size(),world._last_fitted_clip])
    world.queue_free()
    await process_frame
    quit(0)
