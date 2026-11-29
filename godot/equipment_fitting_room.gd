extends Control
## Developer fitting room for original supplied weapon GLBs and 66-bone clips.
## All changes are relative to hand bone, never alter source skeleton geometry.
const WEAPON=preload("res://weapon_catalog.gd")
const FIT=preload("res://weapon_fit_profiles.gd")
const SHARED=preload("res://humanoid_shared_animations.gd")
const APPEARANCE=preload("res://character_appearance.gd")
const RACES=preload("res://race_catalog.gd")
const ART=preload("res://creator_ui/creator_fantasy_theme.gd")
const FACE=preload("res://hud_serif.ttf")
var viewer:SubViewport
var turntable:Node3D
var camera:Camera3D
var model:Node3D
var animator:AnimationPlayer
var weapon_select:OptionButton
var variant_select:OptionButton
var hand_select:OptionButton
var animation_select:OptionButton
var speed:HSlider
var timeline:HSlider
var speed_label:Label
var time_label:Label
var status:Label
var override_clip:CheckBox
var controls:Dictionary={}
var grip_controls:Dictionary={}
var grip_enabled:CheckBox
var wrist_enabled:CheckBox
var wrist_controls:Dictionary={}
var grip_modified:bool=false
var weapon_keys:Array=[]
var edited_weapon:String=""
var edited_variant:int=0
var edited_hand:String="Main Hand"
var edited_clip:String=""
var current_speed:float=1.0
var preview_appearance:Dictionary={}
var race_picker:OptionButton
var body_sliders:Dictionary={}
var _restoring:bool=false
var _dragging:bool=false
var _panning:bool=false
var pan_mode:CheckBox
var _paused:bool=false

func _style()->StyleBoxFlat:
	var style:=StyleBoxFlat.new()
	style.bg_color=Color("#211c17")
	style.border_color=Color("#756149")
	style.set_border_width_all(1)
	style.set_content_margin_all(10)
	style.set_corner_radius_all(5)
	return style

func _label(label:String,size:int=21)->Label:
	var l:=Label.new()
	l.text=label
	l.add_theme_font_override("font",FACE)
	l.add_theme_font_size_override("font_size",size)
	l.add_theme_color_override("font_color",Color("#ddc6a0"))
	l.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	return l

func _button(label:String,fn:Callable)->Button:
	var b:=Button.new()
	b.text=label
	b.custom_minimum_size=Vector2(180,48)
	b.add_theme_stylebox_override("normal",_style())
	b.add_theme_stylebox_override("hover",_style())
	b.add_theme_stylebox_override("pressed",_style())
	b.add_theme_font_override("font",FACE)
	b.add_theme_font_size_override("font_size",20)
	b.pressed.connect(fn)
	return b

func _selector(container:VBoxContainer,name:String)->OptionButton:
	container.add_child(_label(name,20))
	var result:=OptionButton.new()
	result.custom_minimum_size.y=45
	result.add_theme_stylebox_override("normal",_style())
	result.add_theme_font_override("font",FACE)
	container.add_child(result)
	return result

