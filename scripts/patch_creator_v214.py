from pathlib import Path
p=Path(r"G:\ChatGPT Projects\Forests of Hell\ForestsOfHellSource\godot\creator_workshop.gd")
s=p.read_text(encoding="utf-8")
def rep(a,b):
 global s
 assert s.count(a)==1,(s.count(a),a[:100])
 s=s.replace(a,b)
rep('''var controls: Control
var page_controls:''','''var controls: Control
var control_scroll:ScrollContainer
var _selection_scroll:Dictionary={}
var page_controls:''')
rep('''	_nine_slice(_load_image(PSD_ROOT+"left_panel.png"),Vector2(13,151),Vector2(396,618),39)''','''	_nine_slice(_load_image(PSD_ROOT+"left_panel.png"),Vector2(13,189),Vector2(396,618),39)''')
rep('''	_tex(category_header_tex,Vector2(47,192),Vector2(335,83))
	_font_label("Appearance",Vector2(72,208),Vector2(280,52),30,true)''','''	_tex(category_header_tex,Vector2(47,230),Vector2(335,83))
	_font_label("Appearance",Vector2(72,246),Vector2(280,52),30,true)''')
rep('''		var b:=_button(category,Vector2(56,282+i*55),Vector2(317,53),func():_show_category(category),category=="Body")''','''		var b:=_button(category,Vector2(56,318+i*55),Vector2(317,53),func():_show_category(category),category=="Body")''')
rep('''	controls=Control.new()
	controls.position=Vector2(985,141)
	controls.size=Vector2(659,649)
	_ui_root.add_child(controls)''','''	control_scroll=ScrollContainer.new()
	control_scroll.name="AppearanceScroll"
	control_scroll.position=Vector2(992,166)
	control_scroll.size=Vector2(640,618)
	control_scroll.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED
	control_scroll.vertical_scroll_mode=ScrollContainer.SCROLL_MODE_AUTO
	control_scroll.follow_focus=true
	_ui_root.add_child(control_scroll)
	controls=Control.new()
	controls.name="AppearanceControls"
	controls.custom_minimum_size=Vector2(626,618)
	controls.size=Vector2(626,618)
	control_scroll.add_child(controls)''')
rep('''func _clear_controls() -> void:
	for node in controls.get_children():
		controls.remove_child(node)
		node.queue_free()''','''func _clear_controls() -> void:
	for node in controls.get_children():
		controls.remove_child(node)
		node.queue_free()
	controls.custom_minimum_size=Vector2(626,618)
	control_scroll.scroll_vertical=0''')
rep('''		var b:=_control_button("",Vector2(x,42),Vector2(92,95),func():
			gender_selection=sex
			_show_category("Body"),gender_selection==sex)
		b.name="Gender"+sex
		var glyph:=TextureRect.new()
		glyph.texture=gender_art[sex]
		glyph.position=Vector2(6,6)
		glyph.size=Vector2(80,80)
		glyph.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
		glyph.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		glyph.mouse_filter=Control.MOUSE_FILTER_IGNORE
		b.add_child(glyph)''','''		var b:=_control_button("",Vector2(x,42),Vector2(92,95),func():
			gender_selection=sex
			_show_category("Body"),gender_selection==sex)
		b.name="Gender"+sex
		# The PSD icons already include complete decorative borders. Do not
		# draw a second offset button frame around them.
		for state in ["normal","hover","pressed","focus","disabled"]:
			b.add_theme_stylebox_override(state,StyleBoxEmpty.new())
		var glyph:=TextureRect.new()
		glyph.name="OriginalGenderArtwork"
		glyph.texture=gender_art[sex]
		glyph.position=Vector2.ZERO
		glyph.size=b.size
		glyph.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
		glyph.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		glyph.mouse_filter=Control.MOUSE_FILTER_IGNORE
		glyph.modulate=Color("#ffd08a") if gender_selection==sex else Color.WHITE
		b.add_child(glyph)''')
