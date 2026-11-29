from pathlib import Path
p=Path(r"G:\ChatGPT Projects\Forests of Hell\ForestsOfHellSource\godot\creator_workshop.gd")
s=p.read_text(encoding="utf-8")
anchor="func _psd_adjust_slider("
assert s.count(anchor)==1
style='''func _style_scrollbar(bar:ScrollBar) -> void:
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

'''
s=s.replace(anchor,style+anchor)
anchor='\t_ui_root.add_child(control_scroll)\n\tcontrols=Control.new()'
assert s.count(anchor)==1
s=s.replace(anchor,'\t_ui_root.add_child(control_scroll)\n\t_style_scrollbar(control_scroll.get_v_scroll_bar())\n\tcontrols=Control.new()')
anchor='\tcontrols.add_child(row)\n\tvar tiles:=HBoxContainer.new()'
assert s.count(anchor)==1
s=s.replace(anchor,'\tcontrols.add_child(row)\n\t_style_scrollbar(row.get_h_scroll_bar())\n\tvar tiles:=HBoxContainer.new()')
p.write_text(s,encoding="utf-8")
print("PSD_SCROLLBARS_THEMED")