func _ready()->void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	var background:=ColorRect.new()
	background.color=Color("#15130f")
	add_child(background)
	background.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	var layout:=VBoxContainer.new()
	layout.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	layout.add_theme_constant_override("separation",7)
	add_child(layout)
	var top:=HBoxContainer.new()
	layout.add_child(top)
	top.add_child(_button("Back to Main Menu",func():get_tree().change_scene_to_file("res://front_menu.tscn")))
	var title:=_label("EQUIPMENT FITTING ROOM",30)
	title.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	title.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	top.add_child(title)
	var middle:BoxContainer=HBoxContainer.new() if get_viewport_rect().size.x>get_viewport_rect().size.y else VBoxContainer.new()
	middle.size_flags_vertical=Control.SIZE_EXPAND_FILL
	layout.add_child(middle)
	var viewport_panel:=PanelContainer.new()
	viewport_panel.add_theme_stylebox_override("panel",_style())
	viewport_panel.custom_minimum_size=Vector2(450,460) if middle is HBoxContainer else Vector2(350,360)
	viewport_panel.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	viewport_panel.size_flags_vertical=Control.SIZE_EXPAND_FILL
	middle.add_child(viewport_panel)
	var holder:=SubViewportContainer.new()
	holder.stretch=true
	holder.mouse_filter=Control.MOUSE_FILTER_STOP
	viewport_panel.add_child(holder)
	viewer=SubViewport.new()
	viewer.size=Vector2i(660,720)
	viewer.transparent_bg=true
	viewer.own_world_3d=true
	viewer.render_target_update_mode=SubViewport.UPDATE_ALWAYS
	holder.add_child(viewer)
	turntable=Node3D.new()
	viewer.add_child(turntable)
	var lighting:=DirectionalLight3D.new()
	lighting.rotation_degrees=Vector3(-28,-32,0)
	lighting.light_energy=2.1
	viewer.add_child(lighting)
	var fill:=DirectionalLight3D.new()
	fill.rotation_degrees=Vector3(-20,132,0)
	fill.light_energy=0.85
	viewer.add_child(fill)
	camera=Camera3D.new()
	camera.projection=Camera3D.PROJECTION_ORTHOGONAL
	camera.size=2.65
	camera.position=Vector3(0,1.05,4)
	viewer.add_child(camera)
	camera.current=true
	camera.look_at(Vector3(0,1.05,0))
	holder.gui_input.connect(_camera_input)
	var scroll:=ScrollContainer.new()
	scroll.custom_minimum_size=Vector2(485,390)
	scroll.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	scroll.size_flags_vertical=Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED
	middle.add_child(scroll)
	var v:=VBoxContainer.new()
	v.custom_minimum_size.x=445
	v.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	v.add_theme_constant_override("separation",9)
	scroll.add_child(v)
	weapon_select=_selector(v,"Weapon category")
	var catalog:Dictionary=WEAPON.catalog()
	weapon_keys=catalog.keys()
	weapon_keys.sort()
	for item in weapon_keys:weapon_select.add_item(item.replace("_"," ").capitalize())
	weapon_select.item_selected.connect(_weapon_changed)
	variant_select=_selector(v,"Original 3D asset variant")
	variant_select.item_selected.connect(_variant_changed)
	hand_select=_selector(v,"Hand (relative to the original hand bone)")
	for hand in FIT.HANDS:hand_select.add_item(hand)
	hand_select.item_selected.connect(_hand_changed)
	animation_select=_selector(v,"Available supplied animation")
	animation_select.item_selected.connect(_clip_changed)
	pan_mode=CheckBox.new()
	pan_mode.name="FitLeftDragPanMode"
	pan_mode.text="Left-drag pans (uncheck to rotate)"
	v.add_child(pan_mode)
	var playback:=HBoxContainer.new()
	v.add_child(playback)
	var play_button:=_button("Play / Pause",_toggle_pause)
	play_button.custom_minimum_size.x=128
	playback.add_child(play_button)
	var replay_button:=_button("Restart",_restart)
	replay_button.custom_minimum_size.x=85
	playback.add_child(replay_button)
	var prev_frame:=_button("−1 frame",func():_step_frame(-1.0/30.0))
	prev_frame.custom_minimum_size.x=85
	playback.add_child(prev_frame)
	var next_frame:=_button("+1 frame",func():_step_frame(1.0/30.0))
	next_frame.custom_minimum_size.x=85
	playback.add_child(next_frame)
	time_label=_label("0.00 / 0.00",16)
	v.add_child(time_label)
	timeline=HSlider.new()
	timeline.min_value=0.0
	timeline.max_value=1.0
	timeline.step=0.005
	timeline.value_changed.connect(_seek)
	v.add_child(timeline)
	var title_speed:=_label("Animation speed (per weapon / clip)",20)
	v.add_child(title_speed)
	speed=HSlider.new()
	speed.min_value=0.1
	speed.max_value=3.0
	speed.step=0.05
	speed.value_changed.connect(_set_speed)
	v.add_child(speed)
	speed_label=_label("1.00x",18)
	v.add_child(speed_label)
	v.add_child(_button("Save animation speed",_save_speed))
	override_clip=CheckBox.new()
	override_clip.text="Animation-specific weapon position (otherwise default for this hand)"
	override_clip.button_pressed=false
	override_clip.toggled.connect(func(_on:bool):_restore_profile())
	v.add_child(override_clip)
	for key in ["X","Y","Z","Pitch","Yaw","Roll","Scale"]:
		var line:=HBoxContainer.new()
		v.add_child(line)
		var caption:=_label(key,19)
		caption.custom_minimum_size.x=82
		line.add_child(caption)
		var spin:=SpinBox.new()
		spin.name="Fit"+key
		spin.min_value=-3.0 if key in ["X","Y","Z"] else -180.0 if key!="Scale" else 0.05
		spin.max_value=3.0 if key in ["X","Y","Z"] else 180.0 if key!="Scale" else 5.0
		spin.step=0.005 if key in ["X","Y","Z"] else 1.0 if key!="Scale" else 0.01
		spin.value=1.0 if key=="Scale" else 0.0
		spin.size_flags_horizontal=Control.SIZE_EXPAND_FILL
		spin.value_changed.connect(func(_value:float):_pause_during_fitting();_live_fit())
		line.add_child(spin)
		controls[key]=spin
	v.add_child(_label("Hand grip — original finger joints",22))
	grip_enabled=CheckBox.new()
	grip_enabled.name="GripOverrideEnabled"
	grip_enabled.text="Apply saved finger grip"
	grip_enabled.toggled.connect(func(_enabled:bool):_live_grip())
	v.add_child(grip_enabled)
	for finger in ["Thumb","Index","Middle","Ring","Pinky","Spread","Thumb opposition"]:
		var line:=HBoxContainer.new()
		v.add_child(line)
		var caption:=_label(finger,18)
		caption.custom_minimum_size.x=125
		line.add_child(caption)
		var slider:=HSlider.new()
		slider.name="Grip"+finger.replace(" ","")
		slider.min_value=-100.0 if finger=="Spread" else 0.0
		slider.max_value=100.0
		slider.step=1.0
		slider.size_flags_horizontal=Control.SIZE_EXPAND_FILL
		slider.value_changed.connect(func(_value:float):_pause_during_fitting();_live_grip())
		line.add_child(slider)
		grip_controls[finger]=slider
	var grip_presets:=HBoxContainer.new()
	v.add_child(grip_presets)
	for preset in ["Open","Standard","Tight"]:
		var grip_button:=_button(preset+" grip",func():_grip_preset(preset))
		grip_button.custom_minimum_size.x=120
		grip_presets.add_child(grip_button)
	v.add_child(_label("Wrist orientation — follows the source swing",22))
	wrist_enabled=CheckBox.new()
	wrist_enabled.name="WristRotationEnabled"
	wrist_enabled.text="Enable animated wrist rotation"
	wrist_enabled.toggled.connect(func(_enabled:bool):_pause_during_fitting();_live_grip())
	v.add_child(wrist_enabled)
	for axis in ["Pitch","Yaw","Roll"]:
		var line:=HBoxContainer.new()
		v.add_child(line)
		var caption:=_label("Wrist "+axis,19)
		caption.custom_minimum_size.x=125
		line.add_child(caption)
		var spin:=SpinBox.new()
		spin.name="Wrist"+axis
		spin.min_value=-90.0
		spin.max_value=90.0
		spin.step=1.0
		spin.size_flags_horizontal=Control.SIZE_EXPAND_FILL
		spin.value_changed.connect(func(_angle:float):_pause_during_fitting();_live_grip())
		line.add_child(spin)
		wrist_controls[axis]=spin
	v.add_child(_button("Save hand and wrist grip",_save_grip))
	var buttons:=HBoxContainer.new()
	v.add_child(buttons)
	buttons.add_child(_button("Save fitting",_save_transform))
	buttons.add_child(_button("Reload saved",_restore_profile))
	var copier:=HBoxContainer.new()
	v.add_child(copier)
	var left:=_button("Mirror to other hand",_mirror_to_other_hand)
	left.custom_minimum_size.x=200
	copier.add_child(left)
	var right:=_button("Copy to next variant",_copy_to_next_variant)
	right.custom_minimum_size.x=200
	copier.add_child(right)
	v.add_child(_button("Export fitting profiles for next release",_export))
	v.add_child(_label("Character preview — no changes to saved hero",20))
	race_picker=_selector(v,"Preview race")
	race_picker.name="FitPreviewRace"
	race_picker.add_item("Current Character")
	for race in RACES.races():race_picker.add_item(str(race))
	race_picker.item_selected.connect(_set_preview_race)
	for config in [["height_scale","Height",0.45,1.77],["frame_scale","Frame",0.25,2.0],["weight_scale","Weight",0.27,2.1]]:
		var key:String=config[0]
		v.add_child(_label(str(config[1]),18))
		var slider:=HSlider.new()
		slider.name="FitPreview"+str(config[1])+"Slider"
		slider.min_value=float(config[2])
		slider.max_value=float(config[3])
		slider.step=0.01
		slider.value=1.0
		slider.value_changed.connect(func(value:float):_set_preview_body(key,value))
		v.add_child(slider)
		body_sliders[key]=slider
	status=_label("Left-drag rotates; right/middle/Shift+left pans; scroll zooms.",17)
	v.add_child(status)
	set_process(true)
	if not _load_rig():
		status.text="BLOCKED: supplied original 66-bone model or weapon animation mapping is incompatible."
		for ctrl in [weapon_select,variant_select,hand_select,animation_select,speed,timeline]:
			ctrl.disabled=true
		return
	if not weapon_keys.is_empty():_weapon_changed(0)

