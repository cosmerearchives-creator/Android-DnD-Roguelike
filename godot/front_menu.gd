extends Control
var content: VBoxContainer
var font: Font = preload("res://hud_serif.ttf")
var chosen := 0
const WEAPON_ANIMATIONS := "res://assets/weapon_animations/animation_package.glb"
const WEARABLE = preload("res://player_equipment_visual.gd")
const MODELS = WEARABLE.MODELS
const NAMES = WEARABLE.NAMES
var profile := ConfigFile.new()
const WORLD_SCENE := "res://world.tscn"
const STORY=preload("res://story_progress.gd")
const STORY_SCENE=preload("res://story_cinematic.gd")
const BOOT_DIAGNOSTICS = preload("res://world_startup_diagnostics.gd")
const PHONE_QUALITY = preload("res://phone_quality.gd")
const DRAW_DISTANCE = preload("res://draw_distance_settings.gd")
const DIAG_MODE = preload("res://world_diagnostic_mode.gd")
const APPEARANCE = preload("res://character_appearance.gd")
var edited_appearance: Dictionary = {}
var world_prefetch_active := false
var awaiting_world := false
var menu_scroll: ScrollContainer
var preview_view: SubViewportContainer
var preview_model: Node3D
var preview_root: Node3D
var face_zoom := false
var preview_camera: Camera3D
var desktop_creator := false
var preview_base_scale := 1.0
var preview_bottom := 0.0
var mute_button:Button
var testing_branch_button:Button

func _refresh_mute_button(_ignored:bool=false)->void:
	if is_instance_valid(mute_button):
		mute_button.text="Volume: MUTED" if ForestLoading.is_muted() else "Volume: ON"
		mute_button.tooltip_text="Toggle all game audio on or off (saved across restarts)"

func _toggle_mute()->void:
	ForestLoading.toggle_mute()
	_refresh_mute_button()
func _ready():
	BOOT_DIAGNOSTICS.session_start()
	ForestLoading.play_menu_music()
	preload("res://platform_layout.gd").configure_window()
	custom_minimum_size = Vector2.ZERO
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	clip_contents = true
	# Minimal dark canvas shared with character selection and current HUD.
	var bg := ColorRect.new()
	bg.name = "MenuBackground"
	bg.color = Color("#0c1015")
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bg)
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var center := CenterContainer.new()
	center.name = "MenuControls"
	add_child(center)
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	center.custom_minimum_size = Vector2.ZERO
	center.mouse_filter = Control.MOUSE_FILTER_PASS
	# Both PC and Android main menus use the entire screen; the CenterContainer
	# places the compact scroll panel in the actual viewport center.
	var scroll := ScrollContainer.new()
	menu_scroll=scroll
	scroll.custom_minimum_size = Vector2(340, 460)
	scroll.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	center.add_child(scroll)
	content = VBoxContainer.new()
	content.custom_minimum_size.x = 328
	content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	content.add_theme_constant_override("separation",8)
	# Responsive geometry, not platform-specific sizes.
	resized.connect(_refresh_menu_geometry)
	call_deferred("_refresh_menu_geometry")
	scroll.add_child(content)
	var theme_ui := Theme.new()
	theme_ui.default_font = font
	theme_ui.default_font_size = 22
	content.theme = theme_ui
	profile.load("user://hero.cfg")
	# The slim Android/Windows installers contain only the starter UI. Do not
	# load world/creator assets until all verified downloadable packs are mounted.
	if FileAccess.file_exists("res://content-manifest.json"):
		var installer:=preload("res://asset_pack_installer.gd").new()
		installer.name="RequiredGameContent"
		add_child(installer)
		installer.setup(_content_ready)
	else:
		_content_ready()

func _content_ready() -> void:
	if is_instance_valid(testing_branch_button):testing_branch_button.disabled=false
	main_menu()
	# Keep the first menu lightweight. Forest resource prefetch remains
	# available when enter_world() is called from an approved gameplay flow.
	# Startup diagnostics are available in Settings > Dev Menu.
func _refresh_menu_geometry() -> void:
	if not is_instance_valid(menu_scroll): return
	var area:Vector2=size if size.x>0.0 and size.y>0.0 else get_viewport_rect().size
	var width:float=minf(340.0,maxf(246.0,area.x*0.38))
	var height:float=minf(460.0,maxf(205.0,area.y*0.74))
	menu_scroll.custom_minimum_size=Vector2(width,height)
	content.custom_minimum_size.x=width-12.0

