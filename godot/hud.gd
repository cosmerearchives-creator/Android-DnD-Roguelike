extends Control
const SPELL_ART=preload("res://spell_icon_registry.gd")
const ACTION_ART=preload("res://action_icon_registry.gd")
signal command(name: String)
signal movement(value: Vector2)
const GOLD = Color("#cfb576")
const INK = Color("#f3dfb8")
const TEAL = Color("#0b292e")
var stick := Vector2.ZERO
var finger := -1
var toggles := {}
var mobile_first_person:bool=false
var font: Font = ThemeDB.fallback_font
var hud_text := "FORESTS OF HELL"
var combat_status := "HP 20/20   AC 10"
var combat_notice := ""
var gameplay_speed:int=1
var buttons := {}
var pc_mode := false
var loot_available := false
# Compact desktop HUD: pure presentation of real combat counters.
var clock_text:="08:00 AM"
var hp_current:int=18
var hp_max:int=18
var mana_current:int=2
var mana_max:int=2
var action_count:int=1
var bonus_count:int=1
## Seconds until the action / bonus action is usable again (0 when ready).
var action_left:float=0.0
var bonus_left:float=0.0
const COOLDOWN_SECONDS:=6.0
var testing_branch_room:bool=false
var primary_action:String="Sacred Flame"
var primary_weapon:String=""
var _primary_art:Texture2D
var primary_weapon_holder:Control

func set_primary_action(id:String,weapon_id:String="")->void:
	if primary_action==id and primary_weapon==weapon_id:
		return
	_primary_art=null
	primary_action=id
	primary_weapon=weapon_id
	tooltip_text=id
	if is_instance_valid(primary_weapon_holder):
		primary_weapon_holder.queue_free()
		primary_weapon_holder=null
	# Normal attacks never show the equipped weapon's 3D model. Both PC
	# and mobile HUDs use the same universal gold attack icon. A special
	# ability granted by gear is still distinct from this base attack.
	queue_redraw()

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
	var w:float=size.x
	var h:float=size.y
	var margin:float=maxf(14.0,minf(w,h)*0.027)
	var gap:float=clampf(w*0.010,8.0,18.0)
	var button_h:float=clampf(h*0.154,71.0,105.0)
	var button_w:float=clampf(w*0.126,113.0,186.0)
	var right_x:float=w-margin-(button_w*2.0+gap)
	var combat_bottom_y:float=h-margin-button_h
	var combat_top_y:float=combat_bottom_y-button_h-gap
	# The shared health/mana plate occupies the center of the bottom edge.
	# Inventory and Pause flank that plate, with their bottoms aligned to it.
	var s:float=clampf(minf(w/1648.0,h/900.0)*0.82,0.64,1.05)
	var bar_w:float=436.0*s
	var bar_x:float=(w-bar_w)*0.5
	var side_gap:float=clampf(w*0.009,8.0,15.0)
	# Cap right utility width before the combat buttons to avoid overlaps on smaller screens.
	var available_right:float=right_x-(bar_x+bar_w+side_gap+gap)
	var utility_w:float=minf(clampf(w*0.11,78.0,170.0),maxf(44.0,available_right))
	var utility_h:float=clampf(h*0.085,50.0,61.0)
	var utility_y:float=h-margin-utility_h
	var controls:Dictionary={
		"Jump":Rect2(right_x,combat_top_y,button_w,button_h),
		"Crouch":Rect2(right_x+button_w+gap,combat_top_y,button_w,button_h),
		"Attack":Rect2(right_x,combat_bottom_y,button_w,button_h),
		"Tactical Strike":Rect2(right_x+button_w+gap,combat_bottom_y,button_w,button_h),
		"Inventory":Rect2(bar_x-utility_w-side_gap,utility_y,utility_w,utility_h),
		"Pause":Rect2(bar_x+bar_w+side_gap,utility_y,utility_w,utility_h),
		"Lock":Rect2(w-margin-350.0,margin,74.0,56.0),
		"A":Rect2(w-margin-268.0,margin,74.0,56.0),
		"Zoom In":Rect2(margin,margin+45.0,78.0,54.0),
		"Zoom Out":Rect2(margin+86.0,margin+45.0,78.0,54.0),
		"Camera View":Rect2(margin+172.0,margin+45.0,110.0,54.0)}
	if loot_available:
		controls["Loot"]=Rect2(right_x,combat_top_y-clampf(button_h*0.64,52.0,70.0)-gap,button_w*2.0+gap,clampf(button_h*0.64,52.0,70.0))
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
	draw_arc(joy,radius,0,TAU,80,GOLD,2.5,true)
	draw_arc(joy,radius-9,0,TAU,80,GOLD,1.0,true)
	for i in range(4):
		diamond(joy+Vector2.RIGHT.rotated(i*PI/2)*radius,clampf(radius*0.07,5.0,9.0))
	draw_circle(joy+stick*joystick_deadzone(),radius*0.39,Color("#a2d6c5"))
	var glyphs := {"Loot":"SEARCH","Inventory":"Inventory","Pause":"Pause","Lock":"LOCK","A":"AUTO","Zoom In":"+","Zoom Out":"−","Camera View":"3RD" if mobile_first_person else "1ST"}
	for key in buttons:
		var r:Rect2=buttons[key]
		plate(r,clampf(minf(r.size.x,r.size.y)*0.16,7,16),toggles.get(key,false) or key=="Attack")
		if key in ["Jump","Crouch","Attack","Tactical Strike"]:
			var symbol_size:=clampf(r.size.y*0.37,24.0,36.0)
			var center:=r.position+Vector2(r.size.x*0.5,symbol_size)
			# Symbol artwork uses the same source geometry, simply translated.
			draw_symbol(key,center)
			label_at(key,
				Rect2(r.position+Vector2(0,r.size.y*0.52),Vector2(r.size.x,r.size.y*0.43)),clampi(roundi(r.size.y*0.21),16,22))
		else:
			label_at(glyphs.get(key,key),r,clampi(roundi(r.size.y*0.28),15,24) if key=="Camera View" else clampi(roundi(r.size.y*0.37),17,24))
	_draw_shared_hud()

