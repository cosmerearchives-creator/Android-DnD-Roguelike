from pathlib import Path
p=Path(r"G:\ChatGPT Projects\Forests of Hell\ForestsOfHellSource\godot\creator_workshop.gd")
s=p.read_text(encoding="utf-8")
def rep(a,b):
 global s
 assert s.count(a)==1,(s.count(a),a)
 s=s.replace(a,b)
rep('\t\tbtn.custom_minimum_size=Vector2(141,102)\n\t\tvar selected:bool','\t\tbtn.custom_minimum_size=Vector2(141,102)\n\t\tbtn.clip_contents=true\n\t\tvar selected:bool')
rep('\t\t\ticon.texture=_load_image(image_path)\n\t\t\ticon.position=Vector2(36,4)\n\t\t\ticon.size=Vector2(69,66)\n\t\t\ticon.expand_mode=TextureRect.EXPAND_IGNORE_SIZE\n\t\t\ticon.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED',
'\t\t\ticon.texture=_load_image(image_path)\n\t\t\ticon.expand_mode=TextureRect.EXPAND_IGNORE_SIZE\n\t\t\ticon.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED\n\t\t\ticon.custom_minimum_size=Vector2.ZERO\n\t\t\ticon.position=Vector2(36,4)\n\t\t\ticon.size=Vector2(69,66)')
rep('start_y+41.0+float(i)*74.0','start_y+41.0+float(i)*108.0')
rep('Vector2(332,start_y+276)','Vector2(332,start_y+385)')
rep('_hair_color_controls(710)','_hair_color_controls(815)')
rep('controls.custom_minimum_size.y=870','controls.custom_minimum_size.y=970')
rep('controls.custom_minimum_size.y=750','controls.custom_minimum_size.y=830')
rep('_control_label("Ear Rotation",563,24)','_control_label("Ear Rotation",715,24)')
rep('599+float(axis)*73','765+float(axis)*108')
rep('Vector2(332,822)','Vector2(332,1100)')
rep('_psd_size_slider("ear",872)','_psd_size_slider("ear",1160)')
rep('"Ear Spacing","EarSliderear_spacing",961','"Ear Spacing","EarSliderear_spacing",1265')
rep('controls.custom_minimum_size.y=1090','controls.custom_minimum_size.y=1410')
rep('\t\ttile.name="SkinSlot%d" % i\n\t\ttile.disabled=not is_custom','\t\ttile.name="SkinSlot%d" % i\n\t\ttile.add_theme_stylebox_override("disabled",_style(false))\n\t\ttile.disabled=not is_custom')
p.write_text(s,encoding="utf-8")
print("V214_LAYOUT_SPACING_FIXED")
