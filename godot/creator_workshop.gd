extends Control
## Landscape workshop presentation using the original supplied UI element atlas.
## All controls use the approved 66-bone female character without modifying the rig.
signal completed
signal cancelled
const APPEARANCE=preload("res://character_appearance.gd")
const RACES=preload("res://race_catalog.gd")
const RACIAL_RULES=preload("res://racial_rules.gd")
const CORE=preload("res://character_rules.gd")
const CHAR_PROFILE=preload("res://character_profile.gd")
const WEAPON_STATS=preload("res://weapon_stats.gd")
const SPELLS=preload("res://level_one_spells.gd")
const CLASS_CASTING=preload("res://class_spellcasting.gd")
const WEARABLE=preload("res://player_equipment_visual.gd")
const FANTASY=preload("res://creator_ui/creator_fantasy_theme.gd")
const FONT:Font=FANTASY.LABEL_FONT
const TITLE_FONT:Font=FANTASY.HEADING_FONT
const PSD_ROOT:="res://creator_ui/psd_theme/"
const GOLD:=Color("#ae7b3f")
const TEXT:=Color("#d8ba87")
const PAGES:=["Race","Appearance","Class","Abilities","Proficiencies","Background","Equipment","Review"]
const CATEGORIES:=["Body","Skin Tone","Makeup","Heads","Hair","Beard","Ears","Eye Color","Body Markings"]
var tab_tex: Texture2D
var title_tex:Texture2D
var category_tex:Texture2D
var category_header_tex:Texture2D
var slider_art:Dictionary={}
var gender_art:Dictionary={}
var value_box_tex:Texture2D
var panel_tex: Texture2D
var button_tex: Texture2D
var compact_tex: Texture2D
var compact_active_tex: Texture2D
var arrow_tex: Texture2D
var platform:Node3D
var platform_bounds:AABB
var ruler:Control
var model: Node3D
var appearance: Dictionary={}
var gender_selection: String="Female"
var active_category: String="Body"
var active_page: String="Race"
var _race_header:Label
var _race_menu:ScrollContainer
var _page_menu:ScrollContainer
var _proficiency_category: String = ""
var _race_rng:=RandomNumberGenerator.new()
var camera: Camera3D
var _preview_camera_height:=1.18
var _preview_camera_target_height:=1.18
var _preview_auto_frame:=true
var model_root: Node3D
var model_base_scale:=1.0
var model_bottom:=0.0
var selected_height_inches:=68.0
var selected_weight_lb:=145.0
var title_label: Label
var controls: Control
var control_scroll:ScrollContainer
var _selection_scroll:Dictionary={}
var page_controls: Dictionary={}
var category_controls: Dictionary={}
var selected_widget: Control
var _warning_label: Label
var _next_button:Button
var body_panels: Array[NinePatchRect]=[]
var category_panel: NinePatchRect
var _ui_root: Control
var _preview: SubViewportContainer
var _preview_touches:Dictionary={}
var _hero_name: String=""
var _profile: ConfigFile=ConfigFile.new()
var _rolled_scores:Array=[]
var _assigned_scores:Array=[]
var _racial_choices:Dictionary={}
var _creator_roll_rng:=RandomNumberGenerator.new()
var _selected_class:String="Fighter"
var _selected_background:String="Soldier"
var _class_skills:Array=[]
var _background_replacements:Array=[]
var _fighting_style:String="Defense"
var _cantrips:Array=[]
var _spellbook:Array=[]
var _prepared_spells:Array=[]
var _background_languages:Array=[]
var _starting_equipment:Dictionary={}
var _equipment_choices:Array=[]
var _origin_handoff_id:String=""
const ORIGINAL_WORKSHOP_MODELS:Dictionary={
	"unknown_tiefling":"res://assets/origin_preview_local/unknown_tiefling_paladin_source.glb",
	"unknown_aasimar":"res://assets/aasimar_paladin/aasimar_paladin_playable.scn",
	"unknown_sea_elf_archer":"res://assets/origin_preview_local/unknown_sea_elf_male_archer_source.glb",
	"unknown_sea_elf":"res://assets/origin_preview_local/unknown_sea_elf_source.glb"
}
var _original_workshop_model:=false
var _expertise:Array=[]
var _origin_gold_only:bool=false

func _ready() -> void:
	tab_tex=_load_image(PSD_ROOT+"top_button.png")
	title_tex=_load_image(PSD_ROOT+"title_frame.png")
	panel_tex=_load_image(PSD_ROOT+"right_panel.png")
	button_tex=_load_image(PSD_ROOT+"next_button.png")
	category_tex=_load_image(PSD_ROOT+"category_button_trim.png")
	category_header_tex=_load_image(PSD_ROOT+"category_header_trim.png")
	value_box_tex=_load_image(PSD_ROOT+"value_box.png")
	slider_art={
		"height":_load_image(PSD_ROOT+"height_slider.png"),
		"frame":_load_image(PSD_ROOT+"frame_slider.png"),
		"weight":_load_image(PSD_ROOT+"girth_slider.png")
	}
	gender_art={"Female":_load_image(PSD_ROOT+"female_icon.png"),"Male":_load_image(PSD_ROOT+"male_icon.png")}
	compact_tex=_load_image("res://creator_ui/creator_button_compact.png")
	compact_active_tex=_load_image("res://creator_ui/creator_button_compact_active.png")
	arrow_tex=_load_image("res://creator_ui/creator_arrow_compact.png")
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_race_rng.randomize()
	_creator_roll_rng.randomize()
	_profile.load("user://hero.cfg")
	_rolled_scores=_profile.get_value("hero","rolled_scores",[])
	_assigned_scores=_profile.get_value("hero","assigned_scores",[])
	_racial_choices=_profile.get_value("hero","racial_choices",{})
	if not _racial_choices is Dictionary:_racial_choices={}
	_selected_class=str(_profile.get_value("hero","class","Fighter"))
	if _selected_class not in CHAR_PROFILE.CLASS_SKILLS:_selected_class="Fighter"
	_selected_background=str(_profile.get_value("hero","background","Soldier"))
	_class_skills=_profile.get_value("hero","class_skills",[])
	_expertise=_profile.get_value("hero","expertise",[])
	_background_replacements=_profile.get_value("hero","background_skill_replacements",[])
	_fighting_style=str(_profile.get_value("hero","fighting_style","Defense"))
	_cantrips=_profile.get_value("hero","cantrips",[])
	_spellbook=_profile.get_value("hero","spellbook",[])
	_prepared_spells=_profile.get_value("hero","prepared_spells",[])
	_background_languages=_profile.get_value("hero","background_languages",[])
	_starting_equipment=_profile.get_value("hero","starting_equipment",{})
	_equipment_choices=_profile.get_value("hero","equipment_choices",[])
	_hero_name=str(_profile.get_value("hero","name","Avatar"))
	appearance=APPEARANCE.settings()
	gender_selection=str(_profile.get_value("hero","gender_display",appearance.get("gender","Female")))
	if gender_selection not in ["Male","Female"]:gender_selection="Female"
	APPEARANCE.switch_gender(appearance,gender_selection)
	_consume_origin_handoff()
	selected_height_inches=clampf(68.0*float(appearance.get("height_scale",1.0)),30.0,120.0)
	selected_weight_lb=clampf(145.0*float(appearance.get("weight_scale",1.0)),40.0,300.0)
	_ui_root=Control.new()
	add_child(_ui_root)
	_ui_root.anchor_left=0.0
	_ui_root.anchor_top=0.0
	_ui_root.anchor_right=0.0
	_ui_root.anchor_bottom=0.0
	resized.connect(_fit)
	_build()
	_fit()
	_select_page("Appearance" if _origin_handoff_id=="unknown_gnome" else "Race")
	cancelled.connect(func():get_tree().change_scene_to_file("res://front_menu.tscn"))

# Consume only this one-time origin selection, never overwrite a valid existing hero save.
func _consume_origin_handoff()->void:
	var incoming:=ConfigFile.new()
	var path:="user://origin_creation_handoff.cfg"
	if incoming.load(path)!=OK:
		return
	_origin_handoff_id=str(incoming.get_value("origin","id",""))
	_profile.set_value("hero","subclass",str(incoming.get_value("origin","subclass","")))
	if _origin_handoff_id=="":
		return
	# New origin means a new character; never inherit an existing save’s class, spells,
	# scores, equipment or proficiencies before applying the chosen origin.
	_selected_class=str(incoming.get_value("origin","class","Fighter"))
	if _selected_class not in CHAR_PROFILE.CLASS_SKILLS:_selected_class="Fighter"
	_selected_background=str(incoming.get_value("origin","background","Soldier"))
	if not CHAR_PROFILE.BACKGROUNDS.has(_selected_background):_selected_background="Soldier"
	_class_skills=incoming.get_value("origin","class_skills",[])
	_expertise=incoming.get_value("origin","expertise",[])
	_background_replacements=incoming.get_value("origin","background_skill_replacements",[])
	_background_languages=incoming.get_value("origin","background_languages",[])
	_rolled_scores=[]
	_assigned_scores=[]
	var initial_scores:Variant=incoming.get_value("origin","abilities",[])
	if initial_scores is Array and initial_scores.size()==6 and CORE.valid_assignment(initial_scores,initial_scores):
		_rolled_scores=initial_scores.duplicate()
		_assigned_scores=initial_scores.duplicate()
	_racial_choices={}
	_cantrips=[]
	_spellbook=[]
	_prepared_spells=[]
	_equipment_choices=incoming.get_value("origin","equipment_choices",[])
	_starting_equipment={}
	var chosen_race:String=str(incoming.get_value("origin","race",""))
	if RACES.GROUPS.has(chosen_race):
		appearance["race"]=chosen_race
		var chosen_subrace:String=str(incoming.get_value("origin","subrace",""))
		appearance["subrace"]=chosen_subrace if chosen_subrace in RACES.subraces(chosen_race) else ""
	_hero_name=str(incoming.get_value("origin","name","Avatar"))
	if _origin_handoff_id=="unknown_sea_elf_archer":gender_selection="Male"
	if _origin_handoff_id=="unknown_gnome":
		_selected_class="Wizard"
		_selected_background="Hermit"
		_class_skills=incoming.get_value("origin","class_skills",["Arcana","Investigation"])
		_background_replacements=[]
		_background_languages=incoming.get_value("origin","background_languages",["Elvish"])
		_cantrips=incoming.get_value("origin","cantrips",[])
		_spellbook=incoming.get_value("origin","spellbook",[])
		_prepared_spells=_spellbook.slice(0,mini(4,_spellbook.size()))
		var scores:Variant=incoming.get_value("origin","abilities",[])
		if scores is Array and scores.size()==6 and CORE.valid_assignment(scores,scores):
			_rolled_scores=scores.duplicate()
			_assigned_scores=scores.duplicate()
		_origin_gold_only=bool(incoming.get_value("origin","gold_only",false))
		_starting_equipment={}
		_equipment_choices.clear()
	var cleanup:int=DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	if cleanup!=OK:
		push_warning("Could not remove consumed origin handoff: "+str(cleanup))
func _load_image(path:String) -> Texture2D:
	var resource:Resource=load(path) if ResourceLoader.exists(path) else null
	if resource is Texture2D:return resource as Texture2D
	var img:=Image.load_from_file(path)
	return ImageTexture.create_from_image(img) if img!=null else null

func _fit() -> void:
	if not is_instance_valid(_ui_root):return
	var sx:float=size.x/1673.0
	var sy:float=size.y/940.0
	var fit:=minf(sx,sy)
	_ui_root.scale=Vector2.ONE*fit
	_ui_root.position=(size-Vector2(1673,940)*fit)/2.0
	_ui_root.size=Vector2(1673,940)

func _font_label(text:String,position:Vector2,extent:Vector2,px:int=25,centered:bool=false) -> Label:
	var label:=Label.new()
	label.text=text
	label.position=position
	label.size=extent
	label.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER if centered else HORIZONTAL_ALIGNMENT_LEFT
	label.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
	FANTASY.label(label,px,"title" if px>=30 else "body")
	label.mouse_filter=Control.MOUSE_FILTER_IGNORE
	_ui_root.add_child(label)
	return label

func _tex(path:Texture2D,position:Vector2,extent:Vector2,under:Control=_ui_root) -> TextureRect:
	var sprite:=TextureRect.new()
	sprite.texture=path
	sprite.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	sprite.stretch_mode=TextureRect.STRETCH_SCALE
	sprite.custom_minimum_size=Vector2.ZERO
	sprite.position=position
	# Set size after expand_mode: otherwise the imported texture dimensions
	# can override the requested layout and overlap the model viewport.
	sprite.size=extent
	sprite.mouse_filter=Control.MOUSE_FILTER_IGNORE
	under.add_child(sprite)
	return sprite

func _nine_slice(path:Texture2D,position:Vector2,extent:Vector2,margin:float=22.0,under:Control=_ui_root) -> NinePatchRect:
	var panel:=NinePatchRect.new()
	panel.texture=path
	panel.position=position
	panel.size=extent
	panel.patch_margin_left=int(margin)
	panel.patch_margin_right=int(margin)
	panel.patch_margin_top=int(margin)
	panel.patch_margin_bottom=int(margin)
	panel.mouse_filter=Control.MOUSE_FILTER_IGNORE
	under.add_child(panel)
	return panel