func clear():
	if is_instance_valid(testing_branch_button):testing_branch_button.hide()
	_remove_preview()
	if menu_scroll != null:
		_refresh_menu_geometry()
		menu_scroll.scroll_vertical=0
	for child in content.get_children():
		content.remove_child(child)
		child.queue_free()
func heading(value: String, px: int):
	var l := Label.new()
	l.text = value
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.add_theme_font_size_override("font_size",px)
	l.add_theme_color_override("font_color",Color("#f3dfb8"))
	content.add_child(l)
func button(value: String, callback: Callable) -> Button:
	var b := Button.new()
	b.name = "Menu_" + value.replace(" ","_").replace(":","").replace("/","")
	b.text = value
	b.custom_minimum_size.y = 42
	b.add_theme_font_override("font",font)
	b.add_theme_font_size_override("font_size",18)
	var style := StyleBoxFlat.new()
	style.bg_color = Color("#12191de8")
	style.border_color = Color("#b7a072")
	style.set_border_width_all(1)
	style.set_corner_radius_all(3)
	style.content_margin_left=16
	style.content_margin_right=16
	b.add_theme_stylebox_override("normal",style)
	var hover:=style.duplicate() as StyleBoxFlat
	hover.bg_color=Color("#253039")
	hover.border_color=Color("#f1d18b")
	b.add_theme_stylebox_override("hover",hover)
	var pressed:=hover.duplicate() as StyleBoxFlat
	pressed.bg_color=Color("#343b3a")
	b.add_theme_stylebox_override("pressed",pressed)
	b.add_theme_color_override("font_color",Color("#f3dfb8"))
	content.add_child(b)
	b.pressed.connect(callback)
	return b

func _note(value:String) -> Label:
	var l:=Label.new()
	l.text=value
	l.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	l.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	l.add_theme_font_size_override("font_size",16)
	l.add_theme_color_override("font_color",Color("#b3ada2"))
	content.add_child(l)
	return l

func main_menu():
	clear()
	heading("THE AMNESIA DIMENSION",34)
	_note("MAIN MENU")
	if STORY.has_progress():button("Continue",_enter_hub)
	button("New Game",_new_game)
	button("Settings",settings)

func _new_game()->void:
	if not STORY.has_progress():
		_enter_character_select()
		return
	clear()
	heading("NEW GAME",34)
	_note("This starts from scratch: every character, level, item and story event begins again. Your settings stay. The current game is kept in a backup folder, but it can't be continued from this menu.")
	button("Start from scratch",_enter_character_select)
	button("Back",main_menu)

func _enter_character_select()->void:
	if ForestLoading.visible:return
	# A fresh run always starts on Day 1 at 8 AM and replays Vae's intro.
	if not STORY.reset_for_new_game():
		push_error("NEW_GAME: could not reset story and world time safely")
		_note("Could not start a fresh story. Existing progress was kept.")
		return
	if not STORY.flag("intro_seen"):
		var scene:CanvasLayer=STORY_SCENE.new()
		scene.configure(STORY.script_for("intro"),_finish_opening_story,true)
		get_tree().root.add_child(scene)
		return
	ForestLoading.transition_to_scene("res://origin_character_select.tscn","Loading character selection")

func _finish_opening_story()->void:
	if not STORY.mark("intro_seen"):
		push_error("STORY: could not persist first opening cinematic completion")
	ForestLoading.transition_to_scene("res://origin_character_select.tscn","Loading character selection")

func _enter_hub() -> void:
	if ForestLoading.visible: return
	ForestLoading.transition_to_scene("res://world_hub.tscn","Loading the hub")

func settings():
	clear()
	heading("SETTINGS",34)
	button("Dev Menu",dev_menu)
	button("Performance",performance_settings)
	mute_button=button("Volume: MUTED" if ForestLoading.is_muted() else "Volume: ON",_toggle_mute)
	button("Check for Updates",update_settings)
	_note(_version_label())
	button("Back",main_menu)

