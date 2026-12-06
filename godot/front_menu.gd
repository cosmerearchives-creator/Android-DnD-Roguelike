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
const BOOT_DIAGNOSTICS = preload("res://world_startup_diagnostics.gd")
const PHONE_QUALITY = preload("res://phone_quality.gd")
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
		mute_button.text="Sound: MUTED" if ForestLoading.is_muted() else "Sound: ON"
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
	mute_button=Button.new()
	mute_button.name="MainMenuMute"
	mute_button.position=Vector2(18,18)
	mute_button.custom_minimum_size=Vector2(170,54)
	mute_button.size=Vector2(170,54)
	mute_button.add_theme_font_override("font",font)
	mute_button.add_theme_font_size_override("font_size",19)
	mute_button.pressed.connect(_toggle_mute)
	add_child(mute_button)
	ForestLoading.mute_changed.connect(_refresh_mute_button)
	_refresh_mute_button()
	var bg := TextureRect.new()
	bg.texture = preload("res://menu_landscape.png")
	bg.name = "MenuBackground"
	bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	bg.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bg)
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bg.custom_minimum_size = Vector2.ZERO
	var center := CenterContainer.new()
	center.name = "MenuControls"
	add_child(center)
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	center.custom_minimum_size = Vector2.ZERO
	center.mouse_filter = Control.MOUSE_FILTER_PASS
	# Keep this clickable above the full-screen menu container and backdrop.
	move_child(mute_button,get_child_count()-1)
	mute_button.z_index=5
	# Standalone PC testing access, deliberately outside the central menu list.
	if not PHONE_QUALITY.is_phone():
		testing_branch_button=Button.new()
		testing_branch_button.name="TestingBranchRoom"
		testing_branch_button.text="Testing Branch Room"
		testing_branch_button.anchor_left=1.0
		testing_branch_button.anchor_right=1.0
		testing_branch_button.offset_left=-256.0
		testing_branch_button.offset_right=-18.0
		testing_branch_button.offset_top=18.0
		testing_branch_button.offset_bottom=69.0
		testing_branch_button.add_theme_font_override("font",font)
		testing_branch_button.add_theme_font_size_override("font_size",19)
		testing_branch_button.z_index=6
		testing_branch_button.disabled=true
		testing_branch_button.pressed.connect(enter_testing_branch_room)
		add_child(testing_branch_button)
	# Both PC and Android main menus use the entire screen; the CenterContainer
	# places the compact scroll panel in the actual viewport center.
	var scroll := ScrollContainer.new()
	menu_scroll=scroll
	scroll.custom_minimum_size = Vector2(350, 500)
	scroll.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	center.add_child(scroll)
	content = VBoxContainer.new()
	content.custom_minimum_size.x = 340
	content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	content.add_theme_constant_override("separation",7)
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
	# If Android stopped before the forest was ready, surface the last
	# persisted startup checkpoint so a screenshot can identify the stage.
	# This is diagnostic only; it never deletes settings or cached content.
	if OS.has_feature("android"):
		var startup:=ConfigFile.new()
		if startup.load("user://world_startup_diagnostics.cfg")==OK:
			var stage:=str(startup.get_value("world","stage",""))
			if not stage.is_empty() and stage!="ready":
				var note:=Label.new()
				note.text="Previous world load reached: "+stage
				note.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
				note.add_theme_color_override("font_color",Color("#ffd3a0"))
				content.add_child(note)
				content.move_child(note,0)
	if DisplayServer.get_name() != "headless":
		# On phones do not preload high-resolution forest resources behind the
		# menu while the user may choose the lightweight combat test arena.
		# Normal forest entry still performs its usual prefetch under loading UI.
		if not PHONE_QUALITY.is_phone():call_deferred("_begin_world_prefetch")
func _refresh_menu_geometry() -> void:
	if not is_instance_valid(menu_scroll):return
	var area:Vector2=size if size.x>0.0 and size.y>0.0 else get_viewport_rect().size
	# Preserve the compact approved proportions at all landscape resolutions.
	var width:float=minf(350.0,maxf(250.0,area.x*0.46))
	var height:float=minf(500.0,maxf(250.0,area.y*0.83))
	menu_scroll.custom_minimum_size=Vector2(width,height)
	content.custom_minimum_size.x=width-10.0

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
func button(value: String, callback: Callable):
	var b := Button.new()
	b.text = value
	b.custom_minimum_size.y = 48
	var style := StyleBoxFlat.new()
	style.bg_color = Color("#182124e0")
	style.border_color = Color("#cfb576")
	style.set_border_width_all(2)
	style.set_corner_radius_all(12)
	b.add_theme_stylebox_override("normal",style)
	b.add_theme_color_override("font_color",Color("#f3dfb8"))
	content.add_child(b)
	b.pressed.connect(callback)