func _style(active:bool=false, family:String="compact") -> StyleBoxTexture:
	var s:=StyleBoxTexture.new()
	match family:
		"tab":
			s.texture=tab_tex
			s.texture_margin_left=28
			s.texture_margin_right=28
			s.texture_margin_top=29
			s.texture_margin_bottom=29
		"category":
			s.texture=category_tex
			s.texture_margin_left=26
			s.texture_margin_right=26
			s.texture_margin_top=18
			s.texture_margin_bottom=18
		"action":
			s.texture=button_tex
			s.texture_margin_left=38
			s.texture_margin_right=38
			s.texture_margin_top=29
			s.texture_margin_bottom=29
		"arrow":
			s.texture=arrow_tex
			s.texture_margin_left=15
			s.texture_margin_right=15
			s.texture_margin_top=15
			s.texture_margin_bottom=15
		_:
			s.texture=compact_active_tex if active else compact_tex
			s.texture_margin_left=22
			s.texture_margin_right=22
			s.texture_margin_top=20
			s.texture_margin_bottom=20
	s.content_margin_left=8
	s.content_margin_right=8
	s.content_margin_top=4
	s.content_margin_bottom=4
	s.modulate_color=Color("#f3d2a4") if active else Color.WHITE
	return s

func _button(text:String,position:Vector2,extent:Vector2,pressed:Callable,active:bool=false) -> Button:
	var b:=Button.new()
	b.position=position
	b.size=extent
	b.text=text
	FANTASY.button(b,23,active)
	b.add_theme_stylebox_override("normal",_style(active))
	b.add_theme_stylebox_override("hover",_style(true))
	b.add_theme_stylebox_override("pressed",_style(true))
	b.add_theme_stylebox_override("disabled",_style(false))
	_ui_root.add_child(b)
	b.pressed.connect(pressed)
	return b

func _build() -> void:
	# Preserve all source artwork in project; use the camp as a live preview backdrop,
	# while the dark, forged workshop colors come from the provided atlas.
	_tex(_load_image("res://menu_landscape.png"),Vector2.ZERO,Vector2(1673,940))
	var dim:=ColorRect.new()
	dim.color=Color(0.015,0.026,0.032,0.48)
	dim.position=Vector2.ZERO
	dim.size=Vector2(1673,940)
	dim.mouse_filter=Control.MOUSE_FILTER_IGNORE
	_ui_root.add_child(dim)
	# These are original, independently editable PSD layers (not copied UI art).
	_nine_slice(_load_image(PSD_ROOT+"left_panel.png"),Vector2(13,189),Vector2(396,618),39)
	body_panels.append(_nine_slice(panel_tex,Vector2(972,123),Vector2(686,690),41))
	category_panel=_nine_slice(panel_tex,Vector2(972,123),Vector2(686,690),41)
	category_panel.visible=false
	_nine_slice(title_tex,Vector2(15,8),Vector2(345,168),31)
	_font_label("Forests of Hell",Vector2(31,51),Vector2(315,51),31,true)
	_font_label("Character Creation",Vector2(66,103),Vector2(245,29),20,true)
	_tex(category_header_tex,Vector2(47,230),Vector2(335,83))
	_race_header=_font_label("Appearance",Vector2(72,246),Vector2(280,52),30,true)
	for i in range(PAGES.size()):
		var page:String=PAGES[i]
		var x:=365.0+i*161.0
		var button:=_button(page,Vector2(x,32),Vector2(154,87),func():_select_page(page),page=="Race")
		button.add_theme_stylebox_override("normal",_style(page=="Race","tab"))
		button.add_theme_stylebox_override("hover",_style(true,"tab"))
		button.add_theme_stylebox_override("pressed",_style(true,"tab"))
		button.add_theme_font_size_override("font_size",18)
		page_controls[page]=button
	for i in range(CATEGORIES.size()):
		var category:String=CATEGORIES[i]
		var b:=_button(category,Vector2(56,318+i*51),Vector2(317,49),func():_show_category(category),category=="Body")
		b.add_theme_stylebox_override("normal",_style(category=="Body","category"))
		b.add_theme_stylebox_override("hover",_style(true,"category"))
		b.add_theme_stylebox_override("pressed",_style(true,"category"))
		b.add_theme_font_size_override("font_size",22)
		category_controls[category]=b
	_preview=SubViewportContainer.new()
	_preview.name="CreatorModelPreview"
	_preview.position=Vector2(421,141)
	_preview.size=Vector2(545,635)
	_preview.stretch=true
	_preview.mouse_filter=Control.MOUSE_FILTER_STOP
	_ui_root.add_child(_preview)
	var viewport:=SubViewport.new()
	viewport.size=Vector2i(545,635)
	viewport.transparent_bg=true
	viewport.own_world_3d=true
	viewport.render_target_update_mode=SubViewport.UPDATE_ALWAYS
	_preview.add_child(viewport)
	model_root=Node3D.new()
	viewport.add_child(model_root)
	var light:=DirectionalLight3D.new()
	light.rotation_degrees=Vector3(-42,32,0)
	light.light_energy=1.45
	model_root.add_child(light)
	var fill:=DirectionalLight3D.new()
	fill.rotation_degrees=Vector3(-18,-142,0)
	fill.light_energy=.60
	model_root.add_child(fill)
	var env:=WorldEnvironment.new()
	env.environment=Environment.new()
	env.environment.background_mode=Environment.BG_COLOR
	env.environment.background_color=Color(0.0,0.0,0.0,0.0)
	env.environment.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color=Color("#c9c4b7")
	env.environment.ambient_light_energy=.65
	model_root.add_child(env)
	camera=Camera3D.new()
	camera.projection=Camera3D.PROJECTION_ORTHOGONAL
	camera.size=2.48
	camera.position=Vector3(0,_preview_camera_height,4.2)
	model_root.add_child(camera)
	camera.current=true
	camera.look_at(Vector3(0,_preview_camera_target_height,0))
	platform=Node3D.new()
	model_root.add_child(platform)
	platform.add_child(preload("res://creator_ui/cc_platform.glb").instantiate())
	platform_bounds=_mesh_bounds(platform)
	ruler=Control.new()
	ruler.name="HeightRuler"
	ruler.z_index=1
	ruler.mouse_filter=Control.MOUSE_FILTER_IGNORE
	_preview.add_child(ruler)
	ruler.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	ruler.draw.connect(_draw_ruler)
	_preview.resized.connect(_fit_preview)
	_refresh_model()
	_preview.gui_input.connect(_handle_preview)
	var save_attachment_button:=_button("Save Attachment Points",Vector2(533,781),Vector2(342,49),_save_attachment_points)
	save_attachment_button.name="SaveAttachmentPoints"
	save_attachment_button.add_theme_font_size_override("font_size",18)
	var back:=_button("Previous",Vector2(1011,832),Vector2(264,88),_previous_creation_page)
	var next:=_button("Next",Vector2(1346,832),Vector2(264,88),_advance_creation_page)
	_next_button=next
	for action in [back,next]:
		action.add_theme_stylebox_override("normal",_style(false,"action"))
		action.add_theme_stylebox_override("hover",_style(true,"action"))
		action.add_theme_stylebox_override("pressed",_style(true,"action"))
	control_scroll=ScrollContainer.new()
	control_scroll.name="AppearanceScroll"
	control_scroll.position=Vector2(992,166)
	control_scroll.size=Vector2(640,618)
	control_scroll.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED
	control_scroll.vertical_scroll_mode=ScrollContainer.SCROLL_MODE_AUTO
	control_scroll.follow_focus=true
	_ui_root.add_child(control_scroll)
	_style_scrollbar(control_scroll.get_v_scroll_bar())
	controls=Control.new()
	controls.name="AppearanceControls"
	controls.custom_minimum_size=Vector2(626,618)
	controls.size=Vector2(626,618)
	control_scroll.add_child(controls)
	_warning_label=_font_label("",Vector2(1003,802),Vector2(630,31),15)
	_warning_label.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	_build_race_menu()
	_page_menu = ScrollContainer.new()
	_page_menu.position = _race_menu.position
	_page_menu.size = _race_menu.size
	_page_menu.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_page_menu.hide()
	_ui_root.add_child(_page_menu)
	_style_scrollbar(_page_menu.get_v_scroll_bar())

func _set_page_menu(choices: Dictionary, selected: String, choose: Callable) -> void:
	for child in _page_menu.get_children():
		_page_menu.remove_child(child)
		child.queue_free()
	var list := VBoxContainer.new()
	list.custom_minimum_size.x = 299
	list.add_theme_constant_override("separation", 4)
	_page_menu.add_child(list)
	for choice: String in choices:
		var active := choice == selected
		var button := Button.new()
		button.text = choices[choice]
		button.custom_minimum_size = Vector2(290, 48)
		button.clip_text = true
		button.tooltip_text = button.text
		FANTASY.button(button, 20, active)
		button.modulate = Color("#ffc07a") if active else Color.WHITE
		button.add_theme_stylebox_override("normal", _style(active, "category"))
		button.add_theme_stylebox_override("hover", _style(true, "category"))
		button.pressed.connect(choose.bind(choice))
		list.add_child(button)
	_page_menu.show()

func _clear_controls() -> void:
	for node in controls.get_children():
		controls.remove_child(node)
		node.queue_free()
	controls.custom_minimum_size=Vector2(626,618)
	control_scroll.scroll_vertical=0

func _control_label(text:String,y:float,size:int=30) -> Label:
	var l:=Label.new()
	l.text=text
	l.position=Vector2(45,y)
	l.size=Vector2(575,47)
	FANTASY.label(l,size,"heading" if size>=28 else "body")
	controls.add_child(l)
	return l

func _control_button(title:String,pos:Vector2,extent:Vector2,callback:Callable,active:bool=false) -> Button:
	var b:=Button.new()
	b.text=title
	b.position=pos
	b.size=extent
	FANTASY.button(b,24,active)
	b.add_theme_stylebox_override("normal",_style(active))
	b.add_theme_stylebox_override("hover",_style(true))
	b.pressed.connect(callback)
	controls.add_child(b)
	return b

func _slider(label:String,key:String,at_y:float,min_value:float,max_value:float,value:float,subtitle:String) -> void:
	_control_label(label,at_y)
	# Physical gold rails are drawn independently of Godot's HSlider theme:
	# the previous asset was hidden by the engine's slot background.
	for detail in [
		[Color(0.23,0.09,0.015,1),Vector2(107,at_y+61),Vector2(347,9)],
		[Color(0.82,0.40,0.07,1),Vector2(109,at_y+63),Vector2(343,5)],
		[Color(1.0,0.79,0.37,1),Vector2(110,at_y+64),Vector2(341,2)]
	]:
		var rail:=ColorRect.new()
		rail.color=detail[0]
		rail.position=detail[1]
		rail.size=detail[2]
		rail.mouse_filter=Control.MOUSE_FILTER_IGNORE
		controls.add_child(rail)
	var slider:=HSlider.new()
	slider.position=Vector2(107,at_y+51)
	slider.size=Vector2(347,30)
	slider.min_value=min_value
	slider.max_value=max_value
	slider.step=0.01
	slider.value=value
	var invisible:=StyleBoxEmpty.new()
	slider.add_theme_stylebox_override("slider",invisible)
	slider.add_theme_stylebox_override("grabber_area",invisible)
	slider.add_theme_stylebox_override("grabber_area_highlight",invisible)
	var grip:=_load_image("res://creator_ui/creator_slider_diamond_compact.png")
	slider.add_theme_icon_override("grabber",grip)
	slider.add_theme_icon_override("grabber_highlight",grip)
	controls.add_child(slider)
	var value_frame:=_nine_slice(compact_tex,Vector2(529,at_y+58),Vector2(105,45),14,controls)
	value_frame.name=key.capitalize()+"ValueFrame"
	var reading:=Label.new()
	reading.position=Vector2(529,at_y+58)
	reading.size=Vector2(105,45)
	reading.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	reading.add_theme_font_override("font",FONT)
	reading.add_theme_font_size_override("font_size",25)
	reading.add_theme_color_override("font_color",TEXT)
	controls.add_child(reading)
	var lower:=Label.new()
	lower.text=subtitle
	lower.position=Vector2(92,at_y+97)
	lower.size=Vector2(445,33)
	lower.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	lower.add_theme_font_override("font",FONT)
	lower.add_theme_font_size_override("font_size",21)
	lower.add_theme_color_override("font_color",TEXT)
	controls.add_child(lower)
	var update:Callable=func(v:float):
		match key:
			"height":
				selected_height_inches=v
				appearance["height_scale"]=clampf(v/68.0,APPEARANCE.BODY_HEIGHT_MIN,APPEARANCE.BODY_HEIGHT_MAX)
				reading.text="%d' %d\" " % [int(v)/12,int(v)%12]
			"frame":
				appearance["frame_scale"]=v
				reading.text="%.2f" % v
			"weight":
				selected_weight_lb=v
				appearance["weight_scale"]=clampf(v/145.0,APPEARANCE.BODY_WEIGHT_MIN,APPEARANCE.BODY_WEIGHT_MAX)
				reading.text="%d lb" % roundi(v)
		_update_model_scale()
	slider.value_changed.connect(update)
	update.call(value)
	for side in [-1,1]:
		var x:=30 if side<0 else 462
		var arrow:=_control_button("ΓùÇ" if side<0 else "Γû╢",Vector2(x,at_y+55),Vector2(59,53),func():slider.value=clampf(slider.value+side*(max_value-min_value)/20.0,min_value,max_value))
		arrow.add_theme_stylebox_override("normal",_style(false,"arrow"))
		arrow.add_theme_stylebox_override("hover",_style(true,"arrow"))

