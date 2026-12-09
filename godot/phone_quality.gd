extends RefCounted
## Runtime mobile-only display budgets. Original meshes/textures remain untouched.
const STORAGE := "user://phone_quality.cfg"
const ULTRA_PERFORMANCE := "Ultra Performance"
const SUPER_PERFORMANCE := "Super Performance"
const PERFORMANCE := "Performance"
const BALANCED := "Balanced"
const QUALITY := "Quality"
const NAMES := [ULTRA_PERFORMANCE,SUPER_PERFORMANCE,PERFORMANCE,BALANCED,QUALITY]
const VALUES := {
	"Ultra Performance":{"render_scale":0.425,"scenery_m":10.2,"camera_far":19.55,"ground_cover_density":0.119,"target_fps":30,"enemy_visual_m":11.05,"corpse_limit":2,"enemy_anim_fps":10.0},
	"Super Performance":{"render_scale":0.50,"scenery_m":12.0,"camera_far":23.0,"ground_cover_density":0.14,"target_fps":30,"enemy_visual_m":13.0,"corpse_limit":2,"enemy_anim_fps":12.0},
	"Performance":{"render_scale":0.70,"scenery_m":19.0,"camera_far":30.0,"ground_cover_density":0.38,"target_fps":30,"enemy_visual_m":16.0,"corpse_limit":3},
	"Balanced":{"render_scale":0.85,"scenery_m":27.0,"camera_far":42.0,"ground_cover_density":0.70,"target_fps":30,"enemy_visual_m":19.0,"corpse_limit":4},
	"Quality":{"render_scale":1.0,"scenery_m":36.0,"camera_far":52.0,"ground_cover_density":1.0,"target_fps":60,"enemy_visual_m":26.0,"corpse_limit":6}
}

static func is_phone() -> bool:
	return OS.has_feature("android") or OS.get_environment("FOH_TEST_MOBILE_STARTUP")=="1"

static func current() -> String:
	var settings:=ConfigFile.new()
	if settings.load(STORAGE)==OK:
		var chosen:=str(settings.get_value("graphics","preset",PERFORMANCE))
		if chosen in NAMES:return chosen
	return PERFORMANCE

static func save(name:String) -> bool:
	if name not in NAMES:return false
	var settings:=ConfigFile.new()
	settings.set_value("graphics","preset",name)
	return settings.save(STORAGE)==OK

static func values(name:String="") -> Dictionary:
	var chosen:=current() if name.is_empty() else name
	return VALUES.get(chosen,VALUES[PERFORMANCE]).duplicate()

static func uses_3d_grass_tile(preset:String="") -> bool:
	# Manual setting has priority over every mobile preset, including Ultra.
	# Without an override, Performance/Balanced/Quality default to ON.
	var cfg:=ConfigFile.new()
	if cfg.load("user://grass_3d.cfg")==OK and cfg.has_section_key("graphics","grass_3d"):
		return bool(cfg.get_value("graphics","grass_3d",true))
	if not is_phone():return true
	var chosen:=current() if preset.is_empty() else preset
	return chosen in [PERFORMANCE,BALANCED,QUALITY]

static func apply_viewport(viewport:Viewport) -> void:
	if not is_phone() or not is_instance_valid(viewport):return
	# Scales only the 3D framebuffer; Control/CanvasLayer UI stays full-res.
	viewport.scaling_3d_mode=Viewport.SCALING_3D_MODE_BILINEAR
	viewport.scaling_3d_scale=float(values().render_scale)
