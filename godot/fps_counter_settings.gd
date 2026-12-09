extends RefCounted
## Saved per-device visibility preference for a lightweight FPS readout.
const STORAGE:="user://fps_counter.cfg"

static func enabled()->bool:
    var cfg:=ConfigFile.new()
    if cfg.load(STORAGE)!=OK:return false
    return bool(cfg.get_value("graphics","show_fps",false))

static func save_enabled(value:bool)->bool:
    var cfg:=ConfigFile.new()
    if cfg.load(STORAGE)!=OK:cfg=ConfigFile.new()
    cfg.set_value("graphics","show_fps",value)
    return cfg.save(STORAGE)==OK