func _hair_size_slider() -> void:
	_control_label("Hair Size",187,27)
	for detail in [
		[Color("#482208"),Vector2(112,237),Vector2(396,9)],
		[Color("#d78b25"),Vector2(114,239),Vector2(392,5)],
		[Color("#ffe59e"),Vector2(115,240),Vector2(390,2)]
	]:
		var rail:=ColorRect.new()
		rail.color=detail[0]
		rail.position=detail[1]
		rail.size=detail[2]
		rail.mouse_filter=Control.MOUSE_FILTER_IGNORE
		controls.add_child(rail)
	var slider:=HSlider.new()
	slider.name="HairSizeSlider"
	slider.position=Vector2(113,226)
	slider.size=Vector2(395,31)
	slider.min_value=0.5
	slider.max_value=3.0
	slider.step=0.05
	slider.value=float(appearance.get("hair_scale",1.0))
	var clear:=StyleBoxEmpty.new()
	for key in ["slider","grabber_area","grabber_area_highlight"]:
		slider.add_theme_stylebox_override(key,clear)
	var diamond:=_load_image("res://creator_ui/creator_slider_diamond_compact.png")
	slider.add_theme_icon_override("grabber",diamond)
	slider.add_theme_icon_override("grabber_highlight",diamond)
	controls.add_child(slider)
	var number:=_control_label("Hair Size",187,27)
	number.text=""
	number.name="HairScaleValue"
	number.position=Vector2(518,224)
	number.size=Vector2(94,43)
	number.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	number.add_theme_font_size_override("font_size",22)
	var changed:Callable=func(value:float):
		appearance["hair_scale"]=value
		number.text="%.2f" % value
		if is_instance_valid(model):APPEARANCE.update_placement(model,appearance)
	slider.value_changed.connect(func(value:float):
		changed.call(value)
		APPEARANCE.save(appearance))
	changed.call(slider.value)

## Future race rules can select a named preset subset without modifying saved
## appearance colors or UI widget code. No race limits are active yet.
const HAIR_COLOR_PRESETS := [
	{"name":"Black", "color":Color("#191512")},
	{"name":"Dark Brown", "color":Color("#39271d")},
	{"name":"Brown", "color":Color("#68432b")},
	{"name":"Light Brown", "color":Color("#956b42")},
	{"name":"Golden Blonde", "color":Color("#c6a15d")},
	{"name":"Light Blonde", "color":Color("#e6d3a3")},
	{"name":"Auburn", "color":Color("#743321")},
	{"name":"Copper", "color":Color("#b65d35")},
	{"name":"Gray", "color":Color("#777777")},
	{"name":"Silver", "color":Color("#c6c6c6")},
	{"name":"White", "color":Color("#f1eee5")},
	{"name":"Violet", "color":Color("#62446d")}
]

func _set_hair_color(color:Color) -> void:
	appearance["hair_color"]=color
	if is_instance_valid(model):APPEARANCE.update_hair_color(model,appearance)
	APPEARANCE.save(appearance)

func _hair_color_controls(at_y:float=542.0) -> void:
	_control_label("Hair Color",at_y,27)
	var current:Color=APPEARANCE.hair_color(appearance)
	var preset:=OptionButton.new()
	preset.name="HairColorPresets"
	preset.position=Vector2(32,at_y+45)
	preset.size=Vector2(305,48)
	preset.add_theme_font_override("font",FONT)
	preset.add_theme_font_size_override("font_size",22)
	preset.add_theme_color_override("font_color",TEXT)
	preset.add_theme_stylebox_override("normal",_style(false))
	preset.add_theme_stylebox_override("hover",_style(true))
	preset.add_theme_stylebox_override("pressed",_style(true))
	preset.add_theme_stylebox_override("focus",StyleBoxEmpty.new())
	var selected:=-1
	for i in range(HAIR_COLOR_PRESETS.size()):
		var entry:Dictionary=HAIR_COLOR_PRESETS[i]
		preset.add_item(str(entry["name"]),i)
		if current.is_equal_approx(entry["color"]):selected=i
	preset.add_item("Custom",HAIR_COLOR_PRESETS.size())
	preset.select(selected if selected>=0 else HAIR_COLOR_PRESETS.size())
	preset.item_selected.connect(func(index:int):
		if index<HAIR_COLOR_PRESETS.size():
			var color:Color=HAIR_COLOR_PRESETS[index]["color"]
			_set_hair_color(color)
			var picker:ColorPickerButton=controls.get_node_or_null("HairColorPicker")
			if picker!=null:picker.color=color)
	controls.add_child(preset)
	var picker:=ColorPickerButton.new()
	picker.name="HairColorPicker"
	picker.position=Vector2(363,at_y+45)
	picker.size=Vector2(253,48)
	picker.text="Custom Color"
	picker.color=current
	picker.edit_alpha=false
	picker.add_theme_font_override("font",FONT)
	picker.add_theme_font_size_override("font_size",21)
	picker.add_theme_color_override("font_color",TEXT)
	picker.add_theme_stylebox_override("normal",_style(false))
	picker.add_theme_stylebox_override("hover",_style(true))
	picker.color_changed.connect(func(color:Color):
		_set_hair_color(color)
		preset.select(HAIR_COLOR_PRESETS.size()))
	controls.add_child(picker)

func _save_attachment_points()->void:
	APPEARANCE.remember_current_head(appearance)
	APPEARANCE.remember_current_hair(appearance)
	APPEARANCE.remember_current_beard(appearance)
	APPEARANCE.remember_current_ears(appearance)
	APPEARANCE.remember_gender_profile(appearance)
	APPEARANCE.save(appearance)
	_warning_label.text="Attachment points saved for this character and gender."

func _nudge_attachment(kind:String,axis:int,amount:float) -> void:
	var key:String=kind+"_offset"
	var value:Vector3=appearance.get(key,Vector3.ZERO)
	value[axis]=clampf(value[axis]+amount,-APPEARANCE.OFFSET_LIMIT,APPEARANCE.OFFSET_LIMIT)
	appearance[key]=value
	if is_instance_valid(model):
		if kind=="ear":APPEARANCE.update_ear_placement(model,appearance)
		else:APPEARANCE.update_placement(model,appearance)
	var reading:=controls.get_node_or_null("%sAxis%d" % [kind,axis]) as Label
	if reading!=null:reading.text="%+.2f m" % value[axis]
	APPEARANCE.save(appearance)

func _reset_attachment(kind:String) -> void:
	appearance[kind+"_offset"]=Vector3.ZERO
	if is_instance_valid(model):
		if kind=="ear":APPEARANCE.update_ear_placement(model,appearance)
		else:APPEARANCE.update_placement(model,appearance)
	for axis in range(3):
		var reading:=controls.get_node_or_null("%sAxis%d" % [kind,axis]) as Label
		if reading!=null:reading.text="+0.00 m"
	APPEARANCE.save(appearance)

func _style_scrollbar(bar:ScrollBar) -> void:
	var groove:=StyleBoxFlat.new()
	groove.bg_color=Color("#271b12")
	groove.border_color=Color("#735333")
	groove.set_border_width_all(1)
	groove.set_corner_radius_all(3)
	var grip:=StyleBoxFlat.new()
	grip.bg_color=Color("#a67b4e")
	grip.border_color=Color("#d2ab73")
	grip.set_border_width_all(1)
	grip.set_corner_radius_all(3)
	bar.add_theme_stylebox_override("scroll",groove)
	bar.add_theme_stylebox_override("scroll_focus",groove)
	bar.add_theme_stylebox_override("grabber",grip)
	bar.add_theme_stylebox_override("grabber_highlight",grip)
	bar.add_theme_stylebox_override("grabber_pressed",grip)

func _add_slider_ends(rail:TextureRect,slider:HSlider) -> void:
	for direction:int in [-1,1]:
		var button:=Button.new()
		button.flat=true
		button.name="%s%s"%[slider.name,"Decrease" if direction<0 else "Increase"]
		button.tooltip_text="Decrease" if direction<0 else "Increase"
		button.mouse_default_cursor_shape=Control.CURSOR_POINTING_HAND
		var right:=rail.position.x+rail.size.x
		var slider_right:=slider.position.x+slider.size.x
		var left_width:=slider.position.x-rail.position.x
		var right_width:=right-slider_right
		button.position=Vector2(rail.position.x if direction<0 else slider_right,rail.position.y)
		button.size=Vector2(left_width if direction<0 else right_width,rail.size.y)
		button.pressed.connect(func():slider.value+=direction*slider.step)
		controls.add_child(button)

func _psd_adjust_slider(label:String,name:String,y:float,lo:float,hi:float,step:float,value:float,units:String,callback:Callable) -> HSlider:
	var heading:=_control_label(label,y,20)
	heading.position.x=39
	heading.size.x=380
	var rail:=_tex(slider_art["frame"],Vector2(117,y+34),Vector2(360,62),controls)
	rail.name=name+"Artwork"
	_tex(value_box_tex,Vector2(504,y+22),Vector2(105,82),controls)
	var readout:=_control_label("",y+48,18)
	readout.name=name+"Value"
	readout.position.x=505
	readout.size=Vector2(103,40)
	readout.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	var slider:=HSlider.new()
	slider.name=name
	slider.position=Vector2(151,y+38)
	slider.size=Vector2(291,52)
	slider.min_value=lo
	slider.max_value=hi
	slider.step=step
	slider.value=clampf(value,lo,hi)
	var empty:=StyleBoxEmpty.new()
	for key in ["slider","grabber_area","grabber_area_highlight","focus"]:
		slider.add_theme_stylebox_override(key,empty)
	var grip:=_load_image(PSD_ROOT+"frame_marker.png")
	slider.add_theme_icon_override("grabber",grip)
	slider.add_theme_icon_override("grabber_highlight",grip)
	controls.add_child(slider)
	_add_slider_ends(rail,slider)
	var changed:Callable=func(v:float):
		readout.text=("%+.2f" if lo<0.0 else "%.2f") % v
		if units!="":readout.text+=units
		callback.call(v)
	slider.value_changed.connect(changed)
	readout.text=("%+.2f" if lo<0.0 else "%.2f") % slider.value
	if units!="":readout.text+=units
	return slider

func _psd_position_sliders(kind:String,start_y:float) -> void:
	var heading:=_control_label(kind.capitalize()+" Position",start_y,24)
	heading.position.x=39
	var current:Vector3=appearance.get(kind+"_offset",Vector3.ZERO)
	for i in range(3):
		var axis_index:int=i
		var y:float=start_y+41.0+float(i)*108.0
		var change:Callable=func(v:float):
			var coord:Vector3=appearance.get(kind+"_offset",Vector3.ZERO)
			coord[axis_index]=v
			appearance[kind+"_offset"]=coord
			if is_instance_valid(model):
				if kind=="ear":APPEARANCE.update_ear_placement(model,appearance)
				else:APPEARANCE.update_placement(model,appearance)
			APPEARANCE.save(appearance)
		_psd_adjust_slider(["X","Y","Z"][i],"%sAxisSlider%d" % [kind,i],y,-APPEARANCE.OFFSET_LIMIT,APPEARANCE.OFFSET_LIMIT,0.01,current[i]," m",change)
	var reset:=_control_button("Reset Position",Vector2(332,start_y+385),Vector2(273,41),func():
		_reset_attachment(kind)
		_show_category(active_category))
	reset.name=kind.capitalize()+"ResetXYZ"
	reset.add_theme_font_size_override("font_size",19)

func _psd_size_slider(kind:String,y:float) -> void:
	var key:String=kind+"_scale"
	var upper:=3.0 if kind!="ear" else APPEARANCE.EAR_SCALE_MAX
	var lower:=0.5 if kind!="ear" else APPEARANCE.EAR_SCALE_MIN
	var label:=kind.capitalize()+" Scale"
	var changed:Callable=func(v:float):
		appearance[key]=v
		if is_instance_valid(model):
			if kind=="ear":APPEARANCE.update_ear_placement(model,appearance)
			else:APPEARANCE.update_placement(model,appearance)
		APPEARANCE.save(appearance)
	var slider:=_psd_adjust_slider(label,kind.capitalize()+"SizeSlider",y,lower,upper,0.01,float(appearance.get(key,1.0)),"",changed)
	if kind=="hair":slider.name="HairSizeSlider"
	elif kind=="beard":slider.name="BeardScaleSlider"
	else:slider.name="EarSliderear_scale"

func _psd_style_row(kind:String,names:Array,y:float) -> void:
	var row:=ScrollContainer.new()
	row.name=kind.capitalize()+"StyleScroll"
	row.position=Vector2(28,y)
	row.size=Vector2(585,128)
	row.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_AUTO
	row.vertical_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED
	controls.add_child(row)
	_style_scrollbar(row.get_h_scroll_bar())
	var tiles:=HBoxContainer.new()
	tiles.name="StyleTiles"
	tiles.add_theme_constant_override("separation",10)
	tiles.custom_minimum_size=Vector2(float(names.size())*151.0,105)
	row.add_child(tiles)
	for i in range(names.size()):
		var index:int=i
		var style_name:String=names[i]
		var btn:=Button.new()
		btn.name=kind.capitalize()+"Style%d" % i
		btn.custom_minimum_size=Vector2(141,102)
		btn.clip_contents=true
		var selected:bool=int(appearance.get(kind if kind!="ear" else "ears",0))==i
		for state in ["normal","hover","pressed"]:
			btn.add_theme_stylebox_override(state,_style(selected if state=="normal" else true))
		tiles.add_child(btn)
		var image_path:String=""
		if kind=="ear":
			if i>0:image_path=APPEARANCE.EAR_ICONS[i]
		elif i>0:
			image_path="res://creator_ui/model_thumbnails/%s.png" % ("beard_full" if kind=="beard" else "hair_"+style_name.to_lower())
		if image_path!="":
			var icon:=TextureRect.new()
			icon.name="StylePreview"
			icon.texture=_load_image(image_path)
			icon.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
			icon.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			icon.custom_minimum_size=Vector2.ZERO
			icon.position=Vector2(36,4)
			icon.size=Vector2(69,66)
			icon.mouse_filter=Control.MOUSE_FILTER_IGNORE
			btn.add_child(icon)
		var caption:=Label.new()
		caption.name="StyleCaption"
		caption.text=style_name
		caption.position=Vector2(2,73)
		caption.size=Vector2(137,24)
		caption.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
		caption.mouse_filter=Control.MOUSE_FILTER_IGNORE
		FANTASY.label(caption,15)
		btn.add_child(caption)
		btn.pressed.connect(func():
			_selection_scroll[kind]=row.scroll_horizontal
			if kind=="hair":APPEARANCE.select_hair(appearance,index)
			elif kind=="beard":APPEARANCE.select_beard(appearance,index)
			else:APPEARANCE.select_ears(appearance,index)
			_update_appearance()
			APPEARANCE.save(appearance)
			_show_category("Ears" if kind=="ear" else kind.capitalize()))
	if _selection_scroll.has(kind):row.set_deferred("scroll_horizontal",int(_selection_scroll[kind]))

