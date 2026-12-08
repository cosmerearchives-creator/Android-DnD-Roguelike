extends RefCounted
## Saved per-device world draw distance. Rendering and heavy-group residency
## remain separate budgets: a larger view does not uncap Android memory.
const STORAGE := "user://draw_distance.cfg"
const MIN_M := 20
const MAX_M := 100
const PHONE_DEFAULT_M := 40
const PC_DEFAULT_M := 90

static func is_mobile() -> bool:
    return OS.has_feature("android") or OS.get_environment("FOH_TEST_MOBILE_STARTUP")=="1"

static func default_m() -> int:
    if not is_mobile():return PC_DEFAULT_M
    # Use the preset's memory intent until this device explicitly saves
    # a draw distance. A manual slider value then takes precedence.
    var preset:=preload("res://phone_quality.gd").current()
    match preset:
        "Ultra Performance":return 20
        "Super Performance":return 25
        "Balanced":return 50
        "Quality":return 65
        _:return PHONE_DEFAULT_M

static func current_m() -> int:
    var cfg:=ConfigFile.new()
    if cfg.load(STORAGE)!=OK:return default_m()
    return clampi(int(cfg.get_value("graphics","distance_m",default_m())),MIN_M,MAX_M)

static func save_m(distance:int)->bool:
    if distance<MIN_M or distance>MAX_M:return false
    var cfg:=ConfigFile.new()
    if cfg.load(STORAGE)!=OK:cfg=ConfigFile.new()
    cfg.set_value("graphics","distance_m",distance)
    return cfg.save(STORAGE)==OK

static func camera_far(distance:float)->float:
    return clampf(distance+8.0,float(MIN_M+8),float(MAX_M+8))

static func hub_load_radius(distance:float)->float:
    # Preload within 8m beyond the requested visible distance. Avoid
    # the original hard 19m cut-off that made buildings appear near the player.
    return maxf(19.0,distance+8.0)

static func hub_unload_radius(distance:float)->float:
    return hub_load_radius(distance)+10.0

static func hub_max_groups(distance:float)->int:
    # Original high-resolution cow/blacksmith meshes have large RAM costs.
    # The higher settings explicitly opt in to greater simultaneous residency.
    return 1 if distance<50.0 else 2 if distance<90.0 else 3

static func forest_active_chunk_radius(distance:float,phone:bool)->int:
    # Each ring adds many meshes/colliders. At 100m the phone still gets no
    # more than a 5x5 active grid; player can lower the slider to one chunk.
    if phone:return 0 if distance<35.0 else 1 if distance<80.0 else 2
    return 1 if distance<40.0 else 2 if distance<85.0 else 3
