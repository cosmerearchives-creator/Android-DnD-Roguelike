extends Control
## Camera targeting while the world SceneTree is paused. No combat resources
## are spent until the owning world validates and commits the selected target.
signal confirmed(enemy:CharacterBody3D,ground:Vector3)
signal cancelled
const GOLD=Color("#f2cb82")
const RED=Color("#fc8e72")
const FOOT=0.3048
var game:Node3D
var selected_action:String=""
var target_mode:String=""
var chosen_enemy:CharacterBody3D
var chosen_ground:Vector3=Vector3.ZERO
var can_confirm:bool=false
var _finishing:bool=false
var radius_ft:float=0.0
var is_area:bool=false
var max_range_ft:float=0.0
var hint:Label
var confirm_button:Button
var action_picker:OptionButton
var cancel_button:Button
# Phone: one finger either drags to look around or taps to pick a target.
const TAP_SLOP:=16.0
var _look_finger:int=-1
var _look_from:Vector2
var _looking:bool=false

func begin(world:Node3D,action:String,mode:String,range_feet:float=60.0,area:bool=false)->void:
	game=world
	selected_action=action
	target_mode=mode
	max_range_ft=range_feet
	is_area=area
	radius_ft=20.0 if action in ["Sleep","Fog Cloud","Fireball"] else 10.0 if action=="Faerie Fire" else 5.0 if action=="Grease" else 15.0 if action=="Create or Destroy Water" else 0.0
	process_mode=Node.PROCESS_MODE_ALWAYS
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter=Control.MOUSE_FILTER_STOP
	set_process_input(true)
	if is_inside_tree():
		_configure_mobile_controls()
		_set_hint()

func _ready()->void:
	var top:=PanelContainer.new()
	top.name="TargetingHint"
	top.position=Vector2(24,18)
	top.custom_minimum_size=Vector2(450,44)
	top.mouse_filter=Control.MOUSE_FILTER_IGNORE
	add_child(top)
	hint=Label.new()
	hint.name="TargetingText"
	hint.add_theme_color_override("font_color",GOLD)
	hint.add_theme_font_size_override("font_size",19)
	top.add_child(hint)
	confirm_button=Button.new()
	confirm_button.name="ConfirmTarget"
	confirm_button.text="Confirm"
	confirm_button.anchor_left=1.0
	confirm_button.anchor_right=1.0
	confirm_button.anchor_top=1.0
	confirm_button.anchor_bottom=1.0
	confirm_button.offset_left=-192
	confirm_button.offset_right=-28
	confirm_button.offset_top=-96
	confirm_button.offset_bottom=-44
	confirm_button.process_mode=Node.PROCESS_MODE_ALWAYS
	confirm_button.pressed.connect(_commit)
	add_child(confirm_button)
	action_picker=OptionButton.new()
	action_picker.name="MobileActionPicker"
	action_picker.process_mode=Node.PROCESS_MODE_ALWAYS
	action_picker.visible=false
	action_picker.item_selected.connect(_mobile_action_changed)
	add_child(action_picker)
	cancel_button=Button.new()
	cancel_button.name="CancelMobileTargeting"
	cancel_button.text="Cancel"
	cancel_button.process_mode=Node.PROCESS_MODE_ALWAYS
	cancel_button.visible=false
	cancel_button.pressed.connect(_cancel)
	add_child(cancel_button)
	_set_hint()

func _configure_mobile_controls()->void:
	if target_mode!="Mobile" or not is_instance_valid(game) or not is_instance_valid(game.hud):return
	var rect:Rect2=game.hud.touch_layout()["Tactical Strike"]
	confirm_button.set_anchors_and_offsets_preset(Control.PRESET_TOP_LEFT)
	confirm_button.position=rect.position
	confirm_button.size=rect.size
	confirm_button.text="STRIKE"
	# Solid, so the Tactical Strike button underneath does not show through.
	for state in ["normal","hover","pressed","disabled"]:
		var fill:=StyleBoxFlat.new()
		fill.bg_color=Color("#262020") if state=="disabled" else Color("#7a2f22")
		fill.border_color=Color("#c8a57f")
		fill.set_border_width_all(3)
		fill.set_corner_radius_all(10)
		confirm_button.add_theme_stylebox_override(state,fill)
	confirm_button.add_theme_font_size_override("font_size",28)
	var banner:=hint.get_parent() as Control
	banner.position=Vector2(get_viewport_rect().size.x*0.5-225.0,126.0)
	action_picker.visible=true
	action_picker.position=Vector2(get_viewport_rect().size.x*0.5-153.0,68.0)
	action_picker.custom_minimum_size=Vector2(306.0,50.0)
	action_picker.size=Vector2(306.0,50.0)
	action_picker.clear()
	var chosen:int=-1
	for entry in game.player_controls._action_definitions():
		if not bool(entry.get("implemented",true)):continue
		var kind:String=str(entry.get("kind",""))
		if kind!="weapon" and not (kind=="spell" and (str(entry.get("target",""))=="enemy" or bool(entry.get("area",false)))):continue
		var id:String=str(entry.get("id",""))
		action_picker.add_item(id)
		if id==selected_action:chosen=action_picker.item_count-1
	if action_picker.item_count>0:
		action_picker.select(maxi(0,chosen))
		if chosen<0:_mobile_action_changed(0)
	cancel_button.visible=true
	cancel_button.position=Vector2(get_viewport_rect().size.x-176.0,126.0)
	cancel_button.size=Vector2(148.0,48.0)