func _hair_beard_controls(kind:String) -> void:
	var title:=_control_label(kind.capitalize()+" Style",46,26)
	title.position.x=40
	var names:Array=APPEARANCE.HAIR if kind=="hair" else APPEARANCE.BEARDS
	_psd_style_row(kind,names,101)
	_psd_size_slider(kind,251)
	_psd_position_sliders(kind,353)
	if kind=="hair":
		_hair_color_controls(815)
		controls.custom_minimum_size.y=970
		_warning_label.text="Each hairstyle retains independent size and position."
	else:
		controls.custom_minimum_size.y=830
		_warning_label.text="Beard scale and XYZ fit are saved for each beard."

func _select_hair_style(index:int) -> void:
	APPEARANCE.select_hair(appearance,index)
	_update_appearance()
	APPEARANCE.save(appearance)
	_show_category("Hair")

func _head_controls() -> void:
	_control_label("Head Style",48,26)
	var policy:String=APPEARANCE.RACE_HEADS.profile_name(appearance)
	if policy!="":
		_control_label("Race head: "+str(appearance.get("head_family",""))+" ("+gender_selection+")",115,21)
		var families:Array=APPEARANCE.RACE_HEADS.HEAD_OPTIONS.get(policy,[])
		if families.size()>1:
			for i in families.size():
				var family:String=str(families[i])
				var button_width:float=535.0/float(families.size())-7.0
				var button:=_control_button(family,Vector2(44+i*(button_width+9.0),181),Vector2(button_width,55),func():
					appearance["head_family"]=family
					APPEARANCE.RACE_HEADS.enforce(appearance)
					_update_appearance()
					APPEARANCE.save(appearance)
					_show_category("Heads"),str(appearance.get("head_family",""))==family)
				button.name="RaceHeadFamily"+family.replace(" ","")
	else:
		for i in range(APPEARANCE.HEADS.size()):
			var index:int=i
			var available:bool=i==0 or gender_selection=="Female"
			var selected:bool=int(appearance.get("head",0))==i
			var button:=_control_button(str(APPEARANCE.HEADS[i]),Vector2(44,112+i*69),Vector2(545,62),func():
				APPEARANCE.select_head(appearance,index)
				_update_appearance()
				APPEARANCE.save(appearance)
				_show_category("Heads"),selected)
			button.name="HeadStyle%d" % i
			button.disabled=not available
	_head_fit_preset_controls()
	var change_scale:Callable=func(v:float):
		appearance["head_scale"]=v
		if is_instance_valid(model):APPEARANCE.update_head_placement(model,appearance)
		APPEARANCE.save(appearance)
	_psd_adjust_slider("Head Size","HeadSizeSlider",431,APPEARANCE.HEAD_SCALE_MIN,APPEARANCE.HEAD_SCALE_MAX,0.01,float(appearance.get("head_scale",1.0)),"",change_scale)
	_control_label("Head Position",549,24)
	var off:Vector3=appearance.get("head_offset",Vector3.ZERO)
	for axis in range(3):
		var slot:int=axis
		var change:Callable=func(v:float):
			var position:Vector3=appearance.get("head_offset",Vector3.ZERO)
			position[slot]=v
			appearance["head_offset"]=position
			if is_instance_valid(model):APPEARANCE.update_head_placement(model,appearance)
			APPEARANCE.save(appearance)
		_psd_adjust_slider(["X","Y","Z"][axis],"HeadAxisSlider%d" % axis,601+axis*105,-APPEARANCE.HEAD_OFFSET_LIMIT,APPEARANCE.HEAD_OFFSET_LIMIT,0.005,off[axis]," m",change)
	_control_label("Head Rotation",938,24)
	var rotation:Vector3=appearance.get("head_rotation",Vector3.ZERO)
	for axis in range(3):
		var slot:int=axis
		var change:Callable=func(v:float):
			var angles:Vector3=appearance.get("head_rotation",Vector3.ZERO)
			angles[slot]=v
			appearance["head_rotation"]=angles
			if is_instance_valid(model):APPEARANCE.update_head_placement(model,appearance)
			APPEARANCE.save(appearance)
		_psd_adjust_slider(["Pitch X","Yaw Y","Roll Z"][axis],"HeadRotationSlider%d" % axis,988+axis*105,-APPEARANCE.HEAD_ROTATION_LIMIT,APPEARANCE.HEAD_ROTATION_LIMIT,1.0,rotation[axis]," deg",change)
	var reset:=_control_button("Reset Head Fit",Vector2(327,1354),Vector2(272,47),func():
		appearance["head_offset"]=Vector3.ZERO
		appearance["head_rotation"]=Vector3.ZERO
		appearance["head_scale"]=1.0
		if is_instance_valid(model):APPEARANCE.update_head_placement(model,appearance)
		APPEARANCE.save(appearance)
		_show_category("Heads"))
	reset.name="HeadResetFit"
	controls.custom_minimum_size.y=1452
	_warning_label.text="Head family is fixed by the race master sheet; XYZ and size fitting remain adjustable." if policy!="" else "Live bone-anchor fitting. Original head remains selectable; test head uses female rig only."

func _head_fit_preset_controls() -> void:
	var attachment := model.find_child("ModularAppearance", true, false) if is_instance_valid(model) else null
	var head := attachment.get_node_or_null("Head") if attachment != null else null
	if head == null: return
	var asset := str(head.get_meta("appearance_asset_path", ""))
	if asset.is_empty(): return
	_control_label("Head Fit Presets", 250, 22)
	var picker := OptionButton.new()
	picker.name = "HeadFitPresets"
	picker.position = Vector2(44, 297)
	picker.size = Vector2(363, 42)
	picker.clip_text = true
	FANTASY.button(picker, 19)
	controls.add_child(picker)
	var load_button := _control_button("Load Fit", Vector2(420, 297), Vector2(169, 42), func():
		var selection := picker.get_selected_id()
		if selection < 0: return
		var selected := picker.get_item_text(picker.selected)
		if not APPEARANCE.load_head_fit_preset(appearance, asset, selected): return
		APPEARANCE.update_head_placement(model, appearance)
		APPEARANCE.save(appearance)
		var scroll := control_scroll.scroll_vertical
		_show_category("Heads")
		var refreshed := controls.get_node("HeadFitPresets") as OptionButton
		for i in refreshed.item_count:
			if refreshed.get_item_text(i) == selected: refreshed.select(i)
		control_scroll.set_deferred("scroll_vertical", scroll)
		_warning_label.text = "Loaded head fit: " + selected)
	load_button.name = "LoadHeadFit"
	_populate_head_fit_presets(picker, load_button, asset)
	var field := LineEdit.new()
	field.name = "HeadFitName"
	field.position = Vector2(44, 349)
	field.size = Vector2(363, 42)
	field.placeholder_text = "Preset name"
	field.max_length = 48
	field.add_theme_font_override("font", FONT)
	field.add_theme_font_size_override("font_size", 19)
	controls.add_child(field)
	var save_button := _control_button("Save Fit", Vector2(420, 349), Vector2(169, 42), func():
		var name := field.text.strip_edges()
		if not APPEARANCE.save_head_fit_preset(appearance, asset, name):
			_warning_label.text = "Enter a preset name, or replace a named fit if the list is full."
			return
		APPEARANCE.save(appearance)
		_populate_head_fit_presets(picker, load_button, asset, name)
		_warning_label.text = "Saved head fit: " + name)
	save_button.name = "SaveHeadFit"

func _populate_head_fit_presets(picker: OptionButton, load_button: Button, asset: String, selected := "") -> void:
	picker.clear()
	var names: Array = APPEARANCE.head_fit_presets(appearance, asset).keys()
	names.sort()
	for name in names:
		picker.add_item(str(name))
		if name == selected: picker.select(picker.item_count - 1)
	load_button.disabled = names.is_empty()
	picker.disabled = names.is_empty()
	if names.is_empty(): picker.add_item("No saved fits for this head")

func _ear_controls() -> void:
	var label:=_control_label("Ear Style",46,26)
	label.position.x=40
	_psd_style_row("ear",APPEARANCE.EARS,101)
	_psd_position_sliders("ear",248)
	_control_label("Ear Rotation",715,24)
	var angles:Vector3=appearance.get("ear_rotation",Vector3.ZERO)
	for axis in range(3):
		var idx:int=axis
		var changed:Callable=func(v:float):
			var rotation:Vector3=appearance.get("ear_rotation",Vector3.ZERO)
			rotation[idx]=v
			appearance["ear_rotation"]=rotation
			if is_instance_valid(model):APPEARANCE.update_ear_placement(model,appearance)
			APPEARANCE.save(appearance)
		var slider:=_psd_adjust_slider(["Pitch X","Yaw Y","Roll Z"][axis],"EarRotationSlider%d" % axis,765+float(axis)*108,-APPEARANCE.EAR_ROTATION_LIMIT,APPEARANCE.EAR_ROTATION_LIMIT,1.0,angles[axis],"┬░",changed)
		var readout:=controls.get_node_or_null("EarRotationSlider%dValue" % axis)
		if readout!=null:readout.name="EarRotation%d" % axis
	var reset:=_control_button("Reset Rotation",Vector2(332,1100),Vector2(273,41),func():
		_reset_ear_rotation()
		_show_category("Ears"))
	reset.name="EarResetRotation"
	_psd_size_slider("ear",1160)
	var change_spacing:Callable=func(v:float):
		appearance["ear_spacing"]=v
		if is_instance_valid(model):APPEARANCE.update_ear_placement(model,appearance)
		APPEARANCE.save(appearance)
	var slider:=_psd_adjust_slider("Ear Spacing","EarSliderear_spacing",1265,APPEARANCE.EAR_SPACING_MIN,APPEARANCE.EAR_SPACING_MAX,0.01,float(appearance.get("ear_spacing",1.0)),"",change_spacing)
	controls.custom_minimum_size.y=1410
	_warning_label.text="Fit is saved independently for each ear style."

func _reset_ear_rotation() -> void:
	appearance["ear_rotation"]=Vector3.ZERO
	if is_instance_valid(model):APPEARANCE.update_ear_placement(model,appearance)
	APPEARANCE.save(appearance)

# The original race-head assets have no painted facial material. Offer two
# optional saved pigment controls instead of forcing a single facial color.
func _facial_color_controls(key:String,title:String,default_color:Color) -> void:
	_control_label(title,51,27)
	var uses_face_texture := is_instance_valid(model) and APPEARANCE._quad_variant(model) != ""
	if uses_face_texture:
		_control_label("Color is supplied by the face texture.", 116, 20)
	var picker:=ColorPickerButton.new()
	picker.name="EyeColorPicker" if key=="eye_color" else "LipColorPicker"
	picker.position=Vector2(62,207)
	picker.size=Vector2(520,72)
	picker.text="Choose "+title
	picker.disabled = uses_face_texture
	picker.color=APPEARANCE.face_color(appearance,key,default_color)
	picker.edit_alpha=false
	picker.add_theme_font_override("font",FONT)
	picker.add_theme_font_size_override("font_size",23)
	picker.add_theme_stylebox_override("normal",_style(false))
	picker.add_theme_stylebox_override("hover",_style(true))
	picker.color_changed.connect(func(color:Color):
		appearance[key]=color
		if is_instance_valid(model):APPEARANCE.update_skin_color(model,appearance)
		APPEARANCE.save(appearance))
	controls.add_child(picker)
	_warning_label.text="Color controls apply to the new racial heads. The original textured Goblin head retains its authored facial detail."

