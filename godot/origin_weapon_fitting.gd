extends Control
## Fit the assigned weapon to each original character animation.
const ORIGINS = preload("res://origin_character_select.gd")
const SMITH=preload("res://minotaur_maul_equipment.gd")
var equipment=preload("res://gnome_staff_equipment.gd")
var current_origin:String="unknown_gnome"
const STAFF = preload("res://gnome_staff_equipment.gd")
const IDLE_RETARGET = preload("res://origin_idle_retarget.gd")
const GOLD := Color("#cfb576")
const PALE := Color("#f3dfb8")
const SERIF = preload("res://hud_serif.ttf")
const REVIEW_PATH := "user://weapon_fitting_review.cfg"
const MOVEMENT := {"Walking":"Walk", "Running":"Run"}
const ORIGIN_CLIPS := {
    "unknown_gnome": {
        "origin_retarget/Idle_03":"Idle 03", "origin_retarget/Idle_10":"Idle 10",
        "origin_retarget/Idle_4":"Idle 4", "Attack":"Staff attack",
        "Left_Hand_Staff_Casting":"Staff casting"
    },
    "unknown_shifter": {
        "Idle_03":"Idle 03", "Idle_10":"Idle 10", "Idle_4":"Idle 4",
        "_360_Power_Spin_Jump":"Spin jump", "Female_Crouch_Pick_Throw_Forward":"Crouch and throw",
        "Punch_Combo":"Punch combo", "Punch_Combo_1":"Punch combo 1",
        "Punch_Combo_2":"Punch combo 2", "Punch_Combo_5":"Punch combo 5"
    }
}
var viewport: SubViewport
var model_root: Node3D
var model: Node3D
var camera: Camera3D
var animator: AnimationPlayer
var model_picker: OptionButton
var checklist: VBoxContainer
var weapon_label: Label
var current_clip := ""
var review := ConfigFile.new()
var status: Label
var pan_mode: CheckButton
var dragging := false
var panning := false
var touch_positions := {}
var fit_controls: Dictionary = {}
var fit_checks: Dictionary = {}
var timeline: HSlider
var syncing := false
var loop_preview: CheckBox
var attachment_hand:OptionButton
var finger_controls:Dictionary={}
var finger_enabled:Dictionary={}


func _panel() -> StyleBoxFlat:
    var style := StyleBoxFlat.new()
    style.bg_color = Color(0.035, 0.11, 0.13, 0.94)
    style.border_color = GOLD
    style.set_border_width_all(2)
    style.set_corner_radius_all(12)
    style.set_content_margin_all(12)
    return style

func _text(value: String, size := 22) -> Label:
    var label := Label.new()
    label.text = value
    label.add_theme_font_override("font", SERIF)
    label.add_theme_font_size_override("font_size", size)
    label.add_theme_color_override("font_color", PALE)
    label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    return label

func _button(value: String, callback: Callable) -> Button:
    var button := Button.new()
    button.text = value
    button.custom_minimum_size.y = 38
    button.add_theme_font_override("font", SERIF)
    button.add_theme_font_size_override("font_size", 18)
    button.add_theme_color_override("font_color", PALE)
    button.add_theme_stylebox_override("normal", _panel())
    button.pressed.connect(callback)
    return button