func _minimal_plate(r:Rect2,cut:float,stroke:Color=Color("#cfad93"))->void:
	var p:Vector2=r.position
	var e:Vector2=r.end
	var pts:=PackedVector2Array([
		p+Vector2(cut,0),Vector2(e.x-cut,p.y),Vector2(e.x,p.y+cut),
		Vector2(e.x,e.y-cut),e-Vector2(cut,0),p+Vector2(cut,r.size.y),
		Vector2(p.x,e.y-cut),p+Vector2(0,cut)])
	draw_colored_polygon(pts,Color(0.025,0.024,0.025,0.91))
	pts.append(pts[0])
	draw_polyline(pts,stroke,1.4,true)

func _minimal_text(value:String,r:Rect2,px:int,color:Color=Color("#f3e5d6"))->void:
	var width:float=font.get_string_size(value,HORIZONTAL_ALIGNMENT_LEFT,-1,px).x
	draw_string(font,Vector2(r.get_center().x-width*0.5,r.get_center().y+px*0.34),
		value,HORIZONTAL_ALIGNMENT_LEFT,-1,px,color)

func _draw_flame_icon(center:Vector2,s:float)->void:
	draw_colored_polygon(PackedVector2Array([
		center+Vector2(-s*0.50,s*0.65),center+Vector2(-s*0.58,s*0.06),
		center+Vector2(-s*0.04,-s*0.42),center+Vector2(s*0.38,-s*0.95),
		center+Vector2(s*0.33,-s*0.14),center+Vector2(s*0.67,-s*0.37),
		center+Vector2(s*0.50,s*0.44),center+Vector2(0,s*0.72)
	]),Color("#b92e09"))
	draw_colored_polygon(PackedVector2Array([
		center+Vector2(-s*0.26,s*0.58),center+Vector2(-s*0.22,-s*0.02),
		center+Vector2(s*0.19,-s*0.57),center+Vector2(s*0.12,s*0.05),
		center+Vector2(s*0.42,-s*0.08),center+Vector2(s*0.26,s*0.56)
	]),Color("#ffd43d"))