func _mobile_action_changed(index:int)->void:
	if target_mode!="Mobile" or not is_instance_valid(game) or index<0 or index>=action_picker.item_count:return
	var id:String=action_picker.get_item_text(index)
	var record:Dictionary=game.player_controls._action_record(id)
	if record.is_empty():return
	selected_action=id
	game.target_action=id
	game.active_combat_action=id
	if game.action_preferences!=null:game.action_preferences.select(id)
	game._update_active_attack_display()
	max_range_ft=game._player_attack_range()/FOOT if str(record.get("kind",""))=="weapon" else float(game.CLASS_CASTING.SPELLS.detail(id).get("range",60.0))
	is_area=bool(record.get("area",false))
	radius_ft=20.0 if id in ["Sleep","Fog Cloud","Fireball"] else 10.0 if id=="Faerie Fire" else 5.0 if id=="Grease" else 15.0 if id=="Create or Destroy Water" else 0.0
	chosen_enemy=null
	can_confirm=false
	_set_hint()
	queue_redraw()

func _set_hint()->void:
	if is_instance_valid(hint):
		if target_mode=="Mobile":
			hint.text="TACTICAL STRIKE: drag to look, tap a target, then STRIKE"
		elif target_mode in ["Hold","QT"]:
			hint.text=selected_action+"  |  Release to cast  |  Esc cancels"
		else:
			hint.text=selected_action+"  |  Click target/ground  |  Confirm  |  Esc cancels"
	if is_instance_valid(confirm_button):
		confirm_button.visible=target_mode in ["Tactical","Mobile"]
		confirm_button.disabled=not can_confirm

func _target_valid(enemy:CharacterBody3D)->bool:
	if not is_instance_valid(game) or not is_instance_valid(enemy):return false
	if not game.enemies.target_is_alive(enemy):return false
	if game.enemies.flat_distance(game.player.global_position,enemy.global_position)>max_range_ft*FOOT:return false
	# Sacred Flame ignores cover; the creature must still be visible.
	if selected_action=="Sacred Flame":return game._player_can_see(enemy)
	return game._player_can_see(enemy) and not game._line_blocked(game.player,enemy)

func _ground_from_mouse(position:Vector2)->Variant:
	if not is_instance_valid(game) or not is_instance_valid(game.camera):return null
	return game._spell_ground_point(position)

func _pick_target(position:Vector2)->CharacterBody3D:
	if not is_instance_valid(game) or not is_instance_valid(game.enemies):return null
	var nearest:CharacterBody3D=null
	var distance:float=45.0
	for mob in game.enemies.mobs:
		var body:CharacterBody3D=mob.get("body")
		if not _target_valid(body):continue
		if game.camera.is_position_behind(body.global_position+Vector3.UP):continue
		var screen:Vector2=game.camera.unproject_position(body.global_position+Vector3.UP*0.8)
		var difference:float=screen.distance_to(position)
		if difference<distance:
			nearest=body
			distance=difference
	return nearest

