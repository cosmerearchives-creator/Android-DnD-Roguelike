extends Control
## Phone quick switch: tap the action icon above the health bar, tap an action,
## done. Large named tiles, attacks first. Selecting never spends anything.
signal picked(id:String)
signal closed

const FONT=preload("res://hud_serif.ttf")
const SPELL_ART=preload("res://spell_icon_registry.gd")
const ACTION_ART=preload("res://action_icon_registry.gd")
const GOLD=Color("#c8a57f")
const TEXT=Color("#f5e7d4")
const COLUMNS:=4
var actions:Array=[]
var chosen:String=""
var tiles:Dictionary={}

func configure(available:Array,active:String)->void:
	actions=available
	chosen=active

static func is_attack(record:Dictionary)->bool:
	var kind:=str(record.get("kind",""))
	return kind=="weapon" or (kind=="spell" and (str(record.get("target",""))=="enemy" or bool(record.get("area",false))))

func _ready()->void:
	name="QuickActionPicker"
	process_mode=Node.PROCESS_MODE_ALWAYS
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	# Tapping outside the panel closes it.
	var backdrop:=Button.new()
	backdrop.name="QuickActionBackdrop"
	backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var shade:=StyleBoxFlat.new()
	shade.bg_color=Color(0,0,0,0.6)
	for state in ["normal","hover","pressed","focus"]:backdrop.add_theme_stylebox_override(state,shade)
	backdrop.pressed.connect(func():closed.emit())
	add_child(backdrop)
	var view:=get_viewport_rect().size
	var panel:=PanelContainer.new()
	panel.name="QuickActionPanel"
	panel.size=Vector2(minf(view.x-48.0,900.0),view.y-48.0)
	panel.position=(view-panel.size)*0.5
	panel.add_theme_stylebox_override("panel",_style(Color("#070606"),12))
	add_child(panel)
	var body:=VBoxContainer.new()
	body.add_theme_constant_override("separation",8)
	panel.add_child(body)
	var header:=HBoxContainer.new()
	body.add_child(header)
	var title:=_label("Choose your action",26)
	title.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	header.add_child(title)
	var close:=Button.new()
	close.name="CloseQuickActions"
	close.text="×"
	close.custom_minimum_size=Vector2(72,52)
	close.add_theme_font_size_override("font_size",32)
	close.add_theme_stylebox_override("normal",_style(Color("#171210"),4))
	close.pressed.connect(func():closed.emit())
	header.add_child(close)
	var scroll:=ScrollContainer.new()
	scroll.name="QuickActionScroll"
	scroll.size_flags_vertical=Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED
	body.add_child(scroll)
	var list:=VBoxContainer.new()
	list.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	list.mouse_filter=Control.MOUSE_FILTER_PASS
	list.add_theme_constant_override("separation",8)
	scroll.add_child(list)
	var usable:=actions.filter(func(a):return bool(a.get("implemented",true)) and str(a.get("category","action"))!="free")
	_section(list,"Attacks",usable.filter(func(a):return str(a.get("category","action"))=="action" and is_attack(a)))
	_section(list,"Other actions",usable.filter(func(a):return str(a.get("category","action"))=="action" and not is_attack(a)))
	_section(list,"Bonus actions",usable.filter(func(a):return str(a.get("category","action"))=="bonus"))

func _section(list:VBoxContainer,caption:String,records:Array)->void:
	if records.is_empty():return
	list.add_child(_label(caption,19))
	var grid:=GridContainer.new()
	grid.columns=COLUMNS
	grid.mouse_filter=Control.MOUSE_FILTER_PASS
	grid.add_theme_constant_override("h_separation",8)
	grid.add_theme_constant_override("v_separation",8)
	list.add_child(grid)
	for record in records:
		var id:=str(record.get("id",""))
		var tile:=Button.new()
		tile.name="Quick"+id.replace(" ","")
		tile.text=id
		tile.custom_minimum_size=Vector2(0,66)
		tile.size_flags_horizontal=Control.SIZE_EXPAND_FILL
		tile.clip_text=true
		tile.alignment=HORIZONTAL_ALIGNMENT_LEFT
		# PASS lets a finger that starts on a tile still scroll the list.
		tile.mouse_filter=Control.MOUSE_FILTER_PASS
		tile.focus_mode=Control.FOCUS_NONE
		var art:Texture2D=SPELL_ART.texture_for(id) if str(record.get("kind",""))=="spell" else ACTION_ART.texture_for(id)
		if art!=null:
			tile.icon=art
			tile.expand_icon=true
			tile.add_theme_constant_override("icon_max_width",44)
		tile.add_theme_font_override("font",FONT)
		tile.add_theme_font_size_override("font_size",18)
		tile.add_theme_color_override("font_color",TEXT)
		var style:=_style(Color("#765139") if id==chosen else Color("#151110"),8)
		for state in ["normal","hover","pressed"]:tile.add_theme_stylebox_override(state,style)
		tile.pressed.connect(func():picked.emit(id))
		grid.add_child(tile)
		tiles[id]=tile

func _label(value:String,pixels:int)->Label:
	var label:=Label.new()
	label.text=value
	label.add_theme_font_override("font",FONT)
	label.add_theme_font_size_override("font_size",pixels)
	label.add_theme_color_override("font_color",GOLD)
	label.mouse_filter=Control.MOUSE_FILTER_IGNORE
	return label

func _style(fill:Color,margin:int)->StyleBoxFlat:
	var style:=StyleBoxFlat.new()
	style.bg_color=fill
	style.border_color=GOLD
	style.set_border_width_all(1)
	style.set_corner_radius_all(5)
	style.set_content_margin_all(margin)
	return style
