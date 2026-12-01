extends SceneTree
const TRACE = preload("res://world_startup_diagnostics.gd")

func _initialize() -> void:
    call_deferred("_run")

func _run() -> void:
    TRACE.session_start()
    var previous := ConfigFile.new()
    assert(previous.load(TRACE.PATH) == OK)
    var previous_session := int(previous.get_value("world", "app_session", 0))
    assert(not bool(previous.get_value("world", "attempted_in_session", true)))
    var prior_stage := str(previous.get_value("world", "stage", ""))
    var prior_build := str(previous.get_value("world", "build", ""))
    assert(TRACE.summary().contains("No world attempt recorded in this app session"))
    TRACE.begin_world()
    var started := ConfigFile.new()
    assert(started.load(TRACE.PATH) == OK)
    assert(int(started.get_value("world", "attempt", 0)) >= 1)
    assert(str(started.get_value("world", "stage", "")) == "world requested")
    assert(bool(started.get_value("world", "attempted_in_session", false)))
    var run := (load("res://world.tscn") as PackedScene).instantiate() as Node3D
    root.add_child(run)
    var frames := 0
    while run.is_processing() and frames < 700:
        await process_frame
        frames += 1
    assert(not run.is_processing())
    var ready := ConfigFile.new()
    assert(ready.load(TRACE.PATH) == OK)
    assert(str(ready.get_value("world", "stage", "")) == "ready")
    assert(str(ready.get_value("world", "build", "")) == TRACE.version())
    assert(int(ready.get_value("world", "app_session", 0)) == previous_session)
    assert(TRACE.summary().contains("Last stage: ready"))
    # Suspend live physics while asserting a deterministic checkpoint.
    # Chunk streaming and AI now continue during gameplay, so otherwise the
    # asynchronous native physics tick can overwrite this test-only stage.
    run.set_physics_process(false)
    run._gameplay_checkpoint_second = -1
    # Exercise the 3-second diagnostic boundary without mistaking the
    # elapsed 4th second for exactly 3. This is a synthetic checkpoint test:
    # retain the runtime's actual elapsed-seconds telemetry semantics.
    run._gameplay_started_at_usec = Time.get_ticks_usec() - 3200000
    run._physics_process(0.016)
    var live := ConfigFile.new()
    assert(live.load(TRACE.PATH) == OK)
    assert(str(live.get_value("world", "stage", "")) == "gameplay 3s")
    assert(int(live.get_value("world", "runtime_seconds", 0)) == 3)
    assert(TRACE.summary().contains("Last stage: gameplay 3s"))
    TRACE.session_start()
    assert(TRACE.summary().contains("No world attempt recorded in this app session"))
    print("WORLD_CHECKPOINT_V235_OK fresh attempt, version from manifest, preserved prior record, gameplay 3s, next session distinguished")
    run.queue_free()
    await process_frame
    quit(0)
