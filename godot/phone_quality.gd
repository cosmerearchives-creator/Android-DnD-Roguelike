extends RefCounted
## Runtime mobile-only display budgets. Original meshes/textures remain untouched.
const STORAGE := "user://phone_quality.cfg"
const PERFORMANCE := "Performance"
const BALANCED := "Balanced"
const QUALITY := "Quality"
const NAMES := [PERFORMANCE,BALANCED,QUALITY]
const VALUES := {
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

static func apply_viewport(viewport:Viewport) -> void:
	if not is_phone() or not is_instance_valid(viewport):return
	# Scales only the 3D framebuffer; Control/CanvasLayer UI stays full-res.
	viewport.scaling_3d_mode=Viewport.SCALING_3D_MODE_BILINEAR
	viewport.scaling_3d_scale=float(values().render_scale)