func _ready() -> void:
    var background := TextureRect.new()
    background.texture = preload("res://menu_camp.webp")
    background.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
    background.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
    add_child(background)
    background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    var margins := MarginContainer.new()
    add_child(margins)
    margins.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    for side in ["left", "right", "top", "bottom"]:
        margins.add_theme_constant_override("margin_" + side, 12)
    var layout := VBoxContainer.new()
    layout.add_theme_constant_override("separation", 6)
    margins.add_child(layout)
    review.load(REVIEW_PATH)
    var back := _button("‹ Back to Main Menu", func():
        if _save_fit():get_tree().change_scene_to_file("res://front_menu.tscn"))
    layout.add_child(back)
    var heading := _text("WEAPON FITTING", 22)
    heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    layout.add_child(heading)
    model_picker = OptionButton.new()
    model_picker.custom_minimum_size.y = 38
    model_picker.add_theme_font_override("font", SERIF)
    model_picker.add_theme_font_size_override("font_size", 18)
    model_picker.add_item("Unknown Gnome — Mindcrystal Staff")
    model_picker.add_item("Minotaur Blacksmith — Two-handed Maul")
    model_picker.item_selected.connect(_load_target)
    layout.add_child(model_picker)
    var work_area := HBoxContainer.new()
    work_area.size_flags_vertical = Control.SIZE_EXPAND_FILL
    layout.add_child(work_area)

    var review_panel := PanelContainer.new()
    review_panel.custom_minimum_size.x = 240
    review_panel.add_theme_stylebox_override("panel", _panel())
    work_area.add_child(review_panel)
    var review_column := VBoxContainer.new()
    review_panel.add_child(review_column)
    weapon_label = _text("", 18)
    review_column.add_child(weapon_label)
    var scroll := ScrollContainer.new()
    scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
    scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
    review_column.add_child(scroll)
    checklist = VBoxContainer.new()
    checklist.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    scroll.add_child(checklist)

    var panel := PanelContainer.new()
    panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    panel.add_theme_stylebox_override("panel", _panel())
    work_area.add_child(panel)
    var holder := SubViewportContainer.new()
    holder.stretch = true
    holder.mouse_filter = Control.MOUSE_FILTER_STOP
    panel.add_child(holder)
    viewport = SubViewport.new()
    viewport.own_world_3d=true
    viewport.size = Vector2i(600, 700)
    viewport.transparent_bg = true
    viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
    holder.add_child(viewport)
    var scene := Node3D.new()
    viewport.add_child(scene)
    model_root = Node3D.new()
    scene.add_child(model_root)
    var sun := DirectionalLight3D.new()
    sun.rotation_degrees = Vector3(-35, -35, 0)
    sun.light_energy = 2.0
    scene.add_child(sun)
    var fill := OmniLight3D.new()
    fill.position = Vector3(-2, 2, 2)
    fill.light_energy = 1.2
    scene.add_child(fill)
    camera = Camera3D.new()
    camera.current = true
    camera.fov = 45
    scene.add_child(camera)
    holder.gui_input.connect(_preview_input)
    var actions := HBoxContainer.new()
    layout.add_child(actions)
    var replay := _button("Replay", func(): _play_clip(current_clip))
    replay.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    actions.add_child(replay)
    var stop := _button("Pause", func():
        if animator: animator.pause()
    )
    stop.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    actions.add_child(stop)
    var resume := _button("Play / Resume", func():
        if animator and not current_clip.is_empty():
            animator.play(current_clip)
            equipment.apply_fit(model,current_clip,_fit_value())
    )
    resume.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    actions.add_child(resume)
    loop_preview=CheckBox.new()
    loop_preview.text="Loop"
    loop_preview.button_pressed=true
    actions.add_child(loop_preview)
    timeline=HSlider.new()
    timeline.step=0.001
    timeline.value_changed.connect(_scrub)
    layout.add_child(timeline)
    pan_mode = CheckButton.new()
    pan_mode.name = "LabLeftDragPanMode"
    pan_mode.text = "Left-drag pans (uncheck to rotate)"
    pan_mode.custom_minimum_size.y = 34
    layout.add_child(pan_mode)
    status = _text("Loading shared library…", 20)
    status.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    layout.add_child(status)
    layout.add_child(_text("Left-drag rotate • Right/middle/Shift+left pan • Wheel/pinch zoom", 18))
    var controls_panel:=PanelContainer.new()
    controls_panel.custom_minimum_size.x=240
    controls_panel.add_theme_stylebox_override("panel",_panel())
    work_area.add_child(controls_panel)
    var controls:=VBoxContainer.new()
    var control_tabs:=TabContainer.new()
    control_tabs.size_flags_vertical=Control.SIZE_EXPAND_FILL
    controls_panel.add_child(control_tabs)
    var controls_scroll:=ScrollContainer.new()
    controls_scroll.name="Weapon"
    controls_scroll.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED
    control_tabs.add_child(controls_scroll)
    controls.size_flags_horizontal=Control.SIZE_EXPAND_FILL
    controls_scroll.add_child(controls)
    controls.add_child(_text("Attachment hand",18))
    attachment_hand=OptionButton.new()
    attachment_hand.add_item("Right hand")
    attachment_hand.add_item("Left hand")
    attachment_hand.item_selected.connect(func(_index:int):_fit_changed(0))
    controls.add_child(attachment_hand)
    controls.add_child(_text("Weapon offset",20))
    for field in ["position","rotation"]:
        controls.add_child(_text("Position (model units)" if field=="position" else "Rotation (degrees)",16))
        for axis in range(3):
            var row:=HBoxContainer.new()
            controls.add_child(row)
            row.add_child(_text(["X","Y","Z"][axis],16))
            var input:=SpinBox.new()
            input.min_value=-5 if field=="position" else -180
            input.max_value=5 if field=="position" else 180
            input.step=0.01 if field=="position" else 1
            input.size_flags_horizontal=Control.SIZE_EXPAND_FILL
            row.add_child(input)
            fit_controls[field+str(axis)]=input
            input.value_changed.connect(_fit_changed)
    controls.add_child(_button("Reset this fit",_reset_fit))
    var hand_scroll:=ScrollContainer.new()
    hand_scroll.name="Hands"
    hand_scroll.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED
    control_tabs.add_child(hand_scroll)
    controls=VBoxContainer.new()
    controls.size_flags_horizontal=Control.SIZE_EXPAND_FILL
    hand_scroll.add_child(controls)
    for side in ["Right","Left"]:
        var enable:=CheckBox.new()
        enable.text=side+" hand grip"
        enable.toggled.connect(func(_pressed:bool):_fit_changed(0))
        finger_enabled[side]=enable
        controls.add_child(enable)
        finger_controls[side]={}
        for digit in ["Thumb","Index","Middle","Ring","Pinky"]:
            var row:=HBoxContainer.new()
            controls.add_child(row)
            var label:=_text(digit,14)
            label.custom_minimum_size.x=60
            row.add_child(label)
            var curl:=HSlider.new()
            curl.min_value=0
            curl.max_value=1
            curl.step=0.01
            curl.size_flags_horizontal=Control.SIZE_EXPAND_FILL
            curl.custom_minimum_size.x=80
            curl.value_changed.connect(_fit_changed)
            row.add_child(curl)
            finger_controls[side][digit]=curl
        controls.add_child(_button("Focus "+side.to_lower()+" hand",_focus_hand.bind(side)))
    controls.add_child(_button("Whole character",_frame_character))
    actions.add_child(_button("Save fit",_save_fit))
    controls.add_child(_text("Changes apply to this animation. Check it off after reviewing the fit.",15))
    _load_target(0)
