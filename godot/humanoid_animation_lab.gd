extends Control
## Review original animation clips on the playable origin rigs.
const ORIGINS = preload("res://origin_character_select.gd")
const STAFF = preload("res://gnome_staff_equipment.gd")
const IDLE_RETARGET = preload("res://origin_idle_retarget.gd")
const GOLD := Color("#cfb576")
const PALE := Color("#f3dfb8")
const SERIF = preload("res://hud_serif.ttf")
const REVIEW_PATH := "user://animation_lab.cfg"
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
        margins.add_theme_constant_override("margin_" + side, 20)
    var layout := VBoxContainer.new()
    layout.add_theme_constant_override("separation", 12)
    margins.add_child(layout)
    review.load(REVIEW_PATH)
    var back := _button("‹ Back to Main Menu", func(): get_tree().change_scene_to_file("res://front_menu.tscn"))
    layout.add_child(back)
    var heading := _text("HUMANOID ANIMATION LAB", 34)
    heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    layout.add_child(heading)
    model_picker = OptionButton.new()
    model_picker.custom_minimum_size.y = 38
    model_picker.add_theme_font_override("font", SERIF)
    model_picker.add_theme_font_size_override("font_size", 18)
    for target in ORIGINS.ROSTER:
        model_picker.add_item(target.name)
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
    var stop := _button("Stop", func():
        if animator: animator.pause()
    )
    stop.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    actions.add_child(stop)
    pan_mode = CheckButton.new()
    pan_mode.name = "LabLeftDragPanMode"
    pan_mode.text = "Left-drag pans (uncheck to rotate)"
    pan_mode.custom_minimum_size.y = 34
    layout.add_child(pan_mode)
    status = _text("Loading shared library…", 20)
    status.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    layout.add_child(status)
    layout.add_child(_text("Left-drag rotate • Right/middle/Shift+left pan • Wheel/pinch zoom", 18))
    _load_target(0)
func _load_target(index: int) -> void:
    var target: Dictionary = ORIGINS.ROSTER[index]
    var origin: String = target.id
    if is_instance_valid(model):
        model_root.remove_child(model)
        model.queue_free()
    for row in checklist.get_children():
        checklist.remove_child(row)
        row.queue_free()
    current_clip = ""
    model_root.rotation = Vector3.ZERO
    model = (load(target.model) as PackedScene).instantiate()
    model_root.add_child(model)
    animator = model.find_child("AnimationPlayer", true, false) as AnimationPlayer
    var is_gnome := origin == STAFF.GNOME_ID
    weapon_label.text = "Mindcrystal Staff" if is_gnome else "Unarmed"
    if is_gnome:
        var reference := (load(STAFF.SHIFTER_MODEL) as PackedScene).instantiate() as Node3D
        IDLE_RETARGET.install(model, reference)
        reference.free()
        STAFF.attach(model, true)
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
    for clip: String in clips:
        var row := HBoxContainer.new()
        checklist.add_child(row)
        var reviewed := CheckBox.new()
        reviewed.tooltip_text = "Mark %s as reviewed" % clips[clip]
        reviewed.set_pressed_no_signal(bool(review.get_value(origin, clip, false)))
        reviewed.toggled.connect(_mark_reviewed.bind(origin, clip))
        row.add_child(reviewed)
        var preview := _button(clips[clip], _play_clip.bind(clip))
        preview.size_flags_horizontal = Control.SIZE_EXPAND_FILL
        row.add_child(preview)
        if not animator or not animator.has_animation(clip):
            preview.disabled = true
            reviewed.disabled = true
            preview.tooltip_text = "Source clip missing"
    if not ORIGIN_CLIPS.has(origin):
        checklist.add_child(_text("No unarmed action clips assigned.", 15))
    status.text = "Select an animation to preview."
    _play_clip("Walking")

func _mark_reviewed(checked: bool, origin: String, clip: String) -> void:
    review.set_value(origin, clip, checked)
    if review.save(REVIEW_PATH) != OK:
        status.text = "Could not save the checklist."

func _play_clip(clip: String) -> void:
    if not animator or not animator.has_animation(clip):return
    current_clip = clip
    animator.stop()
    animator.play(clip)
    animator.advance(0)
    status.text = "Previewing %s" % clip.get_slice("/", clip.get_slice_count("/")-1).replace("_", " ")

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