func _skin_color_controls() -> void:
	_control_label("Skin Tone",51,27)
	var hint:=_control_label("Six race colors  ΓÇó  Two custom colors",108,19)
	hint.position.x=39
	var active:int=clampi(int(appearance.get("skin_slot",6)),0,7)
	var custom:Array=appearance.get("custom_skin",APPEARANCE.DEFAULT_CUSTOM_SKIN.duplicate())
	for i in range(8):
		var index:int=i
		var x:float=34.0+float(i%4)*148.0
		var y:float=170.0+float(int(i/4))*150.0
		var is_custom:bool=i>=6
		var race_tones:Array=RACES.tones(str(appearance.get("race","")),str(appearance.get("subrace","")))
		var has_race:bool=race_tones.size()==6
		var tile:=_control_button("",Vector2(x,y),Vector2(135,130),func():
			if index<6 and has_race:
				appearance["skin_slot"]=index
				appearance["skin_color"]=race_tones[index]
			elif index>=6:
				APPEARANCE.select_skin(appearance,index)
			else:
				return
			if is_instance_valid(model):APPEARANCE.update_skin_color(model,appearance)
			APPEARANCE.save(appearance)
			_show_category("Skin Tone"),active==i)
		tile.name="SkinSlot%d" % i
		tile.add_theme_stylebox_override("disabled",_style(false))
		tile.disabled=not (is_custom or has_race)
		var color:Color=custom[i-6] if is_custom else race_tones[i] if has_race else APPEARANCE.PRESET_SKIN_COLORS[i]
		var swatch:=ColorRect.new()
		swatch.color=color
		swatch.position=Vector2(25,12)
		swatch.size=Vector2(86,69)
		swatch.mouse_filter=Control.MOUSE_FILTER_IGNORE
		tile.add_child(swatch)
		var desc:=Label.new()
		desc.text=("Custom %d" % (i-5)) if is_custom else ("Race %d" % (i+1))
		desc.position=Vector2(6,89)
		desc.size=Vector2(123,30)
		desc.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
		desc.mouse_filter=Control.MOUSE_FILTER_IGNORE
		FANTASY.label(desc,17)
		tile.add_child(desc)
	_control_label("Edit Selected Custom Color",494,22)
	var picker:=ColorPickerButton.new()
	picker.name="SkinTonePicker"
	picker.position=Vector2(80,546)
	picker.size=Vector2(483,65)
	picker.edit_alpha=false
	picker.text="Select Color"
	picker.color=APPEARANCE.skin_color(appearance)
	picker.add_theme_font_override("font",FONT)
	picker.add_theme_font_size_override("font_size",23)
	picker.add_theme_stylebox_override("normal",_style(false))
	picker.add_theme_stylebox_override("hover",_style(true))
	picker.color_changed.connect(func(color:Color):
		var slot:=maxi(6,int(appearance.get("skin_slot",6)))
		APPEARANCE.update_custom_skin(appearance,slot-6,color)
		if is_instance_valid(model):APPEARANCE.update_skin_color(model,appearance)
		APPEARANCE.save(appearance)
		var swatch:Button=controls.get_node_or_null("SkinSlot%d" % slot)
		if swatch!=null:
			for ch in swatch.get_children():
				if ch is ColorRect:ch.color=color)
	controls.add_child(picker)
	# Texture mode is independent of the original tone presets and saved per player.
	var fur_toggle:=CheckBox.new()
	fur_toggle.name="SkinFurToggle"
	var fur_controlled:bool=APPEARANCE.RACE_HEADS.profile_name(appearance)!=""
	fur_toggle.text="Fur from Race Sheet" if fur_controlled else "Use Fur Texture"
	fur_toggle.position=Vector2(61,660)
	fur_toggle.size=Vector2(522,56)
	fur_toggle.button_pressed=bool(appearance.get("fur_enabled",false))
	fur_toggle.disabled=fur_controlled
	fur_toggle.toggled.connect(func(enabled:bool):
		appearance["fur_enabled"]=enabled
		if is_instance_valid(model):APPEARANCE.update_fur(model,appearance)
		APPEARANCE.save(appearance))
	controls.add_child(fur_toggle)
	_control_label("Fur Color",731,22)
	var fur_picker:=ColorPickerButton.new()
	fur_picker.name="SkinFurColorPicker"
	fur_picker.position=Vector2(80,785)
	fur_picker.size=Vector2(483,61)
	fur_picker.edit_alpha=false
	fur_picker.text="Choose Fur Color"
	fur_picker.color=APPEARANCE.fur_color(appearance)
	fur_picker.disabled=fur_controlled
	fur_picker.add_theme_font_override("font",FONT)
	fur_picker.add_theme_font_size_override("font_size",23)
	fur_picker.add_theme_stylebox_override("normal",_style(false))
	fur_picker.add_theme_stylebox_override("hover",_style(true))
	fur_picker.color_changed.connect(func(color:Color):
		appearance["fur_color"]=color
		if is_instance_valid(model):APPEARANCE.update_fur(model,appearance)
		APPEARANCE.save(appearance))
	controls.add_child(fur_picker)
	var fur_density:=_control_label("Fur Detail Scale",868,20)
	fur_density.position.x=73
	var fur_slider:=HSlider.new()
	fur_slider.name="SkinFurTilingSlider"
	fur_slider.position=Vector2(90,925)
	fur_slider.size=Vector2(460,38)
	fur_slider.min_value=2
	fur_slider.max_value=40
	fur_slider.step=1
	fur_slider.value=float(appearance.get("fur_tiling",APPEARANCE.DEFAULT_FUR_TILING))
	fur_slider.value_changed.connect(func(value:float):
		appearance["fur_tiling"]=value
		if is_instance_valid(model):APPEARANCE.update_fur(model,appearance)
		APPEARANCE.save(appearance))
	controls.add_child(fur_slider)
	_control_label("Fur Depth",995,20)
	var depth_slider:=HSlider.new()
	depth_slider.name="SkinFurDepthSlider"
	depth_slider.position=Vector2(90,1055)
	depth_slider.size=Vector2(460,38)
	depth_slider.min_value=0.0
	depth_slider.max_value=2.0
	depth_slider.step=0.05
	depth_slider.value=float(appearance.get("fur_depth",APPEARANCE.DEFAULT_FUR_DEPTH))
	depth_slider.value_changed.connect(func(value:float):
		appearance["fur_depth"]=value
		if is_instance_valid(model):APPEARANCE.update_fur(model,appearance)
		APPEARANCE.save(appearance))
	controls.add_child(depth_slider)
	var layer_configs=[
		["fur_under_length","Undercoat Length",1120,0.015,0.00025],
		["fur_under_density","Undercoat Density",1237,1.0,0.02],
		["fur_guard_length","Guard-Hair Length",1354,0.14,0.001],
		["fur_guard_density","Guard-Hair Density",1471,1.0,0.02]]
	for config in layer_configs:
		var key:String=config[0]
		_control_label(config[1],config[2],20)
		var slider:=HSlider.new()
		slider.name="Skin"+key.to_pascal_case()+"Slider"
		slider.position=Vector2(90,float(config[2])+58.0)
		slider.size=Vector2(460,36)
		slider.min_value=0.0
		slider.max_value=float(config[3])
		slider.step=float(config[4])
		slider.value=float(appearance.get(key,0.5))
		slider.value_changed.connect(func(value:float):
			appearance[key]=value
			if is_instance_valid(model):APPEARANCE.update_fur(model,appearance)
			APPEARANCE.save(appearance))
		controls.add_child(slider)
	# Pattern overlays are a separate skinned PBR draw pass; fur and its original
	# source masks remain independent and unmodified.
	_control_label("Skin Pattern",1650,26)
	var pattern_select:=OptionButton.new()
	pattern_select.name="SkinPatternPicker"
	pattern_select.position=Vector2(80,1708)
	pattern_select.size=Vector2(483,57)
	for name in APPEARANCE.SKIN_PATTERN_NAMES:pattern_select.add_item(name)
	pattern_select.select(clampi(int(appearance.get("skin_pattern",0)),0,APPEARANCE.SKIN_PATTERN_NAMES.size()-1))
	pattern_select.item_selected.connect(func(i:int):
		appearance["skin_pattern"]=i
		if is_instance_valid(model):APPEARANCE.update_skin_pattern(model,appearance)
		APPEARANCE.save(appearance))
	controls.add_child(pattern_select)
	_control_label("Secondary Pattern Color",1783,21)
	var pattern_color:=ColorPickerButton.new()
	pattern_color.name="SkinPatternColorPicker"
	pattern_color.position=Vector2(80,1834)
	pattern_color.size=Vector2(483,56)
	pattern_color.edit_alpha=false
	pattern_color.text="Choose Pattern Color"
	pattern_color.color=appearance.get("skin_pattern_color",Color("#2e241e"))
	pattern_color.add_theme_font_override("font",FONT)
	pattern_color.add_theme_font_size_override("font_size",22)
	pattern_color.add_theme_stylebox_override("normal",_style(false))
	pattern_color.color_changed.connect(func(value:Color):
		appearance["skin_pattern_color"]=value
		if is_instance_valid(model):APPEARANCE.update_skin_pattern(model,appearance)
		APPEARANCE.save(appearance))
	controls.add_child(pattern_color)
	var specs=[
		["skin_pattern_scale","Pattern Size / Frequency",1930,0.25,15.0,0.05],
		["skin_pattern_coverage","Pattern Coverage",2045,0.0,1.0,0.01],
		["skin_pattern_softness","Edge Softness",2160,0.005,0.35,0.005],
		["skin_pattern_intensity","Pattern Intensity",2275,0.0,1.0,0.01],
		["skin_pattern_seed","Pattern Placement Seed",2390,0.0,999.0,1.0]]
	for spec in specs:
		var key:String=spec[0]
		_control_label(str(spec[1]),int(spec[2]),19)
		var slider:=HSlider.new()
		slider.name="Skin"+key.to_pascal_case()+"Slider"
		slider.position=Vector2(90,float(spec[2])+54.0)
		slider.size=Vector2(460,38)
		slider.min_value=float(spec[3])
		slider.max_value=float(spec[4])
		slider.step=float(spec[5])
		slider.value=float(appearance.get(key,0.0))
		slider.value_changed.connect(func(value:float):
			appearance[key]=value
			if is_instance_valid(model):APPEARANCE.update_skin_pattern(model,appearance)
			APPEARANCE.save(appearance))
		controls.add_child(slider)
	controls.custom_minimum_size.y=2535
	_warning_label.text="Patterns follow the original skinned mesh; fur remains independent."



func _body_psd_controls() -> void:
	# The exact separate PSD icon/slider layers remain dynamic Godot controls.
	# All user-supplied source bones remain intact when switching model gender.
	for sex in ["Male","Female"]:
		var x:float=220.0 if sex=="Male" else 365.0
		var b:=_control_button("",Vector2(x,42),Vector2(92,95),func():
			APPEARANCE.switch_gender(appearance,sex)
			gender_selection=sex
			APPEARANCE.save(appearance)
			_refresh_model()
			_show_category("Body"),gender_selection==sex)
		b.name="Gender"+sex
		# The PSD icons already include complete decorative borders. Do not
		# draw a second offset button frame around them.
		for state in ["normal","hover","pressed","focus","disabled"]:
			b.add_theme_stylebox_override(state,StyleBoxEmpty.new())
		var glyph:=TextureRect.new()
		glyph.name="OriginalGenderArtwork"
		glyph.texture=gender_art[sex]
		glyph.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
		glyph.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		glyph.custom_minimum_size=Vector2.ZERO
		glyph.position=Vector2.ZERO
		glyph.size=b.size
		glyph.mouse_filter=Control.MOUSE_FILTER_IGNORE
		glyph.modulate=Color("#ffd08a") if gender_selection==sex else Color.WHITE
		b.add_child(glyph)
	for i in range(3):
		var key:String=["height","frame","weight"][i]
		var caption:String=["Height","Frame","Weight"][i]
		var low:float=[30.0,0.25,40.0][i]
		var high:float=[120.0,2.0,300.0][i]
		var current:float=[selected_height_inches,float(appearance.get("frame_scale",1.0)),selected_weight_lb][i]
		var y:float=185.0+float(i)*151.0
		var heading:=_control_label(caption,y,21)
		heading.position.x=87
		heading.size.x=370
		var kind:String="girth" if i==2 else key
		var icon_path:String=PSD_ROOT+kind+"_icon.png"
		_tex(_load_image(icon_path),Vector2(43,y+38),Vector2(72,72),controls)
		var rail:=_tex(slider_art[key],Vector2(127,y+42),Vector2(358,66),controls)
		_tex(value_box_tex,Vector2(517,y+34),Vector2(89,89),controls)
		var value:=_control_label("",y+54,20)
		value.name="PSD"+key.capitalize()+"Value"
		value.position.x=516
		value.size=Vector2(92,50)
		value.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
		var slider:=HSlider.new()
		slider.name="PSD"+key.capitalize()+"Slider"
		slider.position=Vector2(158,y+47)
		slider.size=Vector2(288,58)
		slider.min_value=low
		slider.max_value=high
		slider.step=1.0 if i!=1 else 0.01
		slider.value=current
		for part in ["slider","grabber_area","grabber_area_highlight"]:
			slider.add_theme_stylebox_override(part,StyleBoxEmpty.new())
		slider.add_theme_icon_override("grabber",_load_image(PSD_ROOT+["height_marker.png","frame_marker.png","girth_marker.png"][i]))
		slider.add_theme_icon_override("grabber_highlight",_load_image(PSD_ROOT+["height_marker.png","frame_marker.png","girth_marker.png"][i]))
		controls.add_child(slider)
		_add_slider_ends(rail,slider)
		var update:Callable=func(v:float):
			match key:
				"height":
					selected_height_inches=v
					appearance["height_scale"]=clampf(v/68.0,APPEARANCE.BODY_HEIGHT_MIN,APPEARANCE.BODY_HEIGHT_MAX)
					value.text="%d' %d\u2033" % [roundi(v)/12,roundi(v)%12]
				"frame":
					appearance["frame_scale"]=v
					value.text="%.2f" % v
				"weight":
					selected_weight_lb=v
					appearance["weight_scale"]=clampf(v/145.0,APPEARANCE.BODY_WEIGHT_MIN,APPEARANCE.BODY_WEIGHT_MAX)
					value.text="%d lb" % roundi(v)
			_update_model_scale()
		slider.value_changed.connect(update)
		slider.value_changed.connect(func(_new_value:float):APPEARANCE.save(appearance))
		update.call(current)
		if i<2:
			_tex(_load_image(PSD_ROOT+"header_emblem.png"),Vector2(245,y+121),Vector2(190,26),controls)
	_warning_label.text="Your supplied male or female model; hair, beard and ear fits save separately."

## The same fixed ornate frame serves Race and Appearance pages.
func _show_category(category:String) -> void:
	active_page="Appearance"
	_race_header.text="Appearance"
	_race_menu.visible=false
	for c in category_controls.values():c.visible=true
	active_category=category
	for name in category_controls.keys():
		category_controls[name].add_theme_stylebox_override("normal",_style(name==category,"category"))
	_clear_controls()
	_warning_label.text=""
	for panel in body_panels:panel.visible=category=="Body"
	category_panel.visible=category!="Body"
	match category:
		"Body":
			_body_psd_controls()
		"Skin Tone":
			_skin_color_controls()
		"Makeup":
			_facial_color_controls("lip_color","Lip Color",APPEARANCE.DEFAULT_LIP_COLOR)
		"Eye Color":
			_facial_color_controls("eye_color","Eye Color",APPEARANCE.DEFAULT_EYE_COLOR)
		"Heads":
			_head_controls()
		"Hair":
			_hair_beard_controls("hair")
		"Beard":
			_hair_beard_controls("beard")
		"Ears":
			_ear_controls()
		_:
			_control_label(category,50,27)
			_warning_label.text=category+" controls need compatible supplied textures or morph targets; no unsupported changes are applied."
	FANTASY.style_tree(controls)

