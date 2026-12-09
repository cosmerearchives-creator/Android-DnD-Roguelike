extends Control
## PC-only, user-directed 1600x900 pause menu. Retains old mobile panel.
## Standard Godot controls, bevels and existing serif; no source art import.
signal resume_requested
signal speed_requested(rate:int)
signal settings_requested
signal advanced_requested
signal hub_requested
signal main_menu_requested

const FRAME=preload("res://pc_pause_frame.gd")
const FONT=preload("res://hud_serif.ttf")
const TERRAIN_OPTIONS=preload("res://expedition_terrain_settings.gd")
const FPS_OPTIONS=preload("res://fps_counter_settings.gd")
const INK=Color("#f8ecd0")
const GOLD=Color("#f0d7a1")
const DIM=Color("#bc9e67")
const REFERENCE:=Vector2(1600,900)
var current_speed:int=1
var hub_enabled:bool=false
var _canvas:Control
var _speed_buttons:Dictionary={}
var _screens:Dictionary={}
var _main_buttons:Array[Button]=[]
var _main_view_nodes:Array[Control]=[]
var _mute_button:Button
var _terrain_options:OptionButton
var _fps_option:CheckButton
var _expedition_game:Node3D

func _init()->void:
	name="PCPauseMenu"
	process_mode=Node.PROCESS_MODE_ALWAYS
	mouse_filter=Control.MOUSE_FILTER_STOP
	# Mimics the original menu_panel property used by world.gd and tests.
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	visible=false

func _ready()->void:
	var veil:=ColorRect.new()
	veil.name="OpaqueBackground"
	veil.color=Color.BLACK
	veil.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	veil.mouse_filter=Control.MOUSE_FILTER_STOP
	add_child(veil)
	_canvas=Control.new()
	_canvas.name="Reference1600x900"
	_canvas.size=REFERENCE
	_canvas.mouse_filter=Control.MOUSE_FILTER_PASS
	add_child(_canvas)
	_build()
	get_viewport().size_changed.connect(_fit)
	_fit()
	set_speed(current_speed)

func _fit()->void:
	if not is_instance_valid(_canvas):return
	var space:Vector2=get_viewport().get_visible_rect().size
	var s:float=minf(1.0,minf(space.x/REFERENCE.x,space.y/REFERENCE.y))
	_canvas.scale=Vector2.ONE*s
	_canvas.position=(space-_canvas.size*s)*0.5

func _frame(parent:Control,name:String,rect:Rect2,active:bool=false)->Control:
	var frame:Control=FRAME.new()
	frame.name=name
	frame.position=rect.position
	frame.size=rect.size
	frame.cut=15.0
	frame.edge=GOLD
	frame.fill=Color("#050403")
	frame.active=active
	frame.mouse_filter=Control.MOUSE_FILTER_IGNORE
	parent.add_child(frame)
	return frame

func _rule(parent:Control,pos:Vector2,size:Vector2)->void:
	var rule:=ColorRect.new()
	rule.position=pos
	rule.size=size
	rule.color=GOLD
	rule.mouse_filter=Control.MOUSE_FILTER_IGNORE
	parent.add_child(rule)

func _label(parent:Control,name:String,caption:String,rect:Rect2,pixels:int=42,color:Color=INK)->Label:
	var label:=Label.new()
	label.name=name
	label.text=caption
	label.position=rect.position
	label.size=rect.size
	label.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
	label.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	label.mouse_filter=Control.MOUSE_FILTER_IGNORE
	label.add_theme_font_override("font",FONT)
	label.add_theme_font_size_override("font_size",pixels)
	label.add_theme_color_override("font_color",color)
	parent.add_child(label)
	return label