func _load_target(index: int) -> void:
    if not current_clip.is_empty() and not _save_fit():return
    model_picker.select(index)
    current_origin=STAFF.GNOME_ID if index==0 else SMITH.ID
    equipment=STAFF if index==0 else SMITH
    var origin:String=current_origin
    if is_instance_valid(model):
        model_root.remove_child(model)
        model.queue_free()
    for row in checklist.get_children():
        checklist.remove_child(row)
        row.queue_free()
    fit_checks.clear()
    current_clip = ""
    model_root.rotation = Vector3.ZERO
    model = (load(STAFF.GNOME_MODEL if index==0 else SMITH.MODEL) as PackedScene).instantiate()
    model_root.add_child(model)
    animator = model.find_child("AnimationPlayer", true, false) as AnimationPlayer
    var is_gnome := origin == STAFF.GNOME_ID
    weapon_label.text = "Mindcrystal Staff" if is_gnome else "Two-handed Maul"
    if is_gnome:
        var reference := (load(STAFF.SHIFTER_MODEL) as PackedScene).instantiate() as Node3D
        IDLE_RETARGET.install(model, reference)
        reference.free()
        STAFF.attach(model, true)
    else:
        SMITH.attach(model)
    for side in ["Right","Left"]:
        finger_enabled[side].disabled=not is_gnome
        finger_enabled[side].tooltip_text="Original Minotaur rig has no finger joints" if not is_gnome else "Enable finger grip"
        for input in finger_controls[side].values():input.editable=is_gnome
    var bounds := _bounds_for(model, Transform3D.IDENTITY)
    if bounds.size.length() > 0.01:
        model.position = -bounds.get_center()
        var diameter := maxf(maxf(bounds.size.x, bounds.size.z), bounds.size.y)
        camera.position = Vector3(0, 0, maxf(diameter * 1.7, 1))
        camera.look_at(Vector3.ZERO)
        camera.near = 0.02
        camera.far = 500
    var clips := MOVEMENT.duplicate()
    clips.merge(ORIGIN_CLIPS.get(origin, {}))
    if not is_gnome:
        clips.clear()
        for clip in animator.get_animation_list():
            if clip!="RESET":clips[str(clip)]=str(clip).replace("_"," ")
    for clip: String in clips:
        var row := HBoxContainer.new()
        checklist.add_child(row)
        var reviewed := CheckBox.new()
        reviewed.tooltip_text = "Mark %s as reviewed" % clips[clip]
        reviewed.set_pressed_no_signal(bool(review.get_value(origin, clip, false)))
        reviewed.toggled.connect(_mark_reviewed.bind(origin, clip))
        row.add_child(reviewed)
        fit_checks[clip]=reviewed
        var preview := _button(clips[clip], _play_clip.bind(clip))
        preview.size_flags_horizontal = Control.SIZE_EXPAND_FILL
        row.add_child(preview)
        if not animator or not animator.has_animation(clip):
            preview.disabled = true
            reviewed.disabled = true
            preview.tooltip_text = "Source clip missing"
    if clips.is_empty():
        checklist.add_child(_text("No unarmed action clips assigned.", 15))
    status.text = "Select an animation to preview."
    _play_clip("Walking" if is_gnome else "Heavy_Hammer_Swing")

