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
    if build != current:
        message += "\nWarning: recorded attempt belongs to a different build."
    return message