func _button(parent:Control,name:String,caption:String,rect:Rect2,callback:Callable,active:bool=false)->Button:
	var frame:Control=_frame(parent,name+"Frame",rect,active)
	var button:=Button.new()
	button.name=name
	button.position=rect.position
	button.size=rect.size
	button.text=caption
	button.mouse_default_cursor_shape=Control.CURSOR_POINTING_HAND
	button.focus_mode=Control.FOCUS_NONE
	button.add_theme_font_override("font",FONT)
	button.add_theme_font_size_override("font_size",42 if rect.size.y>72 else 38)
	button.add_theme_color_override("font_color",INK)
	button.add_theme_color_override("font_hover_color",Color.WHITE)
	button.add_theme_color_override("font_disabled_color",Color("#93836c"))
	var style:=StyleBoxEmpty.new()
	for state in ["normal","hover","pressed","disabled","focus"]:
		button.add_theme_stylebox_override(state,style)
	button.pressed.connect(callback)
	button.mouse_entered.connect(func():
		if button.disabled:return
		frame.edge=Color("#fff5d3")
		frame.active=true
		frame.queue_redraw())
	button.mouse_exited.connect(func():
		frame.edge=GOLD
		frame.active=(current_speed==int(name.trim_prefix("Speed"))) if name.begins_with("Speed") else active
		frame.queue_redraw())
	parent.add_child(button)
	return button

func attach_expedition(game:Node3D)->void:
	_expedition_game=game
	if not is_instance_valid(_terrain_options):return
	_terrain_options.visible=game.procedural_expedition_mode
	_fps_option.visible=game.procedural_expedition_mode or game.hub_mode
	if game.procedural_expedition_mode:_refresh_graphics_options()

func _refresh_graphics_options()->void:
	if is_instance_valid(_terrain_options):
		_terrain_options.select(TERRAIN_OPTIONS.CHOICES.find(TERRAIN_OPTIONS.current_chunks()))
	if is_instance_valid(_fps_option):
		_fps_option.set_pressed_no_signal(FPS_OPTIONS.enabled())

