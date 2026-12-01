extends RefCounted
## Android-only temporary world isolation. Does not delete original content or saves.
const STORAGE := "user://world_diagnostic_mode.cfg"
const NORMAL := "Normal"
const NO_ENEMIES := "No Enemies"
const NO_GROUND_COVER := "No Ground Cover"
const NO_SCENERY := "No Scenery"
const SCENERY_ONLY := "Scenery Only"
const MINIMAL := "Minimal World"
const OPTIONS := [NORMAL,NO_ENEMIES,NO_GROUND_COVER,NO_SCENERY,SCENERY_ONLY,MINIMAL]

static func current() -> String:
	var cfg:=ConfigFile.new()
	if cfg.load(STORAGE)==OK:
		var chosen:=str(cfg.get_value("debug","mode",NORMAL))
		if chosen in OPTIONS:return chosen
	return NORMAL

static func set_mode(mode:String) -> bool:
	if mode not in OPTIONS:return false
	var cfg:=ConfigFile.new()
	cfg.set_value("debug","mode",mode)
	return cfg.save(STORAGE)==OK

static func skip_enemies(mode:String) -> bool:
	return mode in [NO_ENEMIES,SCENERY_ONLY,MINIMAL]

static func skip_cover(mode:String) -> bool:
	return mode in [NO_GROUND_COVER,SCENERY_ONLY,MINIMAL]

static func skip_scenery(mode:String) -> bool:
	return mode in [NO_SCENERY,MINIMAL]