func _load_rig()->bool:
	var path:="res://assets/female_no_race_base.glb"
	var scene:=load(path) as PackedScene
	if scene==null:return false
	model=scene.instantiate() as Node3D
	if model==null:return false
	turntable.add_child(model)
	preview_appearance=APPEARANCE.settings()
	APPEARANCE.apply(model,preview_appearance)
	var skeleton:=SHARED.find_skeleton(model)
	if skeleton==null or skeleton.get_bone_count()!=66:return false
	animator=SHARED.attach(model,true,true)
	if animator==null or not WEAPON.attach_animations(model,animator):return false
	return true

func _weapon_changed(index:int)->void:
	if index<0 or index>=weapon_keys.size():return
	edited_weapon=str(weapon_keys[index])
	weapon_select.select(index)
	variant_select.clear()
	for entry in WEAPON.variants(edited_weapon):
		variant_select.add_item(str(entry.get("name",edited_weapon)))
	var preferred:String=WEAPON.default_hand(edited_weapon)
	var hand_index:int=FIT.HANDS.find(preferred)
	hand_select.select(hand_index)
	edited_hand=preferred
	_variant_changed(0)

func _variant_changed(index:int)->void:
	edited_variant=index
	if variant_select.item_count>0:variant_select.select(index)
	_load_selected_weapon()