func _version_label() -> String:
	if FileAccess.file_exists("res://release-version.json"):
		var release:Variant=JSON.parse_string(FileAccess.get_file_as_string("res://release-version.json"))
		if release is Dictionary:
			return "Version " + str(release.get("versionName","unknown"))
	# Source launchers include version.properties one level above godot/.
	var project_root:=ProjectSettings.globalize_path("res://").trim_suffix("/").get_base_dir()
	var props:=project_root.path_join("version.properties")
	if FileAccess.file_exists(props):
		for line in FileAccess.get_file_as_string(props).split("\n"):
			if line.begins_with("versionName="):
				return "Version " + line.trim_prefix("versionName=").strip_edges() + " (local)"
	return "Local development build"

func update_settings():
	clear()
	heading("UPDATES",34)
	_note(_version_label())
	if OS.has_feature("android"):
		content.add_child(preload("res://release_updates.gd").new())
	elif OS.has_feature("windows") and OS.get_executable_path().get_file().to_lower()=="forests-of-hell-pc.exe":
		content.add_child(preload("res://pc_release_updates.gd").new())
	else:
		_note("Local source preview: the automatic updater works in installed releases.")
		button("View Official Releases",func(): OS.shell_open("https://github.com/cosmerearchives-creator/Android-DnD-Roguelike/releases"))
	button("Back to Settings",settings)

func performance_settings():
	clear()
	heading("PERFORMANCE",34)
	_note("Mobile graphics preset (Android)")
	var selector:=OptionButton.new()
	selector.name="PhoneQualityPreset"
	selector.custom_minimum_size.y=54
	for preset in PHONE_QUALITY.NAMES:
		selector.add_item(preset)
	selector.select(PHONE_QUALITY.NAMES.find(PHONE_QUALITY.current()))
	content.add_child(selector)
	var status:=_note("Applies on the next world load on Android. PC graphics are unchanged.")
	status.name="PhoneQualityStatus"
	selector.item_selected.connect(func(index:int):
		if PHONE_QUALITY.save(str(PHONE_QUALITY.NAMES[index])):
			status.text="Saved %s. Applies on next Android world load." % str(PHONE_QUALITY.NAMES[index])
		else:
			status.text="Could not save performance preference."
	)
	_note("3D Grass (Android and PC)")
	var grass_toggle:=CheckButton.new()
	grass_toggle.name="Grass3DToggle"
	grass_toggle.text="Enable 3D Grass"
	grass_toggle.button_pressed=PHONE_QUALITY.uses_3d_grass_tile()
	grass_toggle.custom_minimum_size.y=44
	content.add_child(grass_toggle)
	var grass_status:=_note("3D grass setting applies on the next world load.")
	grass_status.name="Grass3DStatus"
	# Only track a newly selected preset default if grass has not been
	# manually overridden by the user on this device.
	selector.item_selected.connect(func(_index:int)->void:
		if not preload("res://grass_preferences.gd").has_override():
			grass_toggle.set_pressed_no_signal(PHONE_QUALITY.uses_3d_grass_tile())
	)
	grass_toggle.toggled.connect(func(enabled:bool)->void:
		if preload("res://grass_preferences.gd").save_enabled(enabled):
			grass_status.text="3D grass %s. Saved for next world load." % ("enabled" if enabled else "disabled")
		else:
			grass_status.text="Unable to save 3D grass preference."
	)
	_note("Draw Distance (Android and PC)")
	var distance_slider:=HSlider.new()
	distance_slider.name="DrawDistanceSlider"
	distance_slider.min_value=DRAW_DISTANCE.MIN_M
	distance_slider.max_value=DRAW_DISTANCE.MAX_M
	distance_slider.step=5.0
	distance_slider.custom_minimum_size=Vector2(240,38)
	distance_slider.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	distance_slider.value=DRAW_DISTANCE.current_m()
	content.add_child(distance_slider)
	var distance_status:=_note("Draw distance: %d m. Applies on next world load." % DRAW_DISTANCE.current_m())
	distance_status.name="DrawDistanceStatus"
	distance_slider.value_changed.connect(func(value:float)->void:
		var meters:int=roundi(value)
		if DRAW_DISTANCE.save_m(meters):
			distance_status.text="Draw distance: %d m. Saved for next world load." % meters
		else:
			distance_status.text="Could not save draw distance."
	)
	_note("Longer distances can use more memory. Lower this if the phone slows or crashes.")
	_note("Eclipsed Wilds Terrain Loading Distance")
	var chunks:=preload("res://expedition_terrain_settings.gd")
	var chunk_selector:=OptionButton.new()
	chunk_selector.name="TerrainLoadingDistance"
	chunk_selector.custom_minimum_size.y=48
	for count in chunks.CHOICES:
		chunk_selector.add_item("%d terrain chunks" % count,int(count))
	chunk_selector.select(chunks.CHOICES.find(chunks.current_chunks()))
	content.add_child(chunk_selector)
	var chunk_status:=_note("Sets detailed terrain around the player; distant mountains remain visible. Changes apply live in Eclipsed Wilds.")
	chunk_selector.item_selected.connect(func(index:int)->void:
		var count:int=chunk_selector.get_item_id(index)
		chunk_status.text="Saved %d terrain chunks. Applies live in Eclipsed Wilds." % count if chunks.save_chunks(count) else "Could not save terrain setting."
	)
	_note("Performance Counter")
	var fps_option:=CheckButton.new()
	fps_option.name="ShowFPSCounter"
	fps_option.text="Show FPS Counter"
	fps_option.button_pressed=preload("res://fps_counter_settings.gd").enabled()
	fps_option.custom_minimum_size.y=44
	content.add_child(fps_option)
	fps_option.toggled.connect(func(value:bool)->void:preload("res://fps_counter_settings.gd").save_enabled(value))
	button("Back to Settings",settings)

