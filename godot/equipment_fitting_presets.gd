extends RefCounted
## Standalone local *preview snapshots*, not exported weapon-fit defaults.
## No rig/mesh/source animation file is modified or authored.
const LOCAL_FILE := "user://equipment_fitting_presets.cfg"
const MAX_NAME_LENGTH := 64
const MAX_PRESETS := 120

static func _read() -> Dictionary:
    var cfg := ConfigFile.new()
    if cfg.load(LOCAL_FILE) != OK:
        return {}
    var saved: Variant = cfg.get_value("presets", "items", {})
    return saved if saved is Dictionary else {}

static func names() -> Array[String]:
    var result: Array[String] = []
    for entry in _read().keys():
        result.append(str(entry))
    result.sort_custom(func(a: String, b: String): return a.naturalnocasecmp_to(b) < 0)
    return result

static func load_preset(name: String) -> Dictionary:
    var rows := _read()
    var item: Variant = rows.get(name, {})
    return item.duplicate(true) if item is Dictionary else {}

static func save_new(name: String, snapshot: Dictionary) -> String:
    var clean := name.strip_edges()
    if clean.is_empty() or clean.length() > MAX_NAME_LENGTH:
        return "Preset name must be 1–64 characters."
    var rows := _read()
    for existing in rows.keys():
        if str(existing).nocasecmp_to(clean) == 0:
            return "That preset name already exists. Use Update."
    if rows.size() >= MAX_PRESETS:
        return "Maximum 120 presets reached."
    rows[clean] = snapshot.duplicate(true)
    return _write(rows)

static func update_preset(name: String, snapshot: Dictionary) -> String:
    var rows := _read()
    if not rows.has(name):
        return "Select an existing preset first."
    rows[name] = snapshot.duplicate(true)
    return _write(rows)

static func delete_preset(name: String) -> String:
    var rows := _read()
    if not rows.has(name):
        return "Select a preset to delete."
    rows.erase(name)
    return _write(rows)

static func _write(rows: Dictionary) -> String:
    var cfg := ConfigFile.new()
    cfg.set_value("presets", "items", rows)
    var status := cfg.save(LOCAL_FILE)
    return "" if status == OK else "Could not write fitting presets (" + str(status) + ")."