func main_menu():
	clear()
	if is_instance_valid(testing_branch_button):testing_branch_button.show()
	# The panel itself stays compact, but its parent spans the full screen.
	menu_scroll.get_parent().set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_refresh_menu_geometry()
	heading("FORESTS OF HELL",34)
	heading("An adventure awaits",18)
	if profile.has_section("hero"):
		button("Continue",enter_world)
	button("New Game",func():get_tree().change_scene_to_file("res://origin_character_select.tscn"))
	button("Classic Character Creator",creator)
	button("Mobile Combat Test Arena",enter_combat_test_arena)
	button("Bestiary",func(): get_tree().change_scene_to_file("res://bestiary.tscn"))
	button("Animation Lab",func(): get_tree().change_scene_to_file("res://humanoid_animation_lab.tscn"))
	button("Equipment Fitting Room",func(): get_tree().change_scene_to_file("res://equipment_fitting_room.tscn"))
	button("Alignment Profiles: Export / Import",func(): get_tree().change_scene_to_file("res://alignment_transfer_screen.tscn"))
	button("Quadruped Animation Lab",func(): get_tree().change_scene_to_file("res://quadruped_animation_lab.tscn"))
	button("Settings & Updates",settings)
func settings():
	clear()
	heading("Settings",44)
	if PHONE_QUALITY.is_phone():
		var graphics_label:=Label.new()
		graphics_label.name="PhoneQualityLabel"
		graphics_label.text="Phone graphics quality"
		graphics_label.add_theme_font_size_override("font_size",26)
		content.add_child(graphics_label)
		var selector:=OptionButton.new()
		selector.name="PhoneQualityPreset"
		selector.custom_minimum_size.y=74
		for preset in PHONE_QUALITY.NAMES:
			selector.add_item(preset)
		selector.select(PHONE_QUALITY.NAMES.find(PHONE_QUALITY.current()))
		content.add_child(selector)
		var help:=Label.new()
		help.name="PhoneQualityHelp"
		help.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
		help.text="Ultra Performance: ~15% lower detail and range than Super. Super Performance: very low detail. Performance: low. Balanced: medium. Quality: full. The forest reloads to apply changes; HUD remains sharp."
		help.add_theme_font_size_override("font_size",20)
		content.add_child(help)
		var status:=Label.new()
		status.name="PhoneQualityStatus"
		status.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
		status.add_theme_font_size_override("font_size",20)
		content.add_child(status)
		selector.item_selected.connect(func(index:int):
			if PHONE_QUALITY.save(str(PHONE_QUALITY.NAMES[index])):
				status.text="Saved %s. Open the forest to apply." % str(PHONE_QUALITY.NAMES[index])
			else:
				status.text="Could not save graphics preference."
		)
	if not OS.has_feature("mobile") and not OS.has_feature("web"):
		content.add_child(preload("res://pc_release_updates.gd").new())
	else:
		content.add_child(preload("res://release_updates.gd").new())
	if PHONE_QUALITY.is_phone():
		var debug_label:=Label.new()
		debug_label.text="Crash isolation (temporary)"
		debug_label.add_theme_font_size_override("font_size",24)
		content.add_child(debug_label)
		var debug_choice:=OptionButton.new()
		debug_choice.name="WorldDiagnosticMode"
		debug_choice.custom_minimum_size.y=74
		for mode in DIAG_MODE.OPTIONS:
			debug_choice.add_item(mode)
		debug_choice.select(DIAG_MODE.OPTIONS.find(DIAG_MODE.current()))
		content.add_child(debug_choice)
		var debug_hint:=Label.new()
		debug_hint.name="WorldDiagnosticHint"
		debug_hint.text="Mobile crash test: No Scenery keeps enemies and ground cover; Scenery Only keeps trees, tavern and campfire without enemies or cover. Minimal World removes all three. Normal restores everything. Only affects the next world load."
		debug_hint.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
		debug_hint.add_theme_font_size_override("font_size",18)
		content.add_child(debug_hint)
		debug_choice.item_selected.connect(func(index:int):
			if not DIAG_MODE.set_mode(str(DIAG_MODE.OPTIONS[index])):
				push_warning("Could not save diagnostic mode")
		)
		var status := Label.new()
		status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		status.add_theme_color_override("font_color",Color("#ffd3a0"))
		status.text = BOOT_DIAGNOSTICS.summary()
		content.add_child(status)
	button("Back",main_menu)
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
	get_tree().change_scene_to_file("res://creator_workshop.tscn")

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