func _hand_changed(index:int)->void:
	edited_hand=str(FIT.HANDS[index])
	_load_selected_weapon()
	if edited_hand=="Two Handed":
		status.text="Two-handed mode fits the primary right-hand grip. The secondary hand needs user-supplied IK/grip compatibility."

func _load_selected_weapon()->void:
	if not is_instance_valid(model):return
	if not WEAPON.attach_visual(model,edited_weapon,edited_variant,edited_hand):
		status.text="Cannot mount this source model; verify original asset and hand skeleton."
		return
	animation_select.clear()
	for clip in animator.get_animation_list():
		if clip=="RESET":continue
		animation_select.add_item(clip.replace("_"," "))
		animation_select.set_item_metadata(animation_select.item_count-1,clip)
	var target:=WEAPON.attack_clip(edited_weapon)
	var at:=0
	for i in range(animation_select.item_count):
		if str(animation_select.get_item_metadata(i))==target:
			at=i
			break
	_clip_changed(at)

func _clip_changed(index:int)->void:
	if index<0 or index>=animation_select.item_count:return
	edited_clip=str(animation_select.get_item_metadata(index))
	animation_select.select(index)
	_restore_profile()
	_restart()

func _restore_profile()->void:
	if edited_weapon.is_empty():return
	var row:=FIT.effective(edited_weapon,edited_variant,edited_hand,edited_clip if override_clip.button_pressed else "")
	var p:Vector3=row.get("position",Vector3.ZERO)
	var rot:Vector3=row.get("rotation",Vector3.ZERO)
	_restoring=true
	for i in range(3):
		(controls[["X","Y","Z"][i]] as SpinBox).value=p[i]
		(controls[["Pitch","Yaw","Roll"][i]] as SpinBox).value=rot[i]
	(controls["Scale"] as SpinBox).value=float(row.get("scale",1.0))
	speed.value=FIT.speed(edited_weapon,edited_variant,edited_hand,edited_clip)
	var grip:Dictionary=FIT.effective_grip(edited_weapon,edited_variant,edited_hand,edited_clip if override_clip.button_pressed else "")
	grip_enabled.set_pressed_no_signal(bool(grip.get("enabled",false)))
	var curls:Array=grip.get("curl",[0.0,0.0,0.0,0.0,0.0])
	for i in range(5):
		(grip_controls[["Thumb","Index","Middle","Ring","Pinky"][i]] as HSlider).set_value_no_signal(float(curls[i])*100.0)
	(grip_controls["Spread"] as HSlider).set_value_no_signal(float(grip.get("spread",0.0))*100.0)
	(grip_controls["Thumb opposition"] as HSlider).set_value_no_signal(float(grip.get("thumb_opposition",0.0))*100.0)
	wrist_enabled.set_pressed_no_signal(bool(grip.get("wrist_enabled",false)))
	var wrist:Array=grip.get("wrist_rotation",[0.0,0.0,0.0])
	for i in range(3):
		(wrist_controls[["Pitch","Yaw","Roll"][i]] as SpinBox).set_value_no_signal(float(wrist[i]))
	_restoring=false
	_live_fit()
	_live_grip()