func _draw_run_icon(center:Vector2,s:float)->void:
	var ink:=Color("#efe4d0")
	draw_circle(center+Vector2(s*0.31,-s*0.42),s*0.19,ink)
	draw_line(center+Vector2(s*0.14,-s*0.21),center+Vector2(-s*0.16,s*0.20),ink,maxf(2,s*0.20),true)
	draw_line(center+Vector2(-s*0.06,-s*0.08),center+Vector2(-s*0.56,-s*0.16),ink,maxf(2,s*0.11),true)
	draw_line(center+Vector2(-s*0.12,s*0.12),center+Vector2(s*0.47,s*0.37),ink,maxf(2,s*0.13),true)
	draw_line(center+Vector2(-s*0.16,s*0.19),center+Vector2(-s*0.55,s*0.55),ink,maxf(2,s*0.12),true)
	for i in 3:
		draw_line(center+Vector2(-s*(0.54+i*0.09),s*(0.05+i*0.12)),
			center+Vector2(-s*(0.82+i*0.09),s*(0.05+i*0.12)),ink,1.3,true)

## Greys the plate out while spent; the ready colour fills back in from the
## bottom as the timer runs down.
func _draw_cooldown(r:Rect2,left:float,ready:bool)->void:
	if ready:return
	var progress:float=clampf(1.0-left/COOLDOWN_SECONDS,0.0,1.0)
	var inner:Rect2=r.grow(-3.0)
	draw_rect(inner,Color(0.12,0.12,0.13,0.62))
	var fill_h:float=inner.size.y*progress
	draw_rect(Rect2(inner.position.x,inner.end.y-fill_h,inner.size.x,fill_h),Color(0.81,0.71,0.46,0.30))
	if progress>0.0:
		draw_line(Vector2(inner.position.x,inner.end.y-fill_h),Vector2(inner.end.x,inner.end.y-fill_h),GOLD,1.2)

func _draw_pc_hud() -> void:
	buttons={}
	_draw_shared_hud()