func dev_menu():
	clear()
	heading("DEV MENU",34)
	_note("Development and testing tools")
	button("Weapon Fitting",func(): get_tree().change_scene_to_file("res://origin_weapon_fitting.tscn"))
	button("Astral Character Preview",func(): get_tree().change_scene_to_file("res://astral_character_preview.tscn"))
	button("World Diagnostics",dev_diagnostics)
	button("Back to Settings",settings)

func dev_diagnostics():
	clear()
	heading("WORLD DIAGNOSTICS",29)
	_note("Crash-isolation settings for the next world load")
	var selector:=OptionButton.new()
	selector.name="WorldDiagnosticMode"
	selector.custom_minimum_size.y=54
	for mode in DIAG_MODE.OPTIONS:
		selector.add_item(mode)
	selector.select(DIAG_MODE.OPTIONS.find(DIAG_MODE.current()))
	content.add_child(selector)
	selector.item_selected.connect(func(index:int):
		if not DIAG_MODE.set_mode(str(DIAG_MODE.OPTIONS[index])):
			push_warning("Could not save diagnostic mode")
	)
	_note(BOOT_DIAGNOSTICS.summary())
	button("Back to Dev Menu",dev_menu)

func enter_testing_branch_room()->void:
	if ForestLoading.visible:return
	BOOT_DIAGNOSTICS.begin_world()
	ForestLoading.begin()
	ForestLoading.report(0.12,"Preparing cleric combat testing room...")
	get_tree().change_scene_to_file("res://testing_branch_room.tscn")

func enter_combat_test_arena()->void:
	if not profile.has_section("hero"):
		creator()
		return
	if ForestLoading.visible:return
	BOOT_DIAGNOSTICS.begin_world()
	ForestLoading.begin()
	ForestLoading.report(0.12,"Preparing lightweight combat test arena...")
	get_tree().change_scene_to_file("res://combat_test_arena.tscn")

func creator():
	clear()
	# The approved workshop is a dedicated scene; keep the original
	# menu and its world prefetch behavior intact.
	_enter_character_select()

func _remove_preview() -> void:
	if is_instance_valid(preview_view):
		var layout:=preview_view.get_parent()
		if layout is HBoxContainer:
			layout.remove_child(menu_scroll)
			layout.get_parent().add_child(menu_scroll)
			layout.get_parent().remove_child(layout)
			layout.queue_free()
		else:
			preview_view.get_parent().remove_child(preview_view)
			preview_view.queue_free()
	preview_view=null
	preview_root=null
	preview_model=null
	preview_camera=null

func _set_axis_sliders(kind: String, value: Vector3) -> void:
	for row in content.get_children():
		if row is HBoxContainer:
			for item in row.get_children():
				if item is HSlider and str(item.get_meta("appearance_kind","")) == kind:
					item.value=value[int(item.get_meta("appearance_axis",0))]

