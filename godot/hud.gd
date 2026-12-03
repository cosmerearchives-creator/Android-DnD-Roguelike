extends Control
signal command(name: String)
signal movement(value: Vector2)
const GOLD = Color("#cfb576")
const INK = Color("#f3dfb8")
const TEAL = Color("#0b292e")
var stick := Vector2.ZERO
var finger := -1
var toggles := {}
var font: Font = ThemeDB.fallback_font
var hud_text := "FORESTS OF HELL"
var combat_status := "HP 20/20   AC 10"
var combat_notice := ""
var gameplay_speed:int=1
var buttons := {}
var pc_mode := false
var loot_available := false
func _on_audio_mute_changed(_muted:bool)->void:
	queue_redraw()
func _ready():
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_process_input(true)
	var bundled := load("res://hud_serif.ttf") as Font
	if bundled != null: font = bundled
	var audio:=get_node_or_null("/root/ForestLoading")
	if audio!=null:audio.mute_changed.connect(_on_audio_mute_changed)
func _audio_muted()->bool:
	var audio:=get_node_or_null("/root/ForestLoading")
	return bool(audio.is_muted()) if audio!=null else false
func plate(r: Rect2, cut: float, active: bool = false):
	var p := r.position
	var e := r.end
	var pts := PackedVector2Array([p+Vector2(cut,0),Vector2(e.x-cut,p.y),Vector2(e.x,p.y+cut),e-Vector2(0,cut),e-Vector2(cut,0),Vector2(p.x+cut,e.y),Vector2(p.x,e.y-cut),p+Vector2(0,cut)])
	draw_colored_polygon(pts,Color("#364744") if active else TEAL)
	pts.append(pts[0])
	if active:
		for w in [12.0,8.0,5.0]: draw_polyline(pts,Color(1.0,0.67,0.24,0.10),w,true)
	draw_polyline(pts,INK if active else GOLD,3.0 if active else 1.2,true)
	var inner := r.grow(-5)
	var q := inner.position
	var z := inner.end
	var c := maxf(2,cut-3)
	draw_polyline(PackedVector2Array([q+Vector2(c,0),Vector2(z.x-c,q.y),Vector2(z.x,q.y+c),z-Vector2(0,c),z-Vector2(c,0),Vector2(q.x+c,z.y),Vector2(q.x,z.y-c),q+Vector2(0,c),q+Vector2(c,0)]),GOLD.darkened(0.3),1,true)
func label_at(t: String, r: Rect2, px: int):
	draw_string(font,Vector2(r.position.x+(r.size.x-font.get_string_size(t,HORIZONTAL_ALIGNMENT_LEFT,-1,px).x)/2,r.position.y+r.size.y/2+px*0.35),t,HORIZONTAL_ALIGNMENT_LEFT,-1,px,INK)
func diamond(p: Vector2, s: float):
	draw_colored_polygon(PackedVector2Array([p+Vector2(0,-s),p+Vector2(s,0),p+Vector2(0,s),p+Vector2(-s,0)]),INK)
func branch(p: Vector2, angle: float, length: float, depth: int, width: float):
	var end := p+Vector2.from_angle(angle)*length
	draw_line(p,end,INK,width,true)
	if depth <= 0: return
	branch(end,angle-0.52,length*0.67,depth-1,maxf(0.7,width*0.65))
	branch(end,angle+0.58,length*0.63,depth-1,maxf(0.7,width*0.65))
func draw_symbol(key: String, p: Vector2):
	if key == "Jump" or key == "Crouch":
		var crouch := key == "Crouch"
		draw_circle(p+Vector2(9,-19),7,INK)
		var hip := p+Vector2(-5,8 if crouch else 2)
		draw_line(p+Vector2(4,-10),hip,INK,10,true)
		draw_polyline(PackedVector2Array([p+Vector2(4,-9),p+Vector2(17,-1),p+Vector2(24,-10)]),INK,5,true)
		draw_polyline(PackedVector2Array([hip,p+Vector2(13,12),p+Vector2(7,23)]),INK,7,true)
		draw_polyline(PackedVector2Array([hip,p+Vector2(-17,12),p+Vector2(-24,23 if not crouch else 15)]),INK,7,true)
	else:
		for side in ([-1,1] if key == "Attack" else [1]):
			var d := Vector2(side*0.7,-0.7)
			var n := Vector2(-d.y,d.x)
			draw_colored_polygon(PackedVector2Array([p+d*29,p+d*17+n*5,p-d*12+n*5,p-d*12-n*5,p+d*17-n*5]),INK)
			draw_line(p-d*12+n*11,p-d*12-n*11,INK,4,true)
			draw_line(p-d*13,p-d*25,INK,5,true)