func _preview(position:Vector2)->void:
	can_confirm=false
	chosen_enemy=null
	var ground:Variant=_ground_from_mouse(position)
	var picked:CharacterBody3D=_pick_target(position)
	if is_instance_valid(picked):
		chosen_enemy=picked
		chosen_ground=picked.global_position
		can_confirm=true
	elif ground is Vector3:
		if is_area and game.player.global_position.distance_to(ground)<=max_range_ft*FOOT and game._spell_point_is_valid(selected_action,ground):
			chosen_enemy=null
			chosen_ground=ground
			can_confirm=true
		elif not is_area:
			can_confirm=false
			chosen_enemy=null
		else:
			can_confirm=false
	if is_instance_valid(game) and can_confirm:
		var facing:Vector3=chosen_ground-game.player.global_position
		facing.y=0.0
		if facing.length_squared()>0.001:
			game.player.rotation.y=atan2(facing.x,facing.z)
	_set_hint()
	queue_redraw()

func _gui_input(event:InputEvent)->void:
	if target_mode=="Mobile":
		if event is InputEventScreenTouch:
			if event.pressed and _look_finger<0 and not _touch_is_on_controls(event.position):
				_look_finger=event.index
				_look_from=event.position
				_looking=false
			elif not event.pressed and event.index==_look_finger:
				_look_finger=-1
				if not _looking:_preview(event.position)
			accept_event()
		elif event is InputEventScreenDrag:
			if event.index==_look_finger:
				if not _looking and event.position.distance_to(_look_from)>TAP_SLOP:_looking=true
				if _looking:look(event.relative)
			accept_event()
		elif event is InputEventMouseButton and event.pressed and event.button_index==MOUSE_BUTTON_LEFT and event.device!=InputEvent.DEVICE_ID_EMULATION:
			if not _touch_is_on_controls(event.position):_preview(event.position)
			accept_event()
		return
	if event is InputEventMouseMotion and target_mode!="QT":
		_preview(event.position)
		accept_event()
	elif event is InputEventMouseButton:
		if event.button_index==MOUSE_BUTTON_LEFT:
			if event.pressed:
				_preview(event.position)
				accept_event()
			elif target_mode=="Hold":
				if can_confirm:_commit()
				else:_cancel()
				accept_event()
			elif target_mode=="QT":
				accept_event()
		elif event.button_index==MOUSE_BUTTON_RIGHT and event.pressed:
			_cancel()
			accept_event()

## Turn the view and the character while time is stopped. No movement.
func look(drag:Vector2)->void:
	if not is_instance_valid(game) or not is_instance_valid(game.camera):return
	var turn:float=-drag.x*game.MOUSE_SENSITIVITY
	if game.first_person:
		game.camera_yaw+=turn
		game.camera_pitch=clampf(game.camera_pitch+drag.y*game.MOUSE_SENSITIVITY,deg_to_rad(-75),deg_to_rad(85))
		game.player.rotation.y=game.camera_yaw+PI
	else:
		game.yaw+=turn
		game.player.rotation.y+=turn
	game.player_camera.update_camera()
	# Closing targeting restores the camera: keep the direction now faced.
	game.tactical_camera_restore=game.camera.global_transform
	queue_redraw()

func _touch_is_on_controls(position:Vector2)->bool:
	return (is_instance_valid(confirm_button) and confirm_button.get_global_rect().has_point(position)) or (is_instance_valid(action_picker) and action_picker.get_global_rect().has_point(position)) or (is_instance_valid(cancel_button) and cancel_button.get_global_rect().has_point(position))

func _input(event:InputEvent)->void:
	if _finishing:return
	if target_mode=="QT" and event is InputEventMouseMotion:
		game.camera.rotate_y(-event.relative.x*0.003)
		game.camera.rotation.x=clampf(game.camera.rotation.x-event.relative.y*0.003,-1.48,1.48)
		_preview(get_viewport_rect().size*0.5)
		get_viewport().set_input_as_handled()
		return
	if event is InputEventKey and event.keycode==KEY_TAB and not event.pressed and target_mode=="QT":
		if can_confirm:_commit()
		else:_cancel()
		get_viewport().set_input_as_handled()
	elif event is InputEventKey and event.pressed and event.keycode==KEY_ESCAPE:
		_cancel()
		get_viewport().set_input_as_handled()
	# During hold mode the original attack press occurred before this overlay
	# existed. A release outside its rectangle must still cancel or confirm.
	elif event is InputEventMouseButton and not event.pressed and event.button_index==MOUSE_BUTTON_LEFT and target_mode=="Hold":
		if can_confirm:_commit()
		else:_cancel()
		get_viewport().set_input_as_handled()

	elif event is InputEventKey:
		get_viewport().set_input_as_handled()
	elif target_mode=="QT" and event is InputEventMouseButton:
		get_viewport().set_input_as_handled()

func _cancel()->void:
	if _finishing:return
	_finishing=true
	cancelled.emit()