func _create_preview() -> void:
	# Give the desktop creator independent columns, keeping every control usable.
	if menu_scroll == null:return
	menu_scroll.custom_minimum_size=Vector2(570,680)
	var center:Control=menu_scroll.get_parent()
	center.anchor_right=1.0
	# A CenterContainer owns child positions. Use a dedicated two-column
	# horizontal layout and let it place both controls and preview.
	var layout:=HBoxContainer.new()
	layout.name="CreatorColumns"
	layout.add_theme_constant_override("separation",32)
	layout.custom_minimum_size=Vector2(1050,680)
	center.remove_child(menu_scroll)
	center.add_child(layout)
	layout.add_child(menu_scroll)
	menu_scroll.size_flags_horizontal=Control.SIZE_FILL
	menu_scroll.size_flags_vertical=Control.SIZE_EXPAND_FILL
	preview_view=SubViewportContainer.new()
	preview_view.name="CreatorModelPreview"
	preview_view.custom_minimum_size=Vector2(420,640)
	preview_view.size=Vector2(420,640)
	preview_view.stretch=true
	preview_view.size_flags_vertical=Control.SIZE_SHRINK_CENTER
	preview_view.mouse_filter=Control.MOUSE_FILTER_STOP
	layout.add_child(preview_view)
	var viewport:=SubViewport.new()
	viewport.size=Vector2i(420,640)
	viewport.transparent_bg=true
	viewport.own_world_3d=true
	viewport.render_target_update_mode=SubViewport.UPDATE_ALWAYS
	preview_view.add_child(viewport)
	preview_root=Node3D.new()
	viewport.add_child(preview_root)
	var sun:=DirectionalLight3D.new()
	sun.rotation_degrees=Vector3(-35,30,0)
	sun.light_energy=1.75
	preview_root.add_child(sun)
	var fill:=DirectionalLight3D.new()
	fill.rotation_degrees=Vector3(-20,-130,0)
	fill.light_energy=0.75
	preview_root.add_child(fill)
	var env:=WorldEnvironment.new()
	env.environment=Environment.new()
	env.environment.background_mode=Environment.BG_COLOR
	env.environment.background_color=Color(0.025,0.07,0.075,1)
	env.environment.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color=Color(0.78,0.78,0.75)
	env.environment.ambient_light_energy=0.65
	preview_root.add_child(env)
	preview_camera=Camera3D.new()
	preview_camera.projection=Camera3D.PROJECTION_ORTHOGONAL
	preview_camera.size=2.2
	preview_camera.position=Vector3(0,1.0,4.5)
	preview_root.add_child(preview_camera)
	preview_camera.current=true
	preview_camera.look_at(Vector3(0,1.0,0))
	preview_view.gui_input.connect(func(event:InputEvent):
		if event is InputEventMouseButton and event.pressed:
			if event.button_index==MOUSE_BUTTON_WHEEL_UP: preview_camera.size=clampf(preview_camera.size*0.9,0.35,4.0)
			if event.button_index==MOUSE_BUTTON_WHEEL_DOWN: preview_camera.size=clampf(preview_camera.size/0.9,0.35,4.0)
		if event is InputEventMouseMotion:
			if Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT) and is_instance_valid(preview_model):
				preview_model.rotation.y += event.relative.x*0.012
			if Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT) or Input.is_mouse_button_pressed(MOUSE_BUTTON_MIDDLE):
				preview_camera.position.x-=event.relative.x*preview_camera.size/640.0
				preview_camera.position.y+=event.relative.y*preview_camera.size/640.0)
	_refresh_preview()

func _preview_bounds(node:Node3D, base:Transform3D) -> Vector2:
	var t:=base*node.transform
	var bottom:=INF
	var top:=-INF
	if node is MeshInstance3D and node.mesh!=null:
		var bounds:AABB=node.get_aabb()
		for i in range(8):
			var y:float=(t*bounds.get_endpoint(i)).y
			bottom=minf(bottom,y)
			top=maxf(top,y)
	for child in node.get_children():
		if child is Node3D:
			var sub:=_preview_bounds(child,t)
			bottom=minf(bottom,sub.x)
			top=maxf(top,sub.y)
	return Vector2(bottom,top)

func _refresh_preview() -> void:
	if not is_instance_valid(preview_root):return
	if is_instance_valid(preview_model):
		preview_root.remove_child(preview_model)
		preview_model.queue_free()
	var path:=WEARABLE.asset(MODELS[chosen])
	if not ResourceLoader.exists(path):return
	var packed:=load(path) as PackedScene
	if packed==null:return
	preview_model=packed.instantiate() as Node3D
	preview_root.add_child(preview_model)
	WEARABLE.apply(preview_model,false)
	var bounds:=_preview_bounds(preview_model,Transform3D.IDENTITY)
	if is_finite(bounds.x) and is_finite(bounds.y) and bounds.y>bounds.x:
		preview_base_scale=1.85/(bounds.y-bounds.x)
		preview_bottom=bounds.x
		_update_preview_scale()

	_update_appearance()