# change _show_category entirely, keep tail helpers.
start=s.index('func _show_category(category:String) -> void:')
end=s.index('func _select_page(page:String) -> void:',start)
new_show='''func _show_category(category:String) -> void:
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

'''
s=s[:start]+new_show+s[end:]
# Replace several old UI builder functions with one reusable art-driven layout;
# keep legacy _nudge functions for compatible regression checks/older controls.
a=s.index('func _attachment_position_controls(kind:String,start_y:float) -> void:')
b=s.index('func _select_hair_style(index:int) -> void:',a)
s=s[:a]+'''func _psd_adjust_slider(label:String,name:String,y:float,lo:float,hi:float,step:float,value:float,units:String,callback:Callable) -> HSlider:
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
		var y:float=start_y+41.0+float(i)*74.0
		var change:Callable=func(v:float):
			var coord:Vector3=appearance.get(kind+"_offset",Vector3.ZERO)
			coord[axis_index]=v
			appearance[kind+"_offset"]=coord
			if is_instance_valid(model):
				if kind=="ear":APPEARANCE.update_ear_placement(model,appearance)
				else:APPEARANCE.update_placement(model,appearance)
			APPEARANCE.save(appearance)
		_psd_adjust_slider(["X","Y","Z"][i],"%sAxisSlider%d" % [kind,i],y,-APPEARANCE.OFFSET_LIMIT,APPEARANCE.OFFSET_LIMIT,0.01,current[i]," m",change)
	var reset:=_control_button("Reset Position",Vector2(332,start_y+276),Vector2(273,41),func():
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
			icon.position=Vector2(36,4)
			icon.size=Vector2(69,66)
			icon.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
			icon.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED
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
		_hair_color_controls(710)
		controls.custom_minimum_size.y=870
		_warning_label.text="Each hairstyle retains independent size and position."
	else:
		controls.custom_minimum_size.y=750
		_warning_label.text="Beard scale and XYZ fit are saved for each beard."

'''+s[b:]
# Replaces old ear controls+rotation controls+setting+skin.
a=s.index('func _ear_controls() -> void:')
b=s.index('func _body_psd_controls() -> void:',a)
s=s[:a]+'''func _ear_controls() -> void:
	var label:=_control_label("Ear Style",46,26)
	label.position.x=40
	_psd_style_row("ear",APPEARANCE.EARS,101)
	_psd_position_sliders("ear",248)
	_control_label("Ear Rotation",563,24)
	var angles:Vector3=appearance.get("ear_rotation",Vector3.ZERO)
	for axis in range(3):
		var idx:int=axis
		var changed:Callable=func(v:float):
			var rotation:Vector3=appearance.get("ear_rotation",Vector3.ZERO)
			rotation[idx]=v
			appearance["ear_rotation"]=rotation
			if is_instance_valid(model):APPEARANCE.update_ear_placement(model,appearance)
			APPEARANCE.save(appearance)
		var slider:=_psd_adjust_slider(["Pitch X","Yaw Y","Roll Z"][axis],"EarRotationSlider%d" % axis,599+float(axis)*73,-APPEARANCE.EAR_ROTATION_LIMIT,APPEARANCE.EAR_ROTATION_LIMIT,1.0,angles[axis],"°",changed)
		var readout:=controls.get_node_or_null("EarRotationSlider%dValue" % axis)
		if readout!=null:readout.name="EarRotation%d" % axis
	var reset:=_control_button("Reset Rotation",Vector2(332,822),Vector2(273,41),func():
		_reset_ear_rotation()
		_show_category("Ears"))
	reset.name="EarResetRotation"
	_psd_size_slider("ear",872)
	var change_spacing:Callable=func(v:float):
		appearance["ear_spacing"]=v
		if is_instance_valid(model):APPEARANCE.update_ear_placement(model,appearance)
		APPEARANCE.save(appearance)
	var slider:=_psd_adjust_slider("Ear Spacing","EarSliderear_spacing",961,APPEARANCE.EAR_SPACING_MIN,APPEARANCE.EAR_SPACING_MAX,0.01,float(appearance.get("ear_spacing",1.0)),"",change_spacing)
	controls.custom_minimum_size.y=1090
	_warning_label.text="Fit is saved independently for each ear style."

func _reset_ear_rotation() -> void:
	appearance["ear_rotation"]=Vector3.ZERO
	if is_instance_valid(model):APPEARANCE.update_ear_placement(model,appearance)
	APPEARANCE.save(appearance)

func _skin_color_controls() -> void:
	_control_label("Skin Tone",51,27)
	var hint:=_control_label("Six future racial presets  •  Two custom colors",108,19)
	hint.position.x=39
	var active:int=clampi(int(appearance.get("skin_slot",6)),0,7)
	var custom:Array=appearance.get("custom_skin",APPEARANCE.DEFAULT_CUSTOM_SKIN.duplicate())
	for i in range(8):
		var index:int=i
		var x:float=34.0+float(i%4)*148.0
		var y:float=170.0+float(int(i/4))*150.0
		var is_custom:bool=i>=6
		var tile:=_control_button("",Vector2(x,y),Vector2(135,130),func():
			if index>=6:
				APPEARANCE.select_skin(appearance,index)
				if is_instance_valid(model):APPEARANCE.update_skin_color(model,appearance)
				APPEARANCE.save(appearance)
				_show_category("Skin Tone"),active==i)
		tile.name="SkinSlot%d" % i
		tile.disabled=not is_custom
		var color:Color=custom[i-6] if is_custom else APPEARANCE.PRESET_SKIN_COLORS[i]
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
	_warning_label.text="Race palettes are placeholders until race selection is implemented."

'''+s[b:]
# Hair Color settings use dynamic y
rep('func _hair_color_controls() -> void:\n\t_control_label("Hair Color",542,27)',
    'func _hair_color_controls(at_y:float=542.0) -> void:\n\t_control_label("Hair Color",at_y,27)')
rep('''	preset.position=Vector2(32,587)''','''	preset.position=Vector2(32,at_y+45)''')
rep('''	picker.position=Vector2(363,587)''','''	picker.position=Vector2(363,at_y+45)''')
p.write_text(s,encoding="utf-8")
print("CREATOR_214_PATCH_OK",len(s))