# Mobile landscape HUD. All button rectangles and the joystick use the same
# viewport-relative geometry for drawing and multi-touch input.
func joystick_center() -> Vector2:
	var radius:=joystick_radius()
	return Vector2(24.0 + radius,size.y-24.0-radius)

func joystick_radius() -> float:
	return clampf(size.y*0.145,61.0,104.0)

func joystick_deadzone() -> float:
	return joystick_radius()*0.68

func touch_layout() -> Dictionary:
	var w:=size.x
	var h:=size.y
	var margin:=maxf(14.0,minf(w,h)*0.027)
	var top:=margin
	var safe_bottom:=margin
	var joy:=joystick_radius()
	var gap:=clampf(w*0.010,8.0,18.0)
	var bottom_height:=clampf(h*0.105,54.0,77.0)
	var button_h:=clampf(h*0.154,71.0,105.0)
	var button_w:=clampf(w*0.126,113.0,186.0)
	var right_x:=w-margin-(button_w*2.0+gap)
	var bottom_y:=h-safe_bottom-bottom_height
	var combat_bottom_y:=minf(h-margin-button_h,bottom_y+5.0)
	var combat_top_y:=combat_bottom_y-button_h-gap
	# Center actions are between the joystick and the combat controls.
	var center_left:=joystick_center().x+joy+gap+10.0
	var center_right:=right_x-gap-14.0
	var total_width:=maxf(0.0,center_right-center_left)
	var utility_width:=minf(176.0,maxf(45.0,(total_width-gap)*0.5))
	var utility_group_width:=utility_width*2.0+gap
	var center_x:=clampf((w-utility_group_width)*0.5,center_left,maxf(center_left,center_right-utility_group_width))
	var abilities_left:float=maxf(420.0,minf(w*0.45,w-margin-350.0-425.0))
	var controls:Dictionary={
		"Jump":Rect2(right_x,combat_top_y,button_w,button_h),
		"Crouch":Rect2(right_x+button_w+gap,combat_top_y,button_w,button_h),
		"Attack":Rect2(right_x,combat_bottom_y,button_w,button_h),
		"Attack Mode":Rect2(right_x+button_w+gap,combat_bottom_y,button_w,button_h),
		"Inventory":Rect2(center_x,bottom_y,utility_width,bottom_height),
		"Pause":Rect2(center_x+utility_width+gap,bottom_y,utility_width,bottom_height),
		"Abilities":Rect2(abilities_left,top,150,56),
		"Racial":Rect2(abilities_left+157,top,145,56),
		"Speed":Rect2(abilities_left+309,top,102,56),
		"Lock":Rect2(w-margin-350,top,74,56),
		"A":Rect2(w-margin-268,top,74,56),
		"Menu":Rect2(w-margin-186,top,186,56),
		"Mute":Rect2(w-margin-186,top+64.0,186,48)}
	if loot_available:
		controls["Loot"]=Rect2(right_x,combat_top_y-clampf(button_h*0.64,52.0,70.0)-gap,button_w*2+gap,clampf(button_h*0.64,52.0,70.0))
	return controls