func _current_grip()->Dictionary:
	var curls:Array=[]
	for finger in ["Thumb","Index","Middle","Ring","Pinky"]:
		curls.append(float((grip_controls[finger] as HSlider).value)/100.0)
	return {"enabled":grip_enabled.button_pressed,"curl":curls,
		"spread":float((grip_controls["Spread"] as HSlider).value)/100.0,
		"thumb_opposition":float((grip_controls["Thumb opposition"] as HSlider).value)/100.0,
		"wrist_enabled":wrist_enabled.button_pressed,
		"wrist_rotation":[float(wrist_controls["Pitch"].value),float(wrist_controls["Yaw"].value),float(wrist_controls["Roll"].value)]}

func _grip_modifier()->SkeletonModifier3D:
	if not is_instance_valid(model):return null
	var skeleton:=SHARED.find_skeleton(model)
	return skeleton.get_node_or_null("WeaponHandGrip") as SkeletonModifier3D if skeleton!=null else null

func _live_grip()->void:
	if _restoring or grip_controls.size()!=7:return
	var modifier:=_grip_modifier()
	if modifier!=null:modifier.set_grip(_current_grip())

func _grip_preset(preset:String)->void:
	_pause_during_fitting()
	var curls:Array=[0,0,0,0,0]
	var thumb:float=0.0
	match preset:
		"Standard":
			curls=[75,85,90,90,95]
			thumb=75.0
		"Tight":
			curls=[100,100,100,100,100]
			thumb=100.0
	_restoring=true
	for i in range(5):
		(grip_controls[["Thumb","Index","Middle","Ring","Pinky"][i]] as HSlider).set_value_no_signal(float(curls[i]))
	(grip_controls["Thumb opposition"] as HSlider).set_value_no_signal(thumb)
	(grip_controls["Spread"] as HSlider).set_value_no_signal(0.0)
	grip_enabled.set_pressed_no_signal(true)
	_restoring=false
	_live_grip()

func _save_grip()->void:
	if _grip_modifier()==null:return
	var clip:String=edited_clip if override_clip.button_pressed else ""
	var ok:bool=FIT.store_grip(edited_weapon,edited_variant,edited_hand,_current_grip(),clip)
	status.text="Saved hand and wrist grip for %s %s %s" % [edited_weapon,edited_hand,clip if not clip.is_empty() else "(all animations)"] if ok else "ERROR: hand grip could not be saved"