func _select_page(page:String) -> void:
	_page_menu.hide()
	if page=="Appearance":
		_show_category(active_category)
	elif page=="Race" or page=="Subrace":
		_show_race_page()
	else:
		active_page=page
		_race_header.text=page
		_race_menu.visible=false
		for c in category_controls.values():c.visible=false
		_clear_controls()
		_warning_label.text=""
		for panel in body_panels:panel.visible=false
		category_panel.visible=true
		if page=="Class":_show_class_page()
		elif page=="Background":_show_background_page()
		elif page=="Equipment":_show_equipment_page()
		elif page=="Abilities":_show_abilities_page()
		elif page=="Proficiencies":
			_proficiency_category=""
			_show_proficiencies_page()
		elif page=="Review":_show_review_page()
		else:
			_control_label(page,50,27)
			_warning_label.text=page+" will be restored in a later character-creation pass."
	if is_instance_valid(_next_button):
		_next_button.text="Create Character" if page=="Review" else "Next"
	for name in page_controls.keys():
		page_controls[name].add_theme_stylebox_override("normal",_style(name==page or page=="Subrace" and name=="Race","tab"))

func _build_race_menu() -> void:
	_race_menu=ScrollContainer.new()
	_race_menu.name="RaceListScroll"
	_race_menu.position=Vector2(55,313)
	_race_menu.size=Vector2(321,470)
	_race_menu.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED
	_race_menu.vertical_scroll_mode=ScrollContainer.SCROLL_MODE_AUTO
	_race_menu.visible=false
	_ui_root.add_child(_race_menu)
	_style_scrollbar(_race_menu.get_v_scroll_bar())
	var list:=VBoxContainer.new()
	list.name="RaceList"
	list.custom_minimum_size.x=299
	list.add_theme_constant_override("separation",4)
	_race_menu.add_child(list)
	for race in RACES.races():
		var race_name:String=str(race)
		var b:=Button.new()
		b.name="Race"+race_name.replace("-","")
		b.text=race_name
		b.custom_minimum_size=Vector2(290,48)
		FANTASY.button(b,20)
		b.add_theme_stylebox_override("normal",_style(false,"category"))
		b.add_theme_stylebox_override("hover",_style(true,"category"))
		b.add_theme_stylebox_override("pressed",_style(true,"category"))
		b.pressed.connect(func():_choose_race(race_name))
		list.add_child(b)

func _race_key(race:String,subrace:String) -> String:
	return race+"|"+subrace

func _remember_race() -> void:
	var race:String=str(appearance.get("race",""))
	if race=="":return
	var subrace:String=str(appearance.get("subrace",""))
	var states:Dictionary=appearance.get("race_saved_states",{})
	states[_race_key(race,subrace)]={
		"height_scale":appearance.get("height_scale",1.0),
		"frame_scale":appearance.get("frame_scale",1.0),
		"weight_scale":appearance.get("weight_scale",1.0),
		"skin_color":appearance.get("skin_color",Color.WHITE),
		"skin_slot":appearance.get("skin_slot",6),
		"ears":appearance.get("ears",0),
		"head_family":appearance.get("head_family",""),
		"fur_color":appearance.get("fur_color",APPEARANCE.DEFAULT_FUR_COLOR)
	}
	appearance["race_saved_states"]=states
	var last_subrace:Dictionary=appearance.get("race_last_subrace",{})
	last_subrace[race]=subrace
	appearance["race_last_subrace"]=last_subrace

func _choose_race(race:String) -> void:
	if not RACES.GROUPS.has(race):return
	if str(appearance.get("race",""))==race:
		_show_race_page()
		return
	var subs:Array=RACES.subraces(race)
	var last_subrace:Dictionary=appearance.get("race_last_subrace",{})
	var previous:String=str(last_subrace.get(race,""))
	var selected:String=previous if previous in subs else str(subs[0]) if not subs.is_empty() else ""
	_apply_race_choice(race,selected)

func _choose_subrace(subrace:String) -> void:
	var race:String=str(appearance.get("race",""))
	if not (subrace in RACES.subraces(race)):return
	if str(appearance.get("subrace",""))==subrace:return
	_apply_race_choice(race,subrace)

func _apply_race_choice(race:String,subrace:String) -> void:
	var effective:Dictionary=RACES.profile(race,subrace)
	if effective.is_empty():return
	_remember_race()
	var saved_states:Dictionary=appearance.get("race_saved_states",{})
	var key:String=_race_key(race,subrace)
	var chosen:Dictionary=RACES.roll(race,subrace,_race_rng)
	if saved_states.has(key):
		chosen.merge((saved_states[key] as Dictionary),true)
	APPEARANCE.select_ears(appearance,int(chosen["ears"]))
	for part in ["height_scale","frame_scale","weight_scale","skin_color","skin_slot","head_family","fur_color"]:
		appearance[part]=chosen[part]
	appearance["race"]=race
	appearance["subrace"]=subrace
	_racial_choices=CHAR_PROFILE.default_choices(RACIAL_RULES.profile(race,subrace))
	APPEARANCE.RACE_HEADS.enforce(appearance)
	_preview_auto_frame=true
	selected_height_inches=clampf(float(appearance["height_scale"])*68.0,30.0,120.0)
	selected_weight_lb=clampf(float(appearance["weight_scale"])*145.0,40.0,300.0)
	_update_model_scale()
	_update_appearance()
	APPEARANCE.save(appearance)
	_show_race_page()

func _show_race_page() -> void:
	active_page="Race"
	_race_header.text="Race"
	_race_menu.visible=true
	for c in category_controls.values():c.visible=false
	for panel in body_panels:panel.visible=false
	category_panel.visible=true
	_clear_controls()
	var race:String=str(appearance.get("race",""))
	var subrace:String=str(appearance.get("subrace",""))
	var list:VBoxContainer=_race_menu.get_node("RaceList")
	for button in list.get_children():
		if button is Button:
			var is_selected:bool=button.text==race
			button.add_theme_stylebox_override("normal",_style(is_selected,"category"))
			button.modulate=Color("#ffc07a") if is_selected else Color.WHITE
			button.add_theme_color_override("font_color",Color("#ffe7bb") if is_selected else TEXT)
	if race=="":
		_control_label("Choose a Race",52,28)
		_control_label("Select a race to generate its appearance.",152,20)
		_warning_label.text="Height and skin tone are randomized within the selected profile."
		return
	var subs:Array=RACES.subraces(race)
	_control_label("Subrace" if not subs.is_empty() else "Race Profile",52,28)
	if subs.is_empty():
		_draw_race_profile(race,"",121)
	else:
		for i in range(subs.size()):
			var pick:String=str(subs[i])
			var label:String=pick+("  !" if RACES.incomplete(pick) else "")
			var b:=_control_button(label,Vector2(47,115+i*68),Vector2(535,60),func():_choose_subrace(pick),pick==subrace)
			b.name="Subrace"+pick.replace("-","").replace(" ","")
		_draw_race_profile(race,subrace,122+68*subs.size())
	var details:Dictionary=RACES.profile(race,subrace)
	if details.is_empty():_warning_label.text="Choose a subrace."
	elif RACES.incomplete(subrace):_warning_label.text="! Incomplete subrace appearance; using "+race+" values."
	else:_warning_label.text="Race appearance from the supplied sheet; refine it in Appearance."
	FANTASY.style_tree(controls)

func _choose_race_skin_slot(index:int)->void:
	var tones:Array=RACES.tones(str(appearance.get("race","")),str(appearance.get("subrace","")))
	if index<0 or index>=tones.size():return
	appearance["skin_slot"]=index
	appearance["skin_color"]=tones[index]
	if is_instance_valid(model):APPEARANCE.update_skin_color(model,appearance)
	APPEARANCE.save(appearance)
	_show_race_page()

func _draw_race_profile(race:String,subrace:String,y:float) -> void:
	var data:Dictionary=RACES.profile(race,subrace)
	if data.is_empty():return
	var min_inches:int=int(data["height_min"])
	var max_inches:int=int(data["height_max"])
	var range_label:String="Height %d'%d\"ΓÇô%d'%d\"  |  Weight %d lb  |  Frame %.2f" % [
		mini(10,min_inches/12),min_inches%12,mini(10,max_inches/12),max_inches%12,int(data["weight_lb"]),float(data["frame"])]
	var label:=_control_label(range_label,y,17)
	label.position.x=39
	label.size.x=568
	var ear_label:=_control_label("Ears: "+str(data["ear_style"]),y+38,18)
	ear_label.position.x=39
	var tones:Array=RACES.tones(race,subrace)
	for i in range(tones.size()):
		var index:int=i
		var selected:bool=int(appearance.get("skin_slot",-1))==index
		var tile:=_control_button("",Vector2(43+i*91,y+83),Vector2(73,40),func():_choose_race_skin_slot(index),selected)
		tile.name="RaceSkinSlot%d" % index
		tile.tooltip_text="Choose skin color %d for %s" % [index+1,race]
		var swatch:=ColorRect.new()
		swatch.color=tones[i]
		swatch.position=Vector2(5,5)
		swatch.size=Vector2(63,30)
		swatch.mouse_filter=Control.MOUSE_FILTER_IGNORE
		tile.add_child(swatch)
	var stats:=_control_label(RACIAL_RULES.summary(race,subrace),y+142,17)
	stats.position.x=39
	stats.size.x=568
	var racial:Dictionary=RACIAL_RULES.profile(race,subrace)
	var profs:Array=[]
	for skill in racial.get("skills",[]):profs.append(str(skill))
	for weapon in racial.get("weapons",[]):profs.append(str(weapon).replace("_"," ").capitalize())
	if not profs.is_empty():
		var line:=_control_label("Training: "+", ".join(profs),y+172,16)
		line.position.x=39
		line.size.x=568
	controls.custom_minimum_size.y=maxf(618.0,y+228.0)

func _bounds(node:Node3D,parent:Transform3D) -> Vector2:
	var t:=parent*node.transform
	var low:=INF
	var high:=-INF
	if node is MeshInstance3D and node.mesh!=null:
		var aabb:AABB=node.get_aabb()
		for i in range(8):
			var y:float=(t*aabb.get_endpoint(i)).y
			low=minf(low,y)
			high=maxf(high,y)
	for child in node.get_children():
		if child is Node3D:
			var b:=_bounds(child,t)
			low=minf(low,b.x)
			high=maxf(high,b.y)
	return Vector2(low,high)

func _refresh_model() -> void:
	var yaw:=0.0
	if is_instance_valid(model):
		yaw=model.rotation.y
		model.queue_free()
	_preview_auto_frame=true
	var original:String=str(ORIGINAL_WORKSHOP_MODELS.get(_origin_handoff_id,""))
	_original_workshop_model=not original.is_empty()
	var path:=original if _original_workshop_model else WEARABLE.asset("male_no_race" if gender_selection=="Male" else WEARABLE.MODELS[0])
	if not ResourceLoader.exists(path):return
	model=(load(path) as PackedScene).instantiate()
	model_root.add_child(model)
	if not _original_workshop_model:WEARABLE.apply(model,false)
	var b:=_bounds(model,Transform3D.IDENTITY)
	if is_finite(b.x) and b.y>b.x:
		model_base_scale=(68.0*0.0254)/(b.y-b.x)
		model_bottom=b.x
	model.rotation.y=yaw
	_update_model_scale()
	_update_appearance()

func _update_model_scale() -> void:
	if not is_instance_valid(model):return
	var scale_factor:Vector3=APPEARANCE.body_scale(appearance)
	model.scale=scale_factor*model_base_scale
	model.position.y=-model_bottom*model.scale.y
	if is_instance_valid(platform):
		var footprint:=maxf(0.55*scale_factor.y,0.75*maxf(scale_factor.x,scale_factor.z))
		var factor:=footprint/maxf(0.001,maxf(platform_bounds.size.x,platform_bounds.size.z))
		platform.scale=Vector3(factor,0.10/maxf(0.001,platform_bounds.size.y),factor)
		var center:=platform_bounds.get_center()
		platform.position=-Vector3(center.x,platform_bounds.end.y,center.z)*platform.scale
	_fit_preview()

func _mesh_bounds(root:Node3D) -> AABB:
	var bounds:=AABB()
	var first:=true
	for child in root.find_children("*","MeshInstance3D",true,false):
		var mesh:=child as MeshInstance3D
		if mesh.mesh==null or not mesh.is_visible_in_tree():continue
		var part: AABB=(root.global_transform.affine_inverse()*mesh.global_transform)*mesh.get_aabb()
		bounds=part if first else bounds.merge(part)
		first=false
	return bounds

func _fit_preview() -> void:
	if not is_instance_valid(camera) or not is_instance_valid(model):return
	ruler.queue_redraw()
	if not _preview_auto_frame:return
	var bounds:=model.transform*_mesh_bounds(model)
	bounds=bounds.merge(platform.transform*platform_bounds)
	var aspect:=_preview.size.x/maxf(1.0,_preview.size.y)
	camera.size=maxf(0.48,maxf(bounds.size.y*1.15,bounds.size.x*1.35/maxf(0.1,aspect)))
	_preview_camera_height=bounds.get_center().y
	_preview_camera_target_height=_preview_camera_height
	_position_preview_camera()

func _position_preview_camera() -> void:
	camera.position.y=_preview_camera_height
	camera.look_at(Vector3(0,_preview_camera_target_height,0))
	ruler.queue_redraw()