func _mark_reviewed(checked: bool, origin: String, clip: String) -> void:
    review.set_value(origin, clip, checked)
    if checked and clip==current_clip and not _save_fit():
        (fit_checks[clip] as CheckBox).set_pressed_no_signal(false)
        review.set_value(origin,clip,false)
    if review.save(REVIEW_PATH) != OK:
        status.text = "Could not save the checklist."

func _play_clip(clip: String) -> void:
    if not animator or not animator.has_animation(clip):return
    if not current_clip.is_empty():
        if not _save_fit():return
    current_clip = clip
    animator.stop()
    animator.play(clip)
    animator.advance(0)
    syncing=true
    var fit:Dictionary=equipment.FITS.effective(equipment.FIT_KEY,0,"Main Hand",clip)
    for field in ["position","rotation"]:
        for axis in range(3):
            fit_controls[field+str(axis)].value=fit[field][axis]
    attachment_hand.select(1 if fit.get("attachment_hand","Right")=="Left" else 0)
    for side in ["Right","Left"]:
        var hand:Dictionary=fit.get("finger_grips",{}).get(side,{})
        finger_enabled[side].set_pressed_no_signal(bool(hand.get("enabled",false)))
        for digit in finger_controls[side]:
            finger_controls[side][digit].set_value_no_signal(float(hand.get(digit,0.0)))
    timeline.max_value=animator.get_animation(clip).length
    timeline.value=0
    syncing=false
    # Apply the newly loaded clip's grip immediately, not only after the next
    # slider movement. This keeps each clip's saved hand pose in sync.
    equipment.apply_fit(model,current_clip,_fit_value())
    status.text = "Fitting %s" % clip.get_slice("/", clip.get_slice_count("/")-1).replace("_", " ")

func _bounds_for(node: Node3D, parent_transform: Transform3D) -> AABB:
    var transform := parent_transform * node.transform
    var bounds := AABB()
    var present := false
    if node is MeshInstance3D and node.mesh:
        for i in 8:
            var vertex: Vector3 = transform * node.get_aabb().get_endpoint(i)
            bounds = bounds.expand(vertex) if present else AABB(vertex, Vector3.ZERO)
            present = true
    for child in node.get_children():
        if child is Node3D:
            var found := _bounds_for(child, transform)
            if found.size.length() > 0.0001:
                bounds = bounds.merge(found) if present else found
                present = true
    return bounds

func _pan_camera(motion: Vector2) -> void:
    if camera == null: return
    var height: float = 2.0 * tan(deg_to_rad(camera.fov) * 0.5) * maxf(camera.position.z, 0.4)
    var pixels: float = maxf(float(viewport.size.y), 1.0)
    camera.position += (-camera.transform.basis.x * motion.x + camera.transform.basis.y * motion.y) * height / pixels