func _pause_during_fitting()->void:
	if _restoring or not is_instance_valid(animator):return
	# Keep the hand still while changing its grip so animation does not move
	# between successive SpinBox ticks and appear as a position jump.
	if not _paused:
		animator.pause()
		_paused=true

func _fit_pivot()->Node3D:
	if not is_instance_valid(model):return null
	var attachment:=model.find_child(WEAPON.ATTACHMENT_NAME,true,false) as BoneAttachment3D
	if attachment==null:return null
	return attachment.get_node_or_null(WEAPON.FIT_OFFSET_NAME) as Node3D

func _live_fit()->void:
	if _restoring or not is_instance_valid(model):return
	var fitting:=_fit_pivot()
	if fitting==null:return
	fitting.position=Vector3(controls["X"].value,controls["Y"].value,controls["Z"].value)
	fitting.rotation_degrees=Vector3(controls["Pitch"].value,controls["Yaw"].value,controls["Roll"].value)
	fitting.scale=Vector3.ONE*float(controls["Scale"].value)
	var attachment:=fitting.get_parent() as BoneAttachment3D
	WEAPON.stabilize_visual_origin(attachment)

func _save_transform()->void:
	var mount:=_fit_pivot()
	if mount==null:return
	var ok:=FIT.store_clip_transform(edited_weapon,edited_variant,edited_hand,edited_clip,mount.position,mount.rotation_degrees,mount.scale.x) if override_clip.button_pressed else FIT.store_transform(edited_weapon,edited_variant,edited_hand,mount.position,mount.rotation_degrees,mount.scale.x)
	status.text="Saved fitting for %s %s %s" % [edited_weapon,edited_hand,edited_clip if override_clip.button_pressed else "(all animations)"] if ok else "ERROR: fitting could not be saved"

func _set_speed(rate:float)->void:
	current_speed=rate
	if is_instance_valid(animator):animator.speed_scale=rate
	if speed_label!=null:speed_label.text="%.2fx" % rate

func _save_speed()->void:
	var ok:=FIT.store_speed(edited_weapon,edited_variant,edited_hand,edited_clip,current_speed)
	status.text="Saved %.2fx for %s %s" % [current_speed,edited_weapon,edited_clip] if ok else "ERROR: animation speed could not be saved"

func _restart()->void:
	if not is_instance_valid(animator) or edited_clip.is_empty():return
	animator.stop()
	# speed_scale already carries the per-clip multiplier. Passing it again
	# as custom_speed would square the playback rate in the fitting preview.
	animator.play(edited_clip,-1.0,1.0)
	animator.advance(0.0)
	_paused=false
	var duration:float=animator.get_animation(edited_clip).length
	timeline.max_value=maxf(0.01,duration)

func _step_frame(delta:float)->void:
	if not is_instance_valid(animator) or edited_clip.is_empty():return
	animator.pause()
	_paused=true
	var length:float=animator.get_animation(edited_clip).length
	var value:float=clampf(animator.current_animation_position+delta,0.0,length)
	animator.seek(value,true)
	timeline.set_value_no_signal(value)

func _set_preview_body(key:String,value:float)->void:
	if preview_appearance.is_empty() or not is_instance_valid(model):return
	preview_appearance[key]=value
	model.scale=APPEARANCE.body_scale(preview_appearance)

func _set_preview_race(index:int)->void:
	if not is_instance_valid(model):return
	preview_appearance=APPEARANCE.settings()
	if index>0:
		var race:String=str(RACES.races()[index-1])
		var choices:Array=RACES.subraces(race)
		var subrace:String=str(choices[0]) if not choices.is_empty() else ""
		var rng:=RandomNumberGenerator.new()
		rng.seed=1212
		var rolled:Dictionary=RACES.roll(race,subrace,rng)
		for key in rolled:preview_appearance[key]=rolled[key]
		preview_appearance["race"]=race
		preview_appearance["subrace"]=subrace
	APPEARANCE.apply(model,preview_appearance)
	model.scale=APPEARANCE.body_scale(preview_appearance)
	for key in body_sliders:
		(body_sliders[key] as HSlider).set_value_no_signal(clampf(float(preview_appearance.get(key,1.0)),(body_sliders[key] as HSlider).min_value,(body_sliders[key] as HSlider).max_value))
	status.text="Previewing %s on the existing supplied 66-bone model (no new skeleton)" % ("current character" if index==0 else RACES.races()[index-1])