func _draw_ruler() -> void:
	if not is_instance_valid(camera):return
	var height:=ruler.size.y
	var unit:=height*0.0254/camera.size
	if height<24.0 or unit<=0.0:return
	var zero:=height*0.5+camera.position.y*height/camera.size
	var start:=maxi(0,ceili((zero-height+12.0)/unit))
	var stop:=floori((zero-12.0)/unit)
	var x:=ruler.size.x*0.10
	ruler.draw_line(Vector2(x,12),Vector2(x,clampf(zero,12.0,height-12.0)),GOLD,1.5)
	for inch in range(start,stop+1):
		var foot:=inch%12==0
		if not foot and inch%6!=0 and unit<5.0:continue
		var y:=zero-inch*unit
		var length:=14.0 if foot else (9.0 if inch%6==0 else 4.0)
		ruler.draw_line(Vector2(x,y),Vector2(x+length,y),GOLD,1.5)
		if foot:ruler.draw_string(ThemeDB.fallback_font,Vector2(x+18,y+5),"%d ft"%floori(inch/12.0),HORIZONTAL_ALIGNMENT_LEFT,-1,15,TEXT)
	var marker:=zero-selected_height_inches*unit
	if marker>=12.0 and marker<=height-12.0:
		var inches:=roundi(selected_height_inches)
		ruler.draw_line(Vector2(x-8,marker),Vector2(x+17,marker),TEXT,2.0)
		ruler.draw_string(ThemeDB.fallback_font,Vector2(x+20,marker-8),"%d ft %d in"%[floori(inches/12.0),inches%12],HORIZONTAL_ALIGNMENT_LEFT,-1,17,TEXT)

func _update_appearance() -> void:
	if not is_instance_valid(model):return
	if not _original_workshop_model:APPEARANCE.apply(model,appearance)
	_fit_preview()

func _rotate(amount:float) -> void:
	if is_instance_valid(model):model.rotation.y+=amount

func _zoom(factor:float) -> void:
	_preview_auto_frame=false
	if is_instance_valid(camera):
		camera.size=clampf(camera.size*factor,0.48,5.0)
		ruler.queue_redraw()

func _adjust_camera_height(dy:float) -> void:
	_preview_auto_frame=false
	_preview_camera_height=clampf(_preview_camera_height+dy*0.008,-0.5,4.5)
	_preview_camera_target_height=_preview_camera_height
	if is_instance_valid(camera):_position_preview_camera()

func _handle_preview(event:InputEvent) -> void:
	if event is InputEventScreenTouch:
		if event.pressed:_preview_touches[event.index]=event.position
		else:_preview_touches.erase(event.index)
	elif event is InputEventScreenDrag:
		if not _preview_touches.has(event.index):return
		if _preview_touches.size()==1:
			_preview_touches[event.index]=event.position
			_rotate(event.relative.x*0.012)
		elif _preview_touches.size()==2:
			var ids:Array=_preview_touches.keys()
			var old_a:Vector2=_preview_touches[ids[0]]
			var old_b:Vector2=_preview_touches[ids[1]]
			var previous_distance:float=old_a.distance_to(old_b)
			_preview_touches[event.index]=event.position
			var next_a:Vector2=_preview_touches[ids[0]]
			var next_b:Vector2=_preview_touches[ids[1]]
			var next_distance:float=next_a.distance_to(next_b)
			if previous_distance>8.0 and next_distance>8.0:
				_zoom(previous_distance/next_distance)
			_adjust_camera_height(-event.relative.y*0.5)
	elif event is InputEventMouseMotion:
		if OS.has_feature("mobile") or OS.has_feature("web_android"):return
		if Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT):
			_adjust_camera_height(-event.relative.y)
		elif Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT):
			_rotate(event.relative.x*0.012)
	elif event is InputEventMouseButton and event.pressed:
		if event.button_index==MOUSE_BUTTON_WHEEL_UP:_zoom(0.9)
		if event.button_index==MOUSE_BUTTON_WHEEL_DOWN:_zoom(1.1)

func _advance_creation_page()->void:
	if active_page=="Review":
		_finish()
		return
	var current:int=PAGES.find(active_page)
	_select_page(str(PAGES[clampi(current+1,0,PAGES.size()-1)]))

func _previous_creation_page()->void:
	var current:int=PAGES.find(active_page)
	if current<=0:
		cancelled.emit()
		return
	_select_page(str(PAGES[current-1]))

func _finish() -> void:
	var current_racial:Dictionary=RACIAL_RULES.profile(str(appearance.get("race","")),str(appearance.get("subrace","")))
	if not CORE.valid_assignment(_rolled_scores,_assigned_scores):
		_select_page("Abilities")
		_warning_label.text="Roll and assign all six ability scores before proceeding."
		return
	if not CHAR_PROFILE.choices_valid(current_racial,_racial_choices):
		var need_ability:bool=(_racial_choices.get("abilities",[]) as Array).size()!=int(current_racial.get("ability_choice_count",0))
		_select_page("Abilities" if need_ability else "Proficiencies")
		_warning_label.text="Choose racial ability bonuses above." if need_ability else "Finish %s using the category selector above." % _proficiency_category
		return
	# Eligible cantrips and spells are unlocked automatically by class/level;
	# the creator no longer requires learned/prepared spell selections.
	var candidate:Dictionary={"class":_selected_class,"background":_selected_background,
		"class_skills":_class_skills,"fighting_style":_fighting_style,
		"cantrips":_cantrips,"spellbook":_spellbook,"prepared_spells":_prepared_spells}
	var base_skills:Array=current_racial.get("skills",[]).duplicate()
	for skill in _racial_choices.get("skills",[]):
		if skill not in base_skills:base_skills.append(skill)
	candidate["racial_skills"]=base_skills
	candidate["background_skill_replacements"]=_background_replacements
	candidate["race"]=appearance.get("race","")
	candidate["subrace"]=appearance.get("subrace","")
	candidate["choices"]=_racial_choices
	candidate["expertise"]=_expertise
	if not CHAR_PROFILE.expertise_valid(candidate):
		_select_page("Class")
		_warning_label.text="Choose two proficient skills or Thieves' Tools for Expertise."
		return
	if not CHAR_PROFILE.class_choice_valid(candidate):
		_select_page("Proficiencies")
		_warning_label.text="Finish %s using the category selector above." % _proficiency_category
		return
	if _background_languages.size()!=int(CHAR_PROFILE.BACKGROUNDS[_selected_background].get("languages",0)):
		_select_page("Background")
		_warning_label.text="Complete background language choices."
		return
	var computed_equipment:Dictionary={} if _origin_gold_only else CHAR_PROFILE.equipment_from_choices(_selected_class,_equipment_choices,_selected_background)
	if computed_equipment.is_empty() and not _origin_gold_only:
		_select_page("Equipment")
		_warning_label.text="Finish your starting equipment choices."
		return
	_starting_equipment=computed_equipment
	# Every completed New Game receives a fresh persistent identity.
	_profile.set_value("hero","generation","%d-%d" % [Time.get_unix_time_from_system(),_creator_roll_rng.randi()])
	_profile.set_value("hero","equipment_choices",_equipment_choices.duplicate())
	_profile.set_value("hero","class",_selected_class)
	_profile.set_value("hero","background",_selected_background)
	_profile.set_value("hero","class_skills",_class_skills.duplicate())
	_profile.set_value("hero","expertise",_expertise.duplicate())
	_profile.set_value("hero","thieves_cant",_selected_class=="Rogue")
	_profile.set_value("hero","background_skill_replacements",_background_replacements.duplicate())
	_profile.set_value("hero","fighting_style",_fighting_style)
	_profile.set_value("hero","cantrips",_cantrips.duplicate())
	_profile.set_value("hero","spellbook",_spellbook.duplicate())
	_profile.set_value("hero","prepared_spells",_prepared_spells.duplicate())
	_profile.set_value("hero","background_languages",_background_languages.duplicate())
	_profile.set_value("hero","starting_equipment",_starting_equipment.duplicate(true))
	_profile.set_value("hero","origin_id",_origin_handoff_id)
	_profile.set_value("hero","ability_generation_method","origin_point_buy" if _origin_gold_only else "rolled")
	_profile.set_value("hero","name",_hero_name)
	_profile.set_value("hero","model",0)
	_profile.set_value("hero","gender_display",gender_selection)
	_profile.set_value("hero","race",str(appearance.get("race","")))
	_profile.set_value("hero","subrace",str(appearance.get("subrace","")))
	_profile.set_value("hero","rolled_scores",_rolled_scores)
	_profile.set_value("hero","assigned_scores",_assigned_scores)
	_profile.set_value("hero","racial_choices",_racial_choices.duplicate(true))
	_profile.save("user://hero.cfg")
	_remember_race()
	APPEARANCE.save(appearance)
	completed.emit()
	var loader:=get_node_or_null("/root/ForestLoading")
	if loader!=null:
		loader.begin()
		loader.prefetch_assets()
	get_tree().change_scene_to_file("res://world.tscn")
func _reroll_scores()->void:
	_rolled_scores=CORE.roll_scores(_creator_roll_rng)
	_assigned_scores=_rolled_scores.duplicate()
	_show_abilities_page()

func _swap_score(index:int,new_index:int)->void:
	if index==new_index or index<0 or new_index<0 or index>=6 or new_index>=6:return
	var previous:Variant=_assigned_scores[index]
	_assigned_scores[index]=_assigned_scores[new_index]
	_assigned_scores[new_index]=previous
	_show_abilities_page()

func _add_choice(field:String,value:String)->void:
	var values:Array=_racial_choices.get(field,[]).duplicate()
	if value in values:values.erase(value)
	else:values.append(value)
	_racial_choices[field]=values
	var racial:Dictionary=RACIAL_RULES.profile(str(appearance.get("race","")),str(appearance.get("subrace","")))
	if int(racial.get("skill_or_tool_choice_count",0))>0 and field in ["skills","tools"] and value in values:
		_racial_choices["tools" if field=="skills" else "skills"]=[]
	if active_page=="Proficiencies":_show_proficiencies_page()
	else:_show_abilities_page()

func _choice_row(title:String,field:String,options:Array,needed:int,starting_y:float,existing:Array=[])->float:
	var y:float=starting_y
	if needed<=0:return y
	_control_label("%s (%d/%d)" % [title,(_racial_choices.get(field,[]) as Array).size(),needed],y,23)
	y+=44.0
	var chosen:Array=_racial_choices.get(field,[])
	for option in options:
		var name:String=str(option)
		if name in existing:continue
		var selected:bool=name in chosen
		var disabled:bool=not selected and chosen.size()>=needed
		var b:=_control_button(("Selected: " if selected else "Choose: ")+name,Vector2(48,y),Vector2(528,42),func():_add_choice(field,name),selected)
		b.disabled=disabled
		b.add_theme_font_size_override("font_size",18)
		y+=46.0
	return y+12.0

func _show_abilities_page()->void:
	if active_page!="Abilities":return
	_clear_controls()
	_warning_label.text=""
	_control_label("Rolled Ability Scores",18,28)
	if not CORE.valid_assignment(_rolled_scores,_assigned_scores):
		_control_label("Roll all six scores using 4d6, discard lowest.",70,19)
		_control_button("Roll Scores",Vector2(55,135),Vector2(500,62),_reroll_scores)
		return
	_control_button("Reroll Entire Set",Vector2(55,72),Vector2(500,52),_reroll_scores)
	var racial:Dictionary=RACIAL_RULES.profile(str(appearance.get("race","")),str(appearance.get("subrace","")))
	for i in 6:
		var ability:String=str(CORE.ABILITIES[i])
		var y:float=138.0+58.0*i
		var score:int=int(_assigned_scores[i])
		var racial_bonus:int=int(racial.get("bonus",{}).get(ability,0))
		var choices:Array=_racial_choices.get("abilities",[])
		if ability in choices:racial_bonus+=1
		var final_score:int=score+racial_bonus
		_control_label("%s  %d +%d = %d (%+d)" % [ability,score,racial_bonus,final_score,CORE.modifier(final_score)],y,20)
		var popup:=OptionButton.new()
		popup.position=Vector2(390,y)
		popup.size=Vector2(175,44)
		var values:Array=_rolled_scores.duplicate()
		values.sort()
		values.reverse()
		var selected_index:int=0
		for j in values.size():
			var n:int=int(values[j])
			popup.add_item(str(n),j)
			if n==score:selected_index=j
		popup.select(selected_index)
		var ability_index:int=i
		var menu_values:Array=values.duplicate()
		popup.item_selected.connect(func(which:int):
			var selected:int=int(menu_values[which])
			var other_index:int=_assigned_scores.find(selected)
			_swap_score(ability_index,other_index))
		controls.add_child(popup)
	var y:float=510.0
	y=_choice_row("Racial Ability Bonuses","abilities",CORE.ABILITIES.filter(func(a):return not a in racial.get("excluded_ability_choices",[])),int(racial.get("ability_choice_count",0)),y)
	_control_label("Choose other racial training on Proficiencies.",y+12,18)
	controls.custom_minimum_size.y=maxf(620.0,y+100.0)
	FANTASY.style_tree(controls)