func _draw() -> void:
	if pc_mode:
		_draw_pc_hud()
		return
	buttons=touch_layout()
	var w:=size.x
	var h:=size.y
	var joy:=joystick_center()
	var radius:=joystick_radius()
	# Translucent strip leaves most of the landscape visible, unlike the
	# old 460 px portrait footer that covered the world.
	var bottom_strip_y:=minf(buttons["Jump"].position.y,joy.y-radius)-13.0
	draw_rect(Rect2(0,bottom_strip_y,w,h-bottom_strip_y),Color(0.02,0.13,0.15,0.77))
	draw_line(Vector2(0,bottom_strip_y),Vector2(w,bottom_strip_y),GOLD.darkened(0.2),2.0,true)
	draw_arc(joy,radius,0,TAU,80,GOLD,2.5,true)
	draw_arc(joy,radius-9,0,TAU,80,GOLD,1.0,true)
	for i in range(4):
		diamond(joy+Vector2.RIGHT.rotated(i*PI/2)*radius,clampf(radius*0.07,5.0,9.0))
	draw_circle(joy+stick*joystick_deadzone(),radius*0.39,Color("#a2d6c5"))
	var glyphs := {"Loot":"SEARCH","Inventory":"Inventory","Pause":"Pause","Lock":"LOCK","A":"AUTO","Menu":"MENU","Mute":"MUTED" if _audio_muted() else "SOUND ON","Abilities":"ABILITIES","Racial":"RACIAL","Speed":"%dx SPEED" % gameplay_speed}
	for key in buttons:
		var r:Rect2=buttons[key]
		plate(r,clampf(minf(r.size.x,r.size.y)*0.16,7,16),toggles.get(key,false) or key=="Attack")
		if key in ["Jump","Crouch","Attack","Attack Mode"]:
			var symbol_size:=clampf(r.size.y*0.37,24.0,36.0)
			var center:=r.position+Vector2(r.size.x*0.5,symbol_size)
			# Symbol artwork uses the same source geometry, simply translated.
			draw_symbol(key,center)
			label_at("AUTO ON" if key=="Attack Mode" and toggles.get(key,false) else key,
				Rect2(r.position+Vector2(0,r.size.y*0.52),Vector2(r.size.x,r.size.y*0.43)),clampi(roundi(r.size.y*0.21),16,22))
		else:
			label_at(glyphs.get(key,key),r,clampi(roundi(r.size.y*0.37),17,24))
	var title_width:=minf(405.0,w*0.40)
	plate(Rect2(16,16,title_width,139),12)
	draw_string(font,Vector2(30,47),hud_text,HORIZONTAL_ALIGNMENT_LEFT,-1,23,INK)
	draw_line(Vector2(30,55),Vector2(16+title_width-12,55),GOLD,1,true)
	draw_string(font,Vector2(30,142),combat_status,HORIZONTAL_ALIGNMENT_LEFT,-1,20,INK)
	if not combat_notice.is_empty():
		var notice_w:=font.get_string_size(combat_notice,HORIZONTAL_ALIGNMENT_LEFT,-1,21).x
		draw_string(font,Vector2((w-notice_w)*0.5,bottom_strip_y-14),combat_notice,HORIZONTAL_ALIGNMENT_LEFT,-1,21,GOLD)

func _draw_pc_hud() -> void:
	var w := size.x
	buttons = {
		"Abilities":Rect2(w*0.45,20,154,60),
		"Racial":Rect2(w*0.45,87,154,50),
		"Speed":Rect2(w*0.45+163,20,110,60),
		"Lock":Rect2(w-330,20,76,60),
		"A":Rect2(w-246,20,76,60),
		"Menu":Rect2(w-162,20,145,60),
		"Mute":Rect2(w-162,87,145,48)}
	if loot_available: buttons["Loot"]=Rect2(w-515,20,175,60)
	var glyphs := {"Lock":"LOCK","A":"AUTO","Menu":"MENU","Mute":"MUTED" if _audio_muted() else "SOUND ON","Loot":"SEARCH","Abilities":"ABILITIES","Racial":"RACIAL","Speed":"%dx SPEED" % gameplay_speed}
	for key in buttons:
		var rect: Rect2 = buttons[key]
		plate(rect,13,bool(toggles.get(key,false)))
		label_at(glyphs[key],rect,18 if key=="Mute" else 21)
	plate(Rect2(16,16,390,140),12)
	draw_string(font,Vector2(30,49),hud_text,HORIZONTAL_ALIGNMENT_LEFT,-1,24,INK)
	draw_line(Vector2(30,58),Vector2(390,58),GOLD,1,true)
	draw_string(font,Vector2(30,142),combat_status,HORIZONTAL_ALIGNMENT_LEFT,-1,21,INK)
	if not combat_notice.is_empty():
		var notice_width := font.get_string_size(combat_notice,HORIZONTAL_ALIGNMENT_LEFT,-1,22).x
		draw_string(font,Vector2(maxf(20,(w-notice_width)*0.5),size.y-44),combat_notice,HORIZONTAL_ALIGNMENT_LEFT,-1,22,GOLD)

func _input(event):
	if pc_mode:
		if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
			for key in buttons:
				if buttons[key].has_point(event.position):
					command.emit(key)
					get_viewport().set_input_as_handled()
					return
		return
	var center := joystick_center()
	if event is InputEventScreenTouch:
		if event.pressed:
			if event.position.distance_to(center)<joystick_radius()*1.16:
				finger = event.index
				stick = ((event.position-center)/joystick_deadzone()).limit_length()
				movement.emit(stick)
				queue_redraw()
				get_viewport().set_input_as_handled()
			else:
				for key in buttons:
					if buttons[key].has_point(event.position):
						command.emit(key)
						get_viewport().set_input_as_handled()
						break
		elif event.index == finger:
			finger = -1
			stick = Vector2.ZERO
			movement.emit(stick)
			queue_redraw()
			get_viewport().set_input_as_handled()
	elif event is InputEventScreenDrag and event.index == finger:
		stick = ((event.position-center)/joystick_deadzone()).limit_length()
		movement.emit(stick)
		queue_redraw()
		get_viewport().set_input_as_handled()