func _toggle_pause()->void:
	if not is_instance_valid(animator):return
	if _paused:animator.play()
	else:animator.pause()
	_paused=not _paused

func _seek(value:float)->void:
	if _restoring or not is_instance_valid(animator) or edited_clip.is_empty():return
	animator.seek(value,true)

func _mirror_to_other_hand()->void:
	var mount:=_fit_pivot()
	if mount==null:return
	var target:String="Main Hand" if edited_hand=="Off Hand" else "Off Hand"
	var offset:=mount.position
	offset.x=-offset.x
	var rotation:=mount.rotation_degrees
	rotation.y=-rotation.y
	rotation.z=-rotation.z
	var ok:=FIT.store_transform(edited_weapon,edited_variant,target,offset,rotation,mount.scale.x)
	var mirrored_grip:=_current_grip()
	var wrist:Array=mirrored_grip["wrist_rotation"]
	mirrored_grip["wrist_rotation"]=[wrist[0],-wrist[1],-wrist[2]]
	if ok:ok=FIT.store_grip(edited_weapon,edited_variant,target,mirrored_grip)
	status.text="Mirrored fit saved for %s; inspect the opposite hand manually." % target if ok else "Unable to save mirrored fitting."

func _copy_to_next_variant()->void:
	var count:int=WEAPON.variants(edited_weapon).size()
	if count<2:
		status.text="No other supplied asset variant to copy to."
		return
	var next_variant:int=(edited_variant+1)%count
	var mount:=_fit_pivot()
	if mount==null:return
	var ok:=FIT.store_transform(edited_weapon,next_variant,edited_hand,mount.position,mount.rotation_degrees,mount.scale.x)
	if ok:ok=FIT.store_grip(edited_weapon,next_variant,edited_hand,_current_grip())
	status.text="Copied fit to variant %d; inspect separately." % (next_variant+1) if ok else "Could not save next-variant fitting."

func _export()->void:
	var path:=FIT.export_defaults()
	status.text="Exported for release: "+path if not path.is_empty() else "ERROR: could not export weapon fitting defaults"

func _process(_delta:float)->void:
	if not is_instance_valid(animator) or edited_clip.is_empty():return
	if not animator.has_animation(edited_clip):return
	var duration:float=animator.get_animation(edited_clip).length
	if timeline!=null and not timeline.has_focus():
		_restoring=true
		timeline.set_value_no_signal(animator.current_animation_position)
		_restoring=false
	if time_label!=null:time_label.text="%.2f / %.2f s" % [animator.current_animation_position,duration]

func _pan_camera(motion:Vector2)->void:
	if camera==null:return
	var pixels:float=maxf(float(viewer.size.y),1.0)
	var factor:float=camera.size/pixels
	camera.position+=(-camera.transform.basis.x*motion.x+camera.transform.basis.y*motion.y)*factor

func _camera_input(event:InputEvent)->void:
	if event is InputEventMouseButton:
		if event.button_index==MOUSE_BUTTON_LEFT:
			_dragging=event.pressed and not event.shift_pressed and not pan_mode.button_pressed
			if event.shift_pressed or pan_mode.button_pressed:_panning=event.pressed
			elif not event.pressed:_panning=false
		if event.button_index in [MOUSE_BUTTON_RIGHT,MOUSE_BUTTON_MIDDLE]:
			_panning=event.pressed
		if event.pressed and event.button_index==MOUSE_BUTTON_WHEEL_UP:
			camera.size=maxf(camera.size*0.89,0.5)
		if event.pressed and event.button_index==MOUSE_BUTTON_WHEEL_DOWN:
			camera.size=minf(camera.size*1.11,6.0)
	if event is InputEventMouseMotion:
		if _panning or (event.button_mask & MOUSE_BUTTON_MASK_LEFT and event.shift_pressed):
			_pan_camera(event.relative)
		elif _dragging:
			turntable.rotation.y+=event.relative.x*0.012