func _show_proficiencies_page() -> void:
	if active_page != "Proficiencies": return
	var scroll := control_scroll.scroll_vertical
	_clear_controls()
	_warning_label.text = ""
	var racial: Dictionary = RACIAL_RULES.profile(str(appearance.get("race", "")), str(appearance.get("subrace", "")))
	if racial.is_empty():
		_page_menu.hide()
		_control_label("Choose your race before selecting proficiencies.", 52, 21)
		return

	var categories: Dictionary = {}
	var skills_allowed: Array = CORE.SKILLS.keys()
	skills_allowed.sort()
	var shared_limit := int(racial.get("skill_or_tool_choice_count", 0))
	var skill_limit := shared_limit if shared_limit > 0 else int(racial.get("skill_choice_count", 0))
	var tool_limit := shared_limit if shared_limit > 0 else int(racial.get("tool_choice_count", 0))
	var tools: Array = CHAR_PROFILE.TOOLS if shared_limit > 0 else racial.get("tool_choices", [])
	_add_proficiency_group(categories, "Additional Skills", skills_allowed, _racial_choices.get("skills", []),
		skill_limit, _add_choice, "skills", racial.get("skills", []))
	_add_proficiency_group(categories, "Additional Tools", tools, _racial_choices.get("tools", []),
		tool_limit, _add_choice, "tools", racial.get("tools", []))
	var martial: Array = []
	for name in WEAPON_STATS.RAW.keys():
		if str(WEAPON_STATS.data(str(name)).get("category", "")) == "martial": martial.append(name)
	martial.sort()
	_add_proficiency_group(categories, "Martial Weapon Training", martial, _racial_choices.get("weapons", []),
		int(racial.get("martial_weapon_choice_count", 0)), _add_choice, "weapons", racial.get("weapons", []))
	_add_proficiency_group(categories, "Languages", CHAR_PROFILE.LANGUAGES, _racial_choices.get("languages", []),
		int(racial.get("language_choice_count", 0)), _add_choice, "languages", racial.get("languages", []))

	var racial_skills: Array = racial.get("skills", []).duplicate()
	for skill in _racial_choices.get("skills", []):
		if skill not in racial_skills: racial_skills.append(skill)
	var remaining: Array = CHAR_PROFILE.CLASS_SKILLS.get(_selected_class, []).duplicate()
	for entry in racial_skills: remaining.erase(entry)
	# A racial choice may invalidate a previously chosen class skill. Reopen its slot.
	for entry in _class_skills.duplicate():
		if entry not in remaining: _class_skills.erase(entry)
	_add_proficiency_group(categories, "Class Skills", remaining, _class_skills, 4 if _selected_class=="Rogue" else 2, _toggle_class_skill)
	var duplicate_record := {"class": _selected_class, "background": _selected_background,
		"class_skills": _class_skills, "racial_skills": racial_skills}
	var duplicate_count := CHAR_PROFILE.duplicate_background_skills(duplicate_record).size()
	var alternatives: Array = CORE.SKILLS.keys()
	for entry in racial_skills + _class_skills + CHAR_PROFILE.BACKGROUNDS[_selected_background]["skills"]:
		alternatives.erase(entry)
	# Keep existing valid replacements, but do not strand stale or duplicate choices.
	for entry in _background_replacements.duplicate():
		if entry not in alternatives: _background_replacements.erase(entry)
	while _background_replacements.size() > duplicate_count:
		_background_replacements.pop_back()
	_add_proficiency_group(categories, "Background Skill Replacements", alternatives, _background_replacements,
		duplicate_count, func(name: String): _toggle_list("_background_replacements", name, duplicate_count))

	if categories.is_empty():
		_page_menu.hide()
		_control_label("No proficiency selections required.", 52, 21)
		return
	if not categories.has(_proficiency_category):
		_proficiency_category = str(categories.keys()[0])
		for category in categories:
			var entry: Dictionary = categories[category]
			if not _proficiency_group_complete(category, entry, shared_limit):
				_proficiency_category = category
				break
	var labels: Dictionary = {}
	for category: String in categories:
		var entry: Dictionary = categories[category]
		var count: int = (entry.chosen as Array).size()
		if shared_limit > 0 and category in ["Additional Skills", "Additional Tools"]:
			count = mini(shared_limit, (_racial_choices.get("skills", []) as Array).size() + (_racial_choices.get("tools", []) as Array).size())
		labels[category] = "%s (%d/%d)" % [category, count, int(entry.limit)]
	_set_page_menu(labels, _proficiency_category, _select_proficiency_category)
	var group: Dictionary = categories[_proficiency_category]
	var chosen: Array = group.chosen
	var limit: int = group.limit
	_control_label("%s (%d/%d)" % [_proficiency_category, chosen.size(), limit], 24, 23)
	# Redundant right-side selector keeps every choice accessible even on narrow layouts.
	var category_picker := OptionButton.new()
	category_picker.position = Vector2(48, 71)
	category_picker.size = Vector2(528, 43)
	var category_keys: Array = categories.keys()
	for i in category_keys.size():
		var category_name: String = str(category_keys[i])
		category_picker.add_item(str(labels[category_name]), i)
		if category_name == _proficiency_category: category_picker.select(i)
	category_picker.item_selected.connect(func(index: int): _select_proficiency_category(str(category_keys[index])))
	controls.add_child(category_picker)
	FANTASY.button(category_picker, 18)
	var y := 136.0
	if shared_limit > 0 and group.field in ["skills", "tools"]:
		_control_label("Select one skill or one tool.", y, 18)
		y += 42.0
	var options: Array = group.options
	var choose: Callable = group.choose
	for i in options.size():
		var name := str(options[i])
		var selected := name in chosen
		var button := _control_button(name, Vector2(48 + (i % 2) * 268, y + floori(i / 2.0) * 47),
			Vector2(260, 42), choose.bind(name), selected)
		button.disabled = not selected and chosen.size() >= limit
		button.clip_text = true
		button.tooltip_text = name
		FANTASY.button(button, 18, selected)
	controls.custom_minimum_size.y = maxf(618.0, y + ceili(options.size() / 2.0) * 47 + 24)
	control_scroll.set_deferred("scroll_vertical", scroll)

func _proficiency_group_complete(category: String, group: Dictionary, shared_limit: int) -> bool:
	if shared_limit > 0 and category in ["Additional Skills", "Additional Tools"]:
		return (_racial_choices.get("skills", []) as Array).size() + (_racial_choices.get("tools", []) as Array).size() >= shared_limit
	return (group.chosen as Array).size() >= int(group.limit)

func _add_proficiency_group(groups: Dictionary, title: String, options: Array, chosen: Array,
		limit: int, choose: Callable, field: String = "", existing: Array = []) -> void:
	if limit <= 0: return
	var filtered := options.filter(func(option): return option not in existing)
	if field != "":
		choose = func(name: String): _add_choice(field, name)
	groups[title] = {"options": filtered, "chosen": chosen, "limit": limit, "choose": choose, "field": field}

func _select_proficiency_category(category: String) -> void:
	_proficiency_category = category
	control_scroll.scroll_vertical = 0
	_show_proficiencies_page()

func _show_review_page()->void:
	_control_label("Character Statistics",28,28)
	_control_label("%s | %s | %s" % [_selected_class,str(_profile.get_value("hero","subclass","War Domain")) if _selected_class=="Cleric" else "Level 1",_selected_background],71,18)
	var racial:Dictionary=RACIAL_RULES.profile(str(appearance.get("race","")),str(appearance.get("subrace","")))
	if not CORE.valid_assignment(_rolled_scores,_assigned_scores):
		_control_label("Ability scores not yet rolled.",95,21)
		_warning_label.text="Complete the Abilities page first."
		return
	var base:Dictionary={}
	for i in 6:base[CORE.ABILITIES[i]]=int(_assigned_scores[i])
	var final_scores:Dictionary=RACIAL_RULES.adjusted_abilities(base,str(appearance.get("race","")),str(appearance.get("subrace","")),_racial_choices.get("abilities",[]))
	if final_scores.is_empty():
		_warning_label.text="Complete racial ability choices on Abilities page."
		return
	var y:float=100.0
	for ability in CORE.ABILITIES:
		var score:int=int(final_scores[ability])
		_control_label("%s  %d (%+d)" % [ability,score,CORE.modifier(score)],y,22)
		y+=53.0
	_control_label("Proficiency: +2    Speed: %d ft" % int(racial.get("speed_ft",30)),y+12,18)
	_control_label("Training and damage defenses appear in Inventory.",y+64,17)
	if not CHAR_PROFILE.choices_valid(racial,_racial_choices):
		_warning_label.text="Finish racial proficiency choices on Proficiencies page."
	controls.custom_minimum_size.y=maxf(618.0,y+145)
	FANTASY.style_tree(controls)

func _selected_row(heading:String,chosen:Array,options:Array,limit:int,start_y:float,handler:Callable)->float:
	var y:float=start_y
	_control_label("%s (%d/%d)" % [heading,chosen.size(),limit],y,22)
	y+=43.0
	for option in options:
		var name:String=str(option)
		var active:bool=name in chosen
		var button:=_control_button(("Selected: " if active else "Choose: ")+name,Vector2(48,y),Vector2(528,41),handler.bind(name),active)
		button.disabled=not active and chosen.size()>=limit
		button.add_theme_font_size_override("font_size",18)
		y+=45.0
	return y+14.0

func _toggle_list(list_name:String,name:String,maximum:int)->void:
	var chosen:Array=get(list_name).duplicate()
	if name in chosen:chosen.erase(name)
	elif chosen.size()<maximum:chosen.append(name)
	set(list_name,chosen)
	var previous_y:int=control_scroll.scroll_vertical
	_select_page(active_page)
	control_scroll.set_deferred("scroll_vertical",previous_y)

func _toggle_class_skill(name:String)->void:
	_toggle_list("_class_skills",name,4 if _selected_class=="Rogue" else 2)

func _show_class_page()->void:
	var labels: Dictionary = {}
	var domain:=str(_profile.get_value("hero","subclass","War Domain"))
	if domain!="Light Domain":domain="War Domain"
	for choice: String in CHAR_PROFILE.CLASS_SKILLS:
		labels[choice] = "Cleric - "+domain if choice=="Cleric" else choice
	_set_page_menu(labels, _selected_class, _choose_class)
	_control_label("%s (Level 1)" % labels[_selected_class], 20, 26)
	var y: float = 84.0
	if _selected_class=="Fighter":
		y+=10.0
		_control_label("Fighting Style",y,22)
		y+=44.0
		for style in CHAR_PROFILE.FIGHTING_STYLES:
			var chosen:String=str(style)
			var label:=chosen+" (deferred)" if chosen=="Protection" else chosen
			var style_button:=_control_button(label,Vector2(48,y),Vector2(528,42),func():_choose_style(chosen),chosen==_fighting_style)
			style_button.disabled=chosen=="Protection"
			y+=47.0
	elif _selected_class=="Rogue":
		var record={"class":_selected_class,"race":appearance.get("race",""),"subrace":appearance.get("subrace",""),
			"choices":_racial_choices,"class_skills":_class_skills,"background":_selected_background,"background_skill_replacements":_background_replacements}
		var options:=CHAR_PROFILE.expertise_options(record)
		_expertise=CLASS_CASTING.listed(_expertise,options)
		y=_selected_row("Expertise",_expertise,options,2,y,func(n:String):_toggle_list("_expertise",n,2))
		_control_label("Thieves' Cant",y,18)
		y+=35.0
	elif CLASS_CASTING.is_caster(_selected_class) and _selected_class!="Paladin":
		_control_label("Eligible spells and cantrips unlock automatically.",y,18)
		y+=40.0
		if _selected_class=="Cleric":
			var domain_spells:Array=["Burning Hands","Faerie Fire"] if domain=="Light Domain" else SPELLS.DOMAIN
			_control_label("Domain spells: "+", ".join(domain_spells),y,18)
			y+=40.0
	controls.custom_minimum_size.y=maxf(620.0,y+55.0)
	FANTASY.style_tree(controls)

func _choose_class(value:String)->void:
	if value==_selected_class:return
	_selected_class=value
	_profile.set_value("hero","subclass","")
	_equipment_choices.clear()
	_background_replacements.clear()
	_class_skills.clear()
	_expertise.clear()
	_cantrips.clear()
	_spellbook.clear()
	_prepared_spells.clear()
	_select_page("Class")

func _choose_style(value:String)->void:
	_fighting_style=value
	_select_page("Class")

func _show_background_page()->void:
	_control_label("Choose Background",20,26)
	var y:float=89.0
	for name in CHAR_PROFILE.BACKGROUNDS:
		var choice:String=str(name)
		_control_button(choice,Vector2(48,y),Vector2(528,48),func():_choose_background(choice),choice==_selected_background)
		y+=54.0
	var data:Dictionary=CHAR_PROFILE.BACKGROUNDS[_selected_background]
	_control_label("Skills: "+", ".join(data.get("skills",[])),y+10,19)
	y+=62.0
	if int(data.get("languages",0))>0:
		y=_selected_row("Languages",_background_languages,CHAR_PROFILE.LANGUAGES,
			int(data.get("languages",0)),y,func(n:String):_toggle_list("_background_languages",n,2))
	controls.custom_minimum_size.y=maxf(620.0,y+60.0)
	FANTASY.style_tree(controls)

func _choose_background(value:String)->void:
	_selected_background=value
	_equipment_choices.clear()
	_background_replacements.clear()
	_background_languages.clear()
	_select_page("Background")

func _show_equipment_page()->void:
	if _origin_gold_only:
		_control_label("Starting Gold Only • 5 GP",36,24)
		_control_label("Your Hermit origin starts without equipment. The 5 GP is granted by your background.",94,17)
		controls.custom_minimum_size.y=620.0
		FANTASY.style_tree(controls)
		return
	_control_label("Starting Equipment",20,26)
	var groups:Array=CHAR_PROFILE.STARTING_EQUIPMENT_OPTIONS.get(_selected_class,[])
	var y:float=94.0
	for index in groups.size():
		var i:int=index
		var options:Array=groups[i]
		_control_label("Choice %d" % (i+1),y,19)
		y+=43.0
		for option_index in options.size():
			var j:int=option_index
			var items:Dictionary=options[j]
			var fragments:Array=[]
			for id in items:fragments.append("%dx %s" % [int(items[id]),str(id).replace("_"," ").capitalize()])
			var selected:bool=_equipment_choices.size()>i and int(_equipment_choices[i])==j
			_control_button(", ".join(fragments),Vector2(48,y),Vector2(528,44),
				func():_choose_equipment(i,j),selected)
			y+=49.0
		y+=24.0
	controls.custom_minimum_size.y=maxf(620.0,y+60.0)
	FANTASY.style_tree(controls)

func _choose_equipment(group_index:int,option_index:int)->void:
	var groups:Array=CHAR_PROFILE.STARTING_EQUIPMENT_OPTIONS.get(_selected_class,[])
	if group_index<0 or group_index>=groups.size():return
	if option_index<0 or option_index>=(groups[group_index] as Array).size():return
	while _equipment_choices.size()<groups.size():_equipment_choices.append(-1)
	_equipment_choices[group_index]=option_index
	var previous_y:int=control_scroll.scroll_vertical
	_select_page("Equipment")
	control_scroll.set_deferred("scroll_vertical",previous_y)