func _update_preview_scale() -> void:
	if not is_instance_valid(preview_model):return
	preview_model.scale=APPEARANCE.body_scale(edited_appearance)*preview_base_scale
	preview_model.position.y=-preview_bottom*preview_model.scale.y

func _update_appearance() -> void:
	if is_instance_valid(preview_model):
		APPEARANCE.apply(preview_model,edited_appearance)

func _frame_preview() -> void:
	if not is_instance_valid(preview_camera):return
	preview_camera.size=0.68 if face_zoom else 2.2
	preview_camera.position.y=1.66*float(edited_appearance.get("height_scale",1.0)) if face_zoom else 1.0
	if not face_zoom: preview_camera.size=2.2*maxf(1.0,float(edited_appearance.get("height_scale",1.0)))

func _begin_world_prefetch() -> void:
	if not is_inside_tree(): return
	ForestLoading.prefetch_assets()
	if not world_prefetch_active and DisplayServer.get_name() != "headless":
		world_prefetch_active = ResourceLoader.load_threaded_request(WORLD_SCENE, "PackedScene", true) == OK

func _process(_delta: float) -> void:
	if not awaiting_world: return
	var scene_progress: Array = []
	var scene_status := ResourceLoader.THREAD_LOAD_INVALID_RESOURCE
	if world_prefetch_active:
		scene_status = ResourceLoader.load_threaded_get_status(WORLD_SCENE, scene_progress)
	var scene_fraction := float(scene_progress[0]) if not scene_progress.is_empty() else (1.0 if scene_status == ResourceLoader.THREAD_LOAD_LOADED else 0.0)
	var scene_ready := scene_status != ResourceLoader.THREAD_LOAD_IN_PROGRESS
	var asset_fraction: float = ForestLoading.assets_progress(scene_ready)
	ForestLoading.report(0.5 * (0.65 * scene_fraction + 0.35 * asset_fraction),
		"Loading forest resources... %d%%" % int(100.0 * (0.65 * scene_fraction + 0.35 * asset_fraction)))
	if scene_status == ResourceLoader.THREAD_LOAD_FAILED or scene_status == ResourceLoader.THREAD_LOAD_INVALID_RESOURCE:
		world_prefetch_active = false
	if (scene_status == ResourceLoader.THREAD_LOAD_LOADED or not world_prefetch_active) and ForestLoading.all_assets_ready():
		awaiting_world = false
		call_deferred("_open_prepared_world")

func _open_prepared_world() -> void:
	# Draw the persistent overlay before creating the potentially heavy world.
	await get_tree().process_frame
	ForestLoading.report(0.5, "Creating the forest and preparing scenery...")
	if world_prefetch_active and ResourceLoader.load_threaded_get_status(WORLD_SCENE) == ResourceLoader.THREAD_LOAD_LOADED:
		var packed := ResourceLoader.load_threaded_get(WORLD_SCENE) as PackedScene
		if packed != null:
			get_tree().change_scene_to_packed(packed)
			return
	# Fallback when threading fails, keeping the loading overlay visible.
	get_tree().change_scene_to_file(WORLD_SCENE)

func enter_world():
	if awaiting_world or ForestLoading.visible: return
	BOOT_DIAGNOSTICS.begin_world()
	ForestLoading.begin()
	var data := APPEARANCE.settings()
	var gender := str(data.get("gender", "Female")).to_lower()
	var assets: Array[String] = ["res://assets/%s_topology_quad.glb" % gender, WEAPON_ANIMATIONS]
	var head := APPEARANCE.RACE_HEADS.textured_asset_for(data)
	if head != "":
		assets.append(head)
		assets.append("res://assets/appearance/heads/%s_quad_headless.res" % gender)
	var existing: Array[String] = []
	for asset in assets:
		if ResourceLoader.exists(asset): existing.append(asset)
	ForestLoading.prefetch_entry(existing)
	if not world_prefetch_active:
		_begin_world_prefetch()
	awaiting_world = true