func _preview_input(event: InputEvent) -> void:
    if event is InputEventMouseButton:
        if OS.has_feature("mobile"): return
        if event.button_index == MOUSE_BUTTON_LEFT:
            dragging = event.pressed and not event.shift_pressed and not pan_mode.button_pressed
            if event.shift_pressed or pan_mode.button_pressed: panning = event.pressed
            elif not event.pressed: panning = false
        if event.button_index in [MOUSE_BUTTON_RIGHT, MOUSE_BUTTON_MIDDLE]:
            panning = event.pressed
        if event.pressed and event.button_index == MOUSE_BUTTON_WHEEL_UP:
            camera.position.z = maxf(camera.position.z * 0.9, 0.4)
        elif event.pressed and event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
            camera.position.z = minf(camera.position.z * 1.1, 40.0)
    elif event is InputEventMouseMotion:
        if OS.has_feature("mobile"): return
        if panning or (event.button_mask & MOUSE_BUTTON_MASK_LEFT and event.shift_pressed):
            _pan_camera(event.relative)
        elif dragging:
            model_root.rotation.y += event.relative.x * 0.012
    elif event is InputEventScreenTouch:
        if event.pressed: touch_positions[event.index] = event.position
        else: touch_positions.erase(event.index)
    elif event is InputEventScreenDrag:
        if not touch_positions.has(event.index): return
        if touch_positions.size() == 2:
            var keys: Array = touch_positions.keys()
            var before_distance: float = (touch_positions[keys[0]] as Vector2).distance_to(touch_positions[keys[1]])
            touch_positions[event.index] = event.position
            var after_distance: float = (touch_positions[keys[0]] as Vector2).distance_to(touch_positions[keys[1]])
            if before_distance > 8.0 and after_distance > 8.0:
                camera.position.z = clampf(camera.position.z * before_distance / after_distance, 0.4, 40.0)
            _pan_camera(event.relative)
        else:
            touch_positions[event.index] = event.position
            if pan_mode.button_pressed: _pan_camera(event.relative)
            else: model_root.rotation.y += event.relative.x * 0.012

func _fit_value()->Dictionary:
    var fit:Dictionary=equipment.FITS.effective(equipment.FIT_KEY,0,"Main Hand",current_clip)
    for field in ["position","rotation"]:
        var value:=Vector3.ZERO
        for axis in range(3):value[axis]=fit_controls[field+str(axis)].value
        fit[field]=value
    fit["attachment_hand"]="Right" if attachment_hand.selected==0 else "Left"
    var fingers:Dictionary={}
    for side in ["Right","Left"]:
        fingers[side]={"enabled":finger_enabled[side].button_pressed}
        for digit in finger_controls[side]:
            fingers[side][digit]=finger_controls[side][digit].value
    fit["finger_grips"]=fingers
    return fit

func _fit_changed(_value:float)->void:
    if syncing or current_clip.is_empty():return
    equipment.apply_fit(model,current_clip,_fit_value())
    (fit_checks[current_clip] as CheckBox).set_pressed_no_signal(false)
    review.set_value(current_origin,current_clip,false)
    review.save(REVIEW_PATH)
    status.text="Fit changed. Save to use it in the game."

func _save_fit()->bool:
    if current_clip.is_empty():return false
    var fit:=_fit_value()
    var ok:bool=equipment.FITS.store_clip_transform(equipment.FIT_KEY,0,"Main Hand",current_clip,fit.position,fit.rotation,fit.scale,fit)
    status.text="Fit saved for "+current_clip if ok else "Could not save this fit."
    return ok

func _reset_fit()->void:
    syncing=true
    for input in fit_controls.values():input.value=0
    attachment_hand.select(0)
    for side in ["Right","Left"]:
        finger_enabled[side].set_pressed_no_signal(false)
        for input in finger_controls[side].values():input.set_value_no_signal(0)
    syncing=false
    _fit_changed(0)

func _scrub(value:float)->void:
    if syncing or not animator or current_clip.is_empty():return
    animator.pause()
    animator.seek(value,true)
    equipment.apply_fit(model,current_clip,_fit_value())

func _process(_delta:float)->void:
    if not animator or current_clip.is_empty():return
    if animator.is_playing():
        timeline.set_value_no_signal(animator.current_animation_position)
    elif loop_preview.button_pressed and animator.current_animation_position>=timeline.max_value-0.001:
        animator.play(current_clip)
        equipment.apply_fit(model,current_clip,_fit_value())


func _focus_hand(side:String)->void:
    var rig:=model.find_child("Skeleton3D",true,false) as Skeleton3D
    if rig==null:return
    var bone:=rig.find_bone("mixamorig_"+side+"Hand")
    if bone<0:return
    var point:Vector3=rig.global_transform*rig.get_bone_global_pose(bone).origin
    var view_direction:Vector3=(camera.global_position-point).normalized()
    if view_direction.length_squared()<0.001:view_direction=Vector3.BACK
    camera.global_position=point+view_direction*0.34
    camera.look_at(point,Vector3.UP)
    camera.near=0.005

func _frame_character()->void:
    camera.position=Vector3(0,0,2.4)
    camera.near=0.02
    camera.look_at(Vector3.ZERO)