func _commit()->void:
	if _finishing or not can_confirm:return
	_finishing=true
	confirmed.emit(chosen_enemy,chosen_ground)

func _ring(world_pos:Vector3,radius:float,color:Color)->void:
	if not is_instance_valid(game) or not is_instance_valid(game.camera):return
	var points:=PackedVector2Array()
	for i in 49:
		var angle:float=TAU*float(i)/48.0
		var at:Vector3=world_pos+Vector3(cos(angle),0,sin(angle))*radius+Vector3.UP*0.13
		points.append(game.camera.unproject_position(at))
	draw_polyline(points,color,2.5,true)

func _draw()->void:
	if target_mode=="QT":
		var reticle:=get_viewport_rect().size*0.5
		draw_circle(reticle,4.0,Color("#f5e8c8"))
		draw_arc(reticle,9.0,0.0,TAU,32,GOLD,1.5,true)
	if not can_confirm or not is_instance_valid(game):return
	var center:Vector3=chosen_ground+Vector3.UP*0.1
	if is_instance_valid(chosen_enemy):center=chosen_enemy.global_position
	_ring(center,0.5,GOLD)
	if is_area:
		if selected_action=="Burning Hands":
			var start:Vector3=game.player.global_position+Vector3.UP*0.1
			var forward:Vector3=(center-start)*Vector3(1,0,1)
			if forward.length_squared()>0.001:
				forward=forward.normalized()*15.0*FOOT
				var side:=Vector3(-forward.z,0,forward.x)*0.5
				draw_polyline(PackedVector2Array([game.camera.unproject_position(start),game.camera.unproject_position(start+forward+side),game.camera.unproject_position(start+forward-side),game.camera.unproject_position(start)]),GOLD,2.0,true)
		elif radius_ft>0.0:_ring(chosen_ground,radius_ft*FOOT,GOLD)
		elif selected_action=="Thunderwave":_ring(game.player.global_position,15.0*FOOT,GOLD)
	if is_area and is_instance_valid(game.enemies):
		var center_point:Vector3=chosen_ground
		if selected_action=="Thunderwave":center_point=game.player.global_position
		var radius:float=radius_ft*FOOT if radius_ft>0.0 else (15.0*FOOT if selected_action=="Thunderwave" else 0.0)
		for mob in game.enemies.mobs:
			var body:CharacterBody3D=mob.get("body")
			if not is_instance_valid(body) or not game.enemies.target_is_alive(body):continue
			var offset:Vector3=body.global_position-center_point
			offset.y=0.0
			var affected:bool=radius>0.0 and offset.length()<=radius
			if selected_action=="Burning Hands":
				var forward:Vector3=chosen_ground-game.player.global_position
				forward.y=0.0
				var toward:Vector3=body.global_position-game.player.global_position
				toward.y=0.0
				affected=forward.length_squared()>0.001 and game.CLASS_CASTING.in_self_area("Burning Hands",Vector2(toward.x,toward.z),Vector2(forward.normalized().x,forward.normalized().z),FOOT) and not game._line_blocked(game.player,body)
			if selected_action=="Thunderwave":
				var front:Vector3=chosen_ground-game.player.global_position
				front.y=0.0
				var toward:Vector3=body.global_position-game.player.global_position
				toward.y=0.0
				affected=front.length_squared()>0.001 and game.CLASS_CASTING.in_self_area("Thunderwave",Vector2(toward.x,toward.z),Vector2(front.normalized().x,front.normalized().z),FOOT) and not game._line_blocked(game.player,body)
			elif selected_action=="Grease":affected=game.CLASS_CASTING.in_grease(body.global_position,chosen_ground,FOOT)
			elif selected_action in ["Faerie Fire","Create or Destroy Water"]:
				var side:float=10.0*FOOT if selected_action=="Faerie Fire" else game._water_area_half_width(game._spell_slot_level(selected_action))
				affected=absf(offset.x)<=side and absf(offset.z)<=side
			if affected:_ring(body.global_position,0.48,RED)
	if selected_action=="Chain Lightning" and is_instance_valid(chosen_enemy):
		_ring(chosen_enemy.global_position,30.0*FOOT,GOLD)
		for mob in game.enemies.mobs:
			var body:CharacterBody3D=mob.get("body")
			if body==chosen_enemy or not _target_valid(body):continue
			if chosen_enemy.global_position.distance_to(body.global_position)<=30.0*FOOT:
				_ring(body.global_position,0.35,RED)
