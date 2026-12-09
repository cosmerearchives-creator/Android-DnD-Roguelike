extends RefCounted
## Explicit, device-local 3D grass preference; preset only supplies first-run default.
const STORAGE:="user://grass_3d.cfg"
const QUALITY=preload("res://phone_quality.gd")

static func current()->bool:
    return QUALITY.uses_3d_grass_tile()

static func has_override()->bool:
    var cfg:=ConfigFile.new()
    return cfg.load(STORAGE)==OK and cfg.has_section_key("graphics","grass_3d")

static func save_enabled(value:bool)->bool:
    var cfg:=ConfigFile.new()
    if cfg.load(STORAGE)!=OK:cfg=ConfigFile.new()
    cfg.set_value("graphics","grass_3d",value)
    return cfg.save(STORAGE)==OK
