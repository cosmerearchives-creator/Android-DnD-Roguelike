extends Node3D
## Isolated preview of the user's original Astral character; no gameplay/save integration.
const MODEL: PackedScene = preload("res://assets/astral_preview_local/violet_astral_enchantress_source.glb")
var avatar: Node3D
var cam: Camera3D
var player: AnimationPlayer
var info: Label
var dragging := false
var playing := "Rest"
func _ready() -> void:
    get_tree().paused = false
    var world := WorldEnvironment.new()
    var env := Environment.new()
    env.background_mode = Environment.BG_COLOR
    env.background_color = Color("#1d2030")
    env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
    env.ambient_light_color = Color("#d8d3ff")
    env.ambient_light_energy = 0.9
    world.environment = env
    add_child(world)
    var light := DirectionalLight3D.new()
    light.rotation_degrees = Vector3(-35, 25, 0)
    light.light_energy = 1.4
    add_child(light)
    avatar = MODEL.instantiate()
    add_child(avatar)
    player = avatar.find_child("AnimationPlayer", true, false) as AnimationPlayer
    var skeleton := avatar.find_child("Skeleton3D", true, false) as Skeleton3D
    var meshes := avatar.find_children("*", "MeshInstance3D", true, false)
    print("ASTRAL_SOURCE_LOADED bones=", skeleton.get_bone_count() if skeleton else -1, " meshes=", meshes.size())
    if skeleton == null or skeleton.get_bone_count() != 28 or player == null:
        push_error("ASTRAL_IMPORT_GATE_FAILED: original 28-bone rig or animation player missing")
        get_tree().quit(2)
        return
    var bounds := AABB()
    var initialized := false
    for part in meshes:
        if part is MeshInstance3D:
            var global_box := (part as MeshInstance3D).get_aabb()
            if not initialized:
                bounds = global_box
                initialized = true
            else:
                bounds = bounds.merge(global_box)
    print("ASTRAL_ANIMATIONS ", player.get_animation_list(), " skeleton=", skeleton.name, " bounds=", bounds)
    var center_y := 0.95
    if initialized and bounds.size.y > 0.1:
        center_y = bounds.position.y + bounds.size.y * 0.52
    cam = Camera3D.new()
    cam.current = true
    cam.projection = Camera3D.PROJECTION_ORTHOGONAL
    cam.size = max(2.6, bounds.size.y * 1.45) if initialized else 3.4
    cam.position = Vector3(0, center_y + 0.12, max(3.0, cam.size * 1.5))
    add_child(cam)
    cam.look_at(Vector3(0, center_y, 0), Vector3.UP)
    var overlay := CanvasLayer.new()
    add_child(overlay)
    var ui := VBoxContainer.new()
    ui.position = Vector2(18, 16)
    overlay.add_child(ui)
    var title := Label.new()
    title.text = "VIOLET ASTRAL ENCHANTRESS | LOCAL MODEL PREVIEW"
    title.add_theme_font_size_override("font_size", 22)
    ui.add_child(title)
    info = Label.new()
    ui.add_child(info)
    var row := HBoxContainer.new()
    ui.add_child(row)
    for label in ["Rest", "Walking", "Running", "Skating", "Front", "Side", "Back"]:
        var button := Button.new()
        button.text = label
        button.pressed.connect(_choose.bind(label))
        row.add_child(button)
    var help := Label.new()
    help.text = "Mouse drag: orbit | Wheel: zoom | Escape: exit | Preview only; no playable character integration"
    ui.add_child(help)
    _choose("Walking")
    if OS.has_environment("FOH_ASTRAL_CAPTURE"):
        call_deferred("_capture")
func _choose(choice: String) -> void:
    if choice in ["Front", "Side", "Back"]:
        avatar.rotation.y = 0.0 if choice == "Front" else PI / 2.0 if choice == "Side" else PI
    else:
        playing = choice
        if player:
            player.stop()
            if choice != "Rest":
                var found := ""
                for name in player.get_animation_list():
                    if name.to_lower().contains(choice.to_lower()):
                        found = name
                        break
                if found == "":
                    push_error("ASTRAL_ANIMATION_MISSING: " + choice)
                else:
                    player.play(found)
                    print("ASTRAL_ANIMATION_PLAY ", found)
    if info:
        info.text = "Source 28-bone rig | " + playing + " | Source textures unchanged | Local review"
func _capture() -> void:
    for frame in 28:
        await get_tree().process_frame
    var path := "G:/ChatGPT Projects/Forests of Hell/Astral Character Local Preview.png"
    var result := get_viewport().get_texture().get_image().save_png(path)
    print("ASTRAL_PREVIEW_CAPTURE ", path, " result=", result)
    get_tree().quit(0 if result == OK else 1)
func _unhandled_input(event: InputEvent) -> void:
    if event is InputEventKey and event.pressed and event.keycode == KEY_ESCAPE:
        get_tree().quit()
    if event is InputEventMouseButton:
        if event.button_index == MOUSE_BUTTON_LEFT:
            dragging = event.pressed
        if event.pressed and event.button_index == MOUSE_BUTTON_WHEEL_UP:
            cam.size = max(1.0, cam.size - 0.2)
        if event.pressed and event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
            cam.size = min(8.0, cam.size + 0.2)
    if event is InputEventMouseMotion and dragging:
        avatar.rotation.y -= event.relative.x * 0.005