func _draw_shared_hud() -> void:
	var w:float=size.x
	var h:float=size.y
	var s:float=clampf(minf(w/1648.0,h/900.0)*0.82,0.64,1.05)
	var clock_rect:=Rect2(Vector2((w-198.0*s)*0.5,11.0*s),Vector2(198.0,46.0)*s)
	_minimal_plate(clock_rect,11.0*s)
	_minimal_text(clock_text,clock_rect,27*s)
	var bar_width:float=436.0*s
	var bar_h:float=37.0*s
	var bar_x:float=(w-bar_width)*0.5
	var bar_y:float=h-23.0*s-bar_h
	var bar_rect:=Rect2(bar_x,bar_y,bar_width,bar_h)
	_minimal_plate(bar_rect,11.0*s)
	var inside:=bar_rect.grow(-7.0*s)
	var half:float=inside.size.x*0.5
	var health_ratio:float=clampf(float(hp_current)/maxf(1.0,float(hp_max)),0.0,1.0)
	var mana_ratio:float=clampf(float(mana_current)/maxf(1.0,float(mana_max)),0.0,1.0)
	draw_rect(Rect2(inside.position,Vector2(half,inside.size.y)),Color("#360909"))
	draw_rect(Rect2(inside.position+Vector2(half,0),Vector2(half,inside.size.y)),Color("#08203a"))
	draw_rect(Rect2(inside.position,Vector2(half*health_ratio,inside.size.y)),Color("#d81816"))
	draw_rect(Rect2(inside.position+Vector2(half,0),Vector2(half*mana_ratio,inside.size.y)),Color("#1165d0"))
	draw_line(Vector2(bar_x+bar_width*0.5,bar_y+5*s),Vector2(bar_x+bar_width*0.5,bar_y+bar_h-5*s),Color("#e8c8a5"),2*s,true)
	_minimal_text("%d / %d" % [hp_current,hp_max],Rect2(bar_x,bar_y,bar_width*0.5,bar_h),24*s)
	_minimal_text("%d / %d" % [mana_current,mana_max],Rect2(bar_x+bar_width*0.5,bar_y,bar_width*0.5,bar_h),24*s)
	var gaps:float=12*s
	var widths: Array[float]=[70*s,98*s,98*s,70*s]
	var total:float=widths[0]+widths[1]+widths[2]+widths[3]+gaps*3
	var cursor:float=(w-total)*0.5
	var icon_y:float=bar_y-54*s
	var icon_h:float=43*s
	if pc_mode: buttons={}
	for index in 4:
		var r:=Rect2(cursor,icon_y,widths[index],icon_h)
		# The phone's action switcher is taller and wider, easy to hit.
		if index==0 and not pc_mode:r=Rect2(cursor-52*s,icon_y-62*s,122*s,icon_h+62*s)
		_minimal_plate(r,10*s)
		match index:
			0:
				var art:Texture2D=primary_icon()
				var art_box:=Rect2(r.position+Vector2(12*s,2*s),Vector2(46*s,39*s))
				if not pc_mode:
					art_box=Rect2(r.position+Vector2(29*s,8*s),Vector2(64*s,60*s))
					_minimal_text("CHANGE",Rect2(r.position+Vector2(0,72*s),Vector2(r.size.x,28*s)),20*s,GOLD)
				if art!=null:
					draw_texture_rect(art,art_box,false)
				elif primary_action in ["Sacred Flame","Fire Bolt","Guiding Bolt","Burning Hands"]:
					_draw_flame_icon(art_box.get_center(),23*s)
				else:
					_minimal_text("✦",art_box,31*s)
				buttons["Active Attack"]=r
			1:
				var action_ready:bool=action_count>0
				draw_circle(r.position+Vector2(28*s,21.5*s),11*s,Color("#eee5d0") if action_ready else Color("#6b6761"))
				_minimal_text("%d/1" % action_count if action_ready else "%.1fs" % action_left,Rect2(r.position+Vector2(39*s,0),Vector2(56*s,icon_h)),22*s,Color("#f3e5d6") if action_ready else Color("#a9a39a"))
				_draw_cooldown(r,action_left,action_ready)
			2:
				var d:=r.position+Vector2(28*s,21.5*s)
				var bonus_ready:bool=bonus_count>0
				draw_colored_polygon(PackedVector2Array([d+Vector2(0,-11*s),d+Vector2(11*s,0),d+Vector2(0,11*s),d+Vector2(-11*s,0)]),Color("#eee5d0") if bonus_ready else Color("#6b6761"))
				_minimal_text("%d/1" % bonus_count if bonus_ready else "%.1fs" % bonus_left,Rect2(r.position+Vector2(39*s,0),Vector2(56*s,icon_h)),22*s,Color("#f3e5d6") if bonus_ready else Color("#a9a39a"))
				_draw_cooldown(r,bonus_left,bonus_ready)
			3:
				_draw_run_icon(r.get_center(),22*s)
		cursor+=widths[index]+gaps
	if not combat_notice.is_empty():
		var notice_rect:=Rect2((w-480*s)*0.5,icon_y-(54 if pc_mode else 108)*s,480*s,38*s)
		_minimal_text(combat_notice,notice_rect,20*s,Color("#efdcb8"))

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

func primary_icon()->Texture2D:
	if _primary_art!=null:return _primary_art
	var icon_id:String="Mindcrystal Staff" if primary_action=="Weapon Attack" and primary_weapon=="mindcrystal_staff" else primary_action
	var art:Texture2D=ACTION_ART.texture_for(icon_id)
	if art==null:art=SPELL_ART.texture_for(primary_action)
	_primary_art=art
	return _primary_art
