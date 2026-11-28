"""Integrate user-authored layered PSD artwork and reusable fantasy typography.
Preserve all appearance and game logic. This patch only touches creator presentation.
"""
from pathlib import Path
p=Path(r"G:\ChatGPT Projects\Forests of Hell\ForestsOfHellSource\godot\creator_workshop.gd")
s=p.read_text(encoding="utf-8")
def replace(old,new):
 global s
 n=s.count(old)
 assert n==1,(n,old[:125])
 s=s.replace(old,new)

replace('const FONT: Font=preload("res://hud_serif.ttf")','''const FANTASY=preload("res://creator_ui/creator_fantasy_theme.gd")
const FONT:Font=FANTASY.LABEL_FONT
const TITLE_FONT:Font=FANTASY.HEADING_FONT
const PSD_ROOT:="res://creator_ui/psd_theme/"''')
replace('const GOLD:=Color("#ffbf55")','const GOLD:=Color("#ae7b3f")')
replace('const TEXT:=Color("#ffe5ac")','const TEXT:=Color("#d8ba87")')
replace('var tab_tex: Texture2D','''var tab_tex: Texture2D
var title_tex:Texture2D
var category_tex:Texture2D
var category_header_tex:Texture2D
var slider_art:Dictionary={}
var gender_art:Dictionary={}
var value_box_tex:Texture2D''')
replace('''\ttab_tex=_load_image("res://creator_ui/creator_button_clean.png")
\tpanel_tex=_load_image("res://creator_ui/creator_panel_clean.png")
\tbutton_tex=_load_image("res://creator_ui/creator_button_clean.png")''','''\ttab_tex=_load_image(PSD_ROOT+"top_button.png")
\ttitle_tex=_load_image(PSD_ROOT+"title_frame.png")
\tpanel_tex=_load_image(PSD_ROOT+"right_panel.png")
\tbutton_tex=_load_image(PSD_ROOT+"next_button.png")
\tcategory_tex=_load_image(PSD_ROOT+"category_button_trim.png")
\tcategory_header_tex=_load_image(PSD_ROOT+"category_header_trim.png")
\tvalue_box_tex=_load_image(PSD_ROOT+"value_box.png")
\tslider_art={
\t\t"height":_load_image(PSD_ROOT+"height_slider.png"),
\t\t"frame":_load_image(PSD_ROOT+"frame_slider.png"),
\t\t"weight":_load_image(PSD_ROOT+"girth_slider.png")
\t}
\tgender_art={"Female":_load_image(PSD_ROOT+"female_icon.png"),"Male":_load_image(PSD_ROOT+"male_icon.png")}''')
replace('''\tlabel.add_theme_font_override("font",FONT)
\tlabel.add_theme_font_size_override("font_size",px)
\tlabel.add_theme_color_override("font_color",TEXT)
\tlabel.mouse_filter=Control.MOUSE_FILTER_IGNORE''','''\tFANTASY.label(label,px,"title" if px>=30 else "body")
\tlabel.mouse_filter=Control.MOUSE_FILTER_IGNORE''')
replace('''\tmatch family:
\t\t"action":''','''\tmatch family:
\t\t"tab":
\t\t\ts.texture=tab_tex
\t\t\ts.texture_margin_left=28
\t\t\ts.texture_margin_right=28
\t\t\ts.texture_margin_top=29
\t\t\ts.texture_margin_bottom=29
\t\t"category":
\t\t\ts.texture=category_tex
\t\t\ts.texture_margin_left=26
\t\t\ts.texture_margin_right=26
\t\t\ts.texture_margin_top=18
\t\t\ts.texture_margin_bottom=18
\t\t"action":''')
replace('''\t\t_:
\t\t\ts.texture=compact_active_tex if active else compact_tex''','''\t\t_:
\t\t\ts.texture=compact_active_tex if active else compact_tex''')
replace('''\ts.modulate_color=Color.WHITE
\treturn s''','''\ts.modulate_color=Color("#f3d2a4") if active else Color.WHITE
\treturn s''')
replace('''\tb.add_theme_font_override("font",FONT)
\tb.add_theme_font_size_override("font_size",25)
\tb.add_theme_color_override("font_color",TEXT)
\tb.add_theme_stylebox_override("normal",_style(active))''','''\tFANTASY.button(b,23,active)
\tb.add_theme_stylebox_override("normal",_style(active))''')
replace('''\t_nine_slice(panel_tex,Vector2(28,106),Vector2(382,689),42)
\tfor pair in [[106.0,154.0],[274.0,148.0],[436.0,154.0],[610.0,154.0]]:
\t\tbody_panels.append(_nine_slice(panel_tex,Vector2(926,float(pair[0])),Vector2(704,float(pair[1])),35))
\tcategory_panel=_nine_slice(panel_tex,Vector2(926,106),Vector2(704,671),35)
\tcategory_panel.visible=false
\t_tex(stone_tex,Vector2(485,699),Vector2(360,136))
\t_nine_slice(button_tex,Vector2(18,8),Vector2(377,82),34)
\t_font_label("FORESTS OF HELL",Vector2(52,8),Vector2(318,40),33,true)
\t_font_label("Character Creation",Vector2(63,47),Vector2(300,37),27,true)
\t_font_label("Appearance",Vector2(88,128),Vector2(258,56),31,true)
\tfor i in range(PAGES.size()):
\t\tvar page:String=PAGES[i]
\t\tvar x:=424.0+i*172.0
\t\tvar button:=_button(page,Vector2(x,29),Vector2(156,47),func():_select_page(page),page=="Appearance")
\t\tbutton.add_theme_font_size_override("font_size",21)
\t\tpage_controls[page]=button
\tfor i in range(CATEGORIES.size()):
\t\tvar category:String=CATEGORIES[i]
\t\tvar b:=_button(category,Vector2(63,204+i*46),Vector2(315,46),func():_show_category(category),category=="Body")
\t\tb.add_theme_font_size_override("font_size",25)
\t\tcategory_controls[category]=b
\t_preview=SubViewportContainer.new()
\t_preview.name="CreatorModelPreview"
\t_preview.position=Vector2(435,97)
\t_preview.size=Vector2(458,645)''','''\t# These are original, independently editable PSD layers (not copied UI art).
\t_nine_slice(_load_image(PSD_ROOT+"left_panel.png"),Vector2(13,151),Vector2(396,618),39)
\tbody_panels.append(_nine_slice(panel_tex,Vector2(972,123),Vector2(686,690),41))
\tcategory_panel=_nine_slice(panel_tex,Vector2(972,123),Vector2(686,690),41)
\tcategory_panel.visible=false
\t_tex(stone_tex,Vector2(516,719),Vector2(357,118))
\t_nine_slice(title_tex,Vector2(15,8),Vector2(345,168),31)
\t_font_label("Forests of Hell",Vector2(31,51),Vector2(315,51),31,true)
\t_font_label("Character Creation",Vector2(66,103),Vector2(245,29),20,true)
\t_tex(category_header_tex,Vector2(47,192),Vector2(335,83))
\t_font_label("Appearance",Vector2(72,208),Vector2(280,52),30,true)
\tfor i in range(PAGES.size()):
\t\tvar page:String=PAGES[i]
\t\tvar x:=365.0+i*181.0
\t\tvar button:=_button(page,Vector2(x,32),Vector2(169,87),func():_select_page(page),page=="Appearance")
\t\tbutton.add_theme_stylebox_override("normal",_style(page=="Appearance","tab"))
\t\tbutton.add_theme_stylebox_override("hover",_style(true,"tab"))
\t\tbutton.add_theme_stylebox_override("pressed",_style(true,"tab"))
\t\tbutton.add_theme_font_size_override("font_size",18)
\t\tpage_controls[page]=button
\tfor i in range(CATEGORIES.size()):
\t\tvar category:String=CATEGORIES[i]
\t\tvar b:=_button(category,Vector2(56,282+i*55),Vector2(317,53),func():_show_category(category),category=="Body")
\t\tb.add_theme_stylebox_override("normal",_style(category=="Body","category"))
\t\tb.add_theme_stylebox_override("hover",_style(true,"category"))
\t\tb.add_theme_stylebox_override("pressed",_style(true,"category"))
\t\tb.add_theme_font_size_override("font_size",22)
\t\tcategory_controls[category]=b
\t_preview=SubViewportContainer.new()
\t_preview.name="CreatorModelPreview"
\t_preview.position=Vector2(421,141)
\t_preview.size=Vector2(545,635)''')
replace('''\tviewport.size=Vector2i(458,645)''','''\tviewport.size=Vector2i(545,635)''')
replace('''\tvar back:=_button("Back",Vector2(1000,824),Vector2(233,64),func():cancelled.emit())
\tvar next:=_button("Next",Vector2(1261,824),Vector2(353,64),_finish)''','''\tvar back:=_button("Previous",Vector2(1011,832),Vector2(264,88),func():cancelled.emit())
\tvar next:=_button("Next",Vector2(1346,832),Vector2(264,88),_finish)''')
replace('''\tcontrols.position=Vector2(948,115)
\tcontrols.size=Vector2(659,649)''','''\tcontrols.position=Vector2(985,141)
\tcontrols.size=Vector2(659,649)''')
replace('''\t_warning_label=_font_label("",Vector2(963,784),Vector2(625,33),16)''','''\t_warning_label=_font_label("",Vector2(1003,802),Vector2(630,31),15)''')
replace('''\tl.add_theme_font_override("font",FONT)
\tl.add_theme_font_size_override("font_size",size)
\tl.add_theme_color_override("font_color",TEXT)''','''\tFANTASY.label(l,size,"heading" if size>=28 else "body")''')
replace('''\tb.add_theme_font_override("font",FONT)
\tb.add_theme_font_size_override("font_size",27)
\tb.add_theme_color_override("font_color",TEXT)''','''\tFANTASY.button(b,24,active)''')
replace('''\t\tcategory_controls[name].add_theme_stylebox_override("normal",_style(name==category))''','''\t\tcategory_controls[name].add_theme_stylebox_override("normal",_style(name==category,"category"))''')
replace('''\tif category=="Body":
\t\t_control_label("Gender",13,30)
\t\t_control_button''','''\tif category=="Body":
\t\t_body_psd_controls()
\telif category=="Legacy Body - hidden":
\t\t_control_label("Gender",13,30)
\t\t_control_button''')
replace('''\t\t_warning_label.text=category+" controls need compatible supplied textures or morph targets; no unsupported changes are applied."

func _select_page''','''\t\t_warning_label.text=category+" controls need compatible supplied textures or morph targets; no unsupported changes are applied."
\t# Re-apply the reusable font styling to dynamically created sliders, popups,
\t# button labels and selection controls, without changing their signals.
\tFANTASY.style_tree(controls)

func _select_page''')
replace('''\t\tpage_controls[name].add_theme_stylebox_override("normal",_style(name==page))''','''\t\tpage_controls[name].add_theme_stylebox_override("normal",_style(name==page,"tab"))''')
# The decorative body controls are inserted before category drawing.
marker="func _show_category(category:String) -> void:"
assert s.count(marker)==1
body='''func _body_psd_controls() -> void:
\t# The exact separate PSD icon/slider layers remain dynamic Godot controls.
\t# User-provided female rig is retained, even if Male display is selected.
\tfor sex in ["Male","Female"]:
\t\tvar x:float=220.0 if sex=="Male" else 365.0
\t\tvar b:=_control_button("",Vector2(x,42),Vector2(92,95),func():
\t\t\tgender_selection=sex
\t\t\t_show_category("Body"),gender_selection==sex)
\t\tb.name="Gender"+sex
\t\tvar glyph:=TextureRect.new()
\t\tglyph.texture=gender_art[sex]
\t\tglyph.position=Vector2(6,6)
\t\tglyph.size=Vector2(80,80)
\t\tglyph.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
\t\tglyph.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED
\t\tglyph.mouse_filter=Control.MOUSE_FILTER_IGNORE
\t\tb.add_child(glyph)
\t\tvar label:=_control_label(sex,133,18)
\t\tlabel.position.x=x+5
\t\tlabel.size.x=82
\t\tlabel.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
\tfor i in range(3):
\t\tvar key:String=["height","frame","weight"][i]
\t\tvar caption:String=["Height","Frame","Weight"][i]
\t\tvar low:float=[54.0,0.5,90.0][i]
\t\tvar high:float=[84.0,1.6,260.0][i]
\t\tvar current:float=[selected_height_inches,float(appearance.get("frame_scale",1.0)),selected_weight_lb][i]
\t\tvar y:float=185.0+float(i)*151.0
\t\tvar heading:=_control_label(caption,y,21)
\t\theading.position.x=87
\t\theading.size.x=370
\t\tvar kind:String="girth" if i==2 else key
\t\tvar icon_path:String=PSD_ROOT+kind+"_icon.png"
\t\t_tex(_load_image(icon_path),Vector2(43,y+38),Vector2(72,72),controls)
\t\t_tex(slider_art[key],Vector2(127,y+42),Vector2(358,66),controls)
\t\t_tex(value_box_tex,Vector2(517,y+34),Vector2(89,89),controls)
\t\tvar value:=_control_label("",y+54,20)
\t\tvalue.name="PSD"+key.capitalize()+"Value"
\t\tvalue.position.x=516
\t\tvalue.size=Vector2(92,50)
\t\tvalue.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
\t\tvar slider:=HSlider.new()
\t\tslider.name="PSD"+key.capitalize()+"Slider"
\t\tslider.position=Vector2(158,y+47)
\t\tslider.size=Vector2(288,58)
\t\tslider.min_value=low
\t\tslider.max_value=high
\t\tslider.step=1.0 if i!=1 else 0.01
\t\tslider.value=current
\t\tfor part in ["slider","grabber_area","grabber_area_highlight"]:
\t\t\tslider.add_theme_stylebox_override(part,StyleBoxEmpty.new())
\t\tslider.add_theme_icon_override("grabber",_load_image(PSD_ROOT+["height_marker.png","frame_marker.png","girth_marker.png"][i]))
\t\tslider.add_theme_icon_override("grabber_highlight",_load_image(PSD_ROOT+["height_marker.png","frame_marker.png","girth_marker.png"][i]))
\t\tcontrols.add_child(slider)
\t\tvar update:Callable=func(v:float):
\t\t\tmatch key:
\t\t\t\t"height":
\t\t\t\t\tselected_height_inches=v
\t\t\t\t\tappearance["height_scale"]=clampf(v/68.0,0.7,1.3)
\t\t\t\t\tvalue.text="%d' %d\\u2033" % [roundi(v)/12,roundi(v)%12]
\t\t\t\t"frame":
\t\t\t\t\tappearance["frame_scale"]=v
\t\t\t\t\tvalue.text="%.2f" % v
\t\t\t\t"weight":
\t\t\t\t\tselected_weight_lb=v
\t\t\t\t\tappearance["weight_scale"]=clampf(v/145.0,0.5,1.3)
\t\t\t\t\tvalue.text="%d lb" % roundi(v)
\t\t\t_update_model_scale()
\t\tslider.value_changed.connect(update)
\t\tupdate.call(current)
\t\tif i<2:
\t\t\t_tex(_load_image(PSD_ROOT+"header_emblem.png"),Vector2(245,y+121),Vector2(190,26),controls)
\t_warning_label.text="Body preview uses your supplied female skeleton; character fit persists."

'''
s=s.replace(marker,body+marker)
p.write_text(s,encoding="utf-8")
print("APPLIED_PSD_CREATOR_BODY_AND_THEME",len(s))