func _build()->void:
	# User-supplied mockup: 1600x900, gold title and long horizontal rules.
	_rule(_canvas,Vector2(89,116),Vector2(505,3))
	_rule(_canvas,Vector2(945,116),Vector2(503,3))
	_frame(_canvas,"PausedHeader",Rect2(610,76,315,84))
	_label(_canvas,"PausedHeading","Paused",Rect2(621,78,295,78),64)
	_main_buttons.append(_button(_canvas,"Resume","Resume",Rect2(346,231,841,85),
		func():resume_requested.emit(),true))
	var speed_frame:Control=_frame(_canvas,"SpeedPanel",Rect2(345,346,846,181))
	_rule(_canvas,Vector2(371,383),Vector2(244,2))
	_rule(_canvas,Vector2(926,383),Vector2(238,2))
	_label(_canvas,"SpeedHeading","Game Speed",Rect2(628,348,294,62),42)
	for n in [1,2,3]:
		var x:float=402.0+float(n-1)*268.0
		var button:=_button(_canvas,"Speed%d"%n,"%d×"%n,Rect2(x,422,229,79),
			func():speed_requested.emit(n),n==current_speed)
		_speed_buttons[n]=button
	_main_buttons.append(_button(_canvas,"Settings","Settings",Rect2(346,562,844,87),
		func():settings_requested.emit()))
	var hub:Button=_button(_canvas,"ReturnToHub","Return To Hub",Rect2(346,678,844,86),
		func():hub_requested.emit())
	hub.disabled=not hub_enabled
	hub.tooltip_text="Hub destination isn't implemented in this branch yet."
	_main_buttons.append(hub)
	_main_buttons.append(_button(_canvas,"ReturnToMainMenu","Return To Main Menu",
		Rect2(346,795,844,88),func():main_menu_requested.emit()))
	# Preserve the title and horizontal rules while Settings is open.
	for child in _canvas.get_children():
		if child is Control and child.name not in ["PausedHeader","PausedHeading"]:
			if child is ColorRect and child.position.y<180.0:continue
			_main_view_nodes.append(child)
	# Settings is a separate view, not another copy of the existing pause
	# controls. Existing settings / updater remain accessible on main menu.
	var settings:Control=Control.new()
	settings.name="PauseSettings"
	settings.position=Vector2(346,231)
	settings.size=Vector2(844,650)
	settings.visible=false
	_canvas.add_child(settings)
	_frame(settings,"SettingsFrame",Rect2(0,0,844,590))
	_label(settings,"SettingsTitle","Settings",Rect2(0,12,844,75),46)
	_label(settings,"SettingsDescription","Game audio",
		Rect2(30,112,784,70),31)
	_mute_button=_button(settings,"ToggleAudio","Audio: On",Rect2(144,195,556,82),
		func():
			ForestLoading.toggle_mute()
			_refresh_audio_button())
	_button(settings,"AdvancedOptions","Advanced: Rest, Wait & World Options",Rect2(104,300,636,76),
		func():advanced_requested.emit())
	_label(settings,"SettingsHelp","Eclipsed Wilds graphics controls apply immediately.",
		Rect2(30,364,784,35),21)
	_terrain_options=OptionButton.new()
	_terrain_options.name="PauseTerrainLoadingDistance"
	_terrain_options.position=Vector2(202,408)
	_terrain_options.size=Vector2(440,49)
	for count in TERRAIN_OPTIONS.CHOICES:
		_terrain_options.add_item("Terrain: %d chunks" % count,int(count))
	_terrain_options.item_selected.connect(func(index:int)->void:
		if is_instance_valid(_expedition_game) and is_instance_valid(_expedition_game.procedural_expedition):
			_expedition_game.procedural_expedition.set_terrain_chunks(_terrain_options.get_item_id(index)))
	settings.add_child(_terrain_options)
	_fps_option=CheckButton.new()
	_fps_option.name="PauseShowFPS"
	_fps_option.text="Show FPS Counter"
	_fps_option.position=Vector2(255,463)
	_fps_option.size=Vector2(350,42)
	_fps_option.toggled.connect(func(value:bool)->void:
		if FPS_OPTIONS.save_enabled(value) and is_instance_valid(_expedition_game):
			if is_instance_valid(_expedition_game.expedition_controller):
				_expedition_game.expedition_controller.sync_fps_visibility())
	settings.add_child(_fps_option)
	_button(settings,"LitePerformanceDiagnostics","Performance Diagnostics",Rect2(140,510,560,60),
		func():
			if is_instance_valid(_expedition_game) and is_instance_valid(_expedition_game.performance_diagnostics):
				_expedition_game.performance_diagnostics.open_panel())
	_button(settings,"BackToPause","Back",Rect2(150,579,544,58),func():_set_settings_visible(false))
	_refresh_audio_button()
	_screens["settings"]=settings

func _refresh_audio_button()->void:
	if is_instance_valid(_mute_button):
		_mute_button.text="Audio: Muted" if ForestLoading.is_muted() else "Audio: On"

func set_speed(speed:int)->void:
	current_speed=clampi(speed,1,3)
	for rate in _speed_buttons:
		var button:Button=_speed_buttons[rate]
		var frame:Control=_canvas.get_node_or_null("Speed%dFrame"%rate)
		if is_instance_valid(frame):
			frame.active=rate==current_speed
			frame.queue_redraw()

func _set_settings_visible(open:bool)->void:
	_screens["settings"].visible=open
	for node in _main_view_nodes:node.visible=not open
	if open:
		_refresh_audio_button()
		_refresh_graphics_options()

func open_pause()->void:
	_set_settings_visible(false)
	show()

func close_pause()->void:
	_set_settings_visible(false)
	hide()

func open_settings()->void:
	_set_settings_visible(true)

func _input(event:InputEvent)->void:
	if not visible or not event is InputEventKey or not event.pressed or event.echo:return
	if event.keycode==KEY_ESCAPE:
		# The game-world script is paused, so Esc must be handled by this
		# always-processing overlay rather than relying on world._unhandled_key.
		get_viewport().set_input_as_handled()
		if _screens["settings"].visible:_set_settings_visible(false)
		else:resume_requested.emit()
