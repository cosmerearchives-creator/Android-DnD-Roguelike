extends RefCounted
## Persistent Android boot provenance. No account data or gameplay state changed.
const PATH := "user://world_startup_diagnostics.cfg"
const RELEASE := "res://release-version.json"
const SESSION := "user://world_app_session.cfg"

static func version() -> String:
    if FileAccess.file_exists(RELEASE):
        var raw: Variant = JSON.parse_string(FileAccess.get_file_as_string(RELEASE))
        if raw is Dictionary:
            return str(raw.get("versionName", "unknown"))
    return "development"

static func _save(trace: ConfigFile) -> void:
    var error := trace.save(PATH)
    if error != OK:
        push_warning("World startup checkpoint failed to save: %d" % error)

static func session_start() -> void:
    if not OS.has_feature("android") and OS.get_environment("FOH_TEST_MOBILE_STARTUP") != "1": return
    var session := ConfigFile.new()
    session.load(SESSION)
    var number := int(session.get_value("app", "counter", 0)) + 1
    session.set_value("app", "counter", number)
    session.save(SESSION)
    var trace := ConfigFile.new()
    trace.load(PATH)
    # If the previous app session never marked a normal return to menu,
    # the process went away unexpectedly. This is NOT the Android exit reason.
    var prior_active := bool(trace.get_value("world", "active", false))
    trace.set_value("world", "prior_exit_unconfirmed", prior_active)
    trace.set_value("world", "active", false)
    trace.set_value("world", "app_session", number)
    trace.set_value("world", "current_build", version())
    trace.set_value("world", "session_started_unix", int(Time.get_unix_time_from_system()))
    trace.set_value("world", "attempted_in_session", false)
    _save(trace)

static func begin_world() -> void:
    if not OS.has_feature("android") and OS.get_environment("FOH_TEST_MOBILE_STARTUP") != "1": return
    var trace := ConfigFile.new()
    trace.load(PATH)
    var attempt := int(trace.get_value("world", "attempt", 0)) + 1
    trace.set_value("world", "attempt", attempt)
    trace.set_value("world", "attempted_in_session", true)
    trace.set_value("world", "stage", "world requested")
    trace.set_value("world", "build", version())
    trace.set_value("world", "attempt_started_unix", int(Time.get_unix_time_from_system()))
    trace.set_value("world", "stage_unix", int(Time.get_unix_time_from_system()))
    trace.set_value("world", "runtime_seconds", 0)
    trace.set_value("world", "active", true)
    trace.set_value("telemetry", "elapsed_seconds", 0)
    trace.set_value("telemetry", "enemies", 0)
    trace.set_value("telemetry", "enemies_pending", 0)
    trace.set_value("telemetry", "memory_mib", 0)
    trace.set_value("telemetry", "last_event", "world requested")
    _save(trace)

static func mark(stage: String, runtime_seconds: int = -1) -> void:
    if not OS.has_feature("android") and OS.get_environment("FOH_TEST_MOBILE_STARTUP") != "1": return
    var trace := ConfigFile.new()
    trace.load(PATH)
    if str(trace.get_value("world", "stage", "")) == stage and runtime_seconds < 0: return
    trace.set_value("world", "stage", stage)
    trace.set_value("world", "build", version())
    trace.set_value("world", "stage_unix", int(Time.get_unix_time_from_system()))
    if runtime_seconds >= 0:
        trace.set_value("world", "runtime_seconds", runtime_seconds)
    _save(trace)

static func record_runtime(elapsed_seconds:int, enemies:int, enemies_pending:int, scenery_visible:int, cover_batches:int, diagnostic_mode:String) -> void:
    if not OS.has_feature("android") and OS.get_environment("FOH_TEST_MOBILE_STARTUP") != "1": return
    var trace:=ConfigFile.new()
    trace.load(PATH)
    trace.set_value("telemetry", "elapsed_seconds", elapsed_seconds)
    trace.set_value("telemetry", "enemies", enemies)
    trace.set_value("telemetry", "enemies_pending", enemies_pending)
    trace.set_value("telemetry", "scenery_visible", scenery_visible)
    trace.set_value("telemetry", "cover_batches", cover_batches)
    trace.set_value("telemetry", "diagnostic_mode", diagnostic_mode)
    # Godot's allocated static memory is not the full Android process RSS/GPU use.
    trace.set_value("telemetry", "memory_mib", roundi(OS.get_static_memory_usage()/1048576.0))
    _save(trace)

static func note_event(event:String) -> void:
    if not OS.has_feature("android") and OS.get_environment("FOH_TEST_MOBILE_STARTUP") != "1":return
    var trace:=ConfigFile.new()
    trace.load(PATH)
    trace.set_value("telemetry","last_event",event)
    trace.set_value("telemetry","event_unix",int(Time.get_unix_time_from_system()))
    _save(trace)

static func mark_clean_return() -> void:
    if not OS.has_feature("android") and OS.get_environment("FOH_TEST_MOBILE_STARTUP") != "1":return
    var trace:=ConfigFile.new()
    trace.load(PATH)
    trace.set_value("world", "active", false)
    trace.set_value("world", "clean_return_unix", int(Time.get_unix_time_from_system()))
    _save(trace)

static func summary() -> String:
    var trace := ConfigFile.new()
    if trace.load(PATH) != OK:
        return "No world attempt recorded. Installed build: " + version()
    var attempted := bool(trace.get_value("world", "attempted_in_session", false))
    var build := str(trace.get_value("world", "build", "unknown"))
    var current := version()
    var stage := str(trace.get_value("world", "stage", "not recorded"))
    var attempt := int(trace.get_value("world", "attempt", 0))
    var started := int(trace.get_value("world", "attempt_started_unix", 0))
    var stamp := Time.get_datetime_string_from_unix_time(started) if started > 0 else "unknown"
    var message := "Installed: %s | Recorded: %s | World attempt: #%d\nStarted: %s (UTC)\nLast stage: %s" % [current,build,attempt,stamp,stage]
    if not attempted:
        message += "\nNo world attempt recorded in this app session. Older status is retained for reference."
    elif stage == "ready" or stage.begins_with("gameplay "):
        message += "\nWorld loaded; this is not proof gameplay remained stable."
    var sample_second:=int(trace.get_value("telemetry","elapsed_seconds",-1))
    if sample_second>=0:
        message+="\nLast runtime sample: %ds | %s | enemies %d (+%d pending) | visible scenery %d | cover batches %d | engine memory %d MiB" % [
            sample_second,
            str(trace.get_value("telemetry","diagnostic_mode","Normal")),
            int(trace.get_value("telemetry","enemies",0)),
            int(trace.get_value("telemetry","enemies_pending",0)),
            int(trace.get_value("telemetry","scenery_visible",0)),
            int(trace.get_value("telemetry","cover_batches",0)),
            int(trace.get_value("telemetry","memory_mib",0))]
    var last_event:=str(trace.get_value("telemetry","last_event",""))
    if not last_event.is_empty():
        message+="\nLast engine event: "+last_event
    if not attempted and bool(trace.get_value("world","prior_exit_unconfirmed",false)):
        message+="\nPrevious world session ended without a recorded return to the menu. Android's actual exit reason is not available in this in-game report."
    if build != current:
        message += "\nWarning: recorded attempt belongs to a different build."
    return message
