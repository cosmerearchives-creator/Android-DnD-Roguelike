extends SceneTree

func _initialize() -> void:
    call_deferred("_check")

func _check() -> void:
    var hero := ConfigFile.new()
    hero.set_value("hero", "gender_display", "Male")
    hero.save("user://hero.cfg")
    var appearance := preload("res://character_appearance.gd").settings()
    appearance["gender"] = "Male"
    appearance["race"] = "Human"
    appearance["head_family"] = "Human"
    preload("res://character_appearance.gd").save(appearance)
    change_scene_to_file("res://front_menu.tscn")
    await process_frame
    await process_frame
    var start := Time.get_ticks_msec()
    current_scene.enter_world()
    var loading := root.get_node("ForestLoading")
    var requested: Array = loading.entry_paths.duplicate()
    for i in 1200:
        if not loading.visible: break
        await process_frame
    print("FOREST_ENTRY_READY=", not loading.visible, " PREFETCH_COUNT=", requested.size(), " CACHE_RELEASED=", loading.entry_paths.is_empty(), " ENTRY_MS=", Time.get_ticks_msec() - start)
    var world := current_scene
    var player: Node = world.get("player")
    var body := player.get_node_or_null("CharacterVisual") if player != null else null
    var attachment := body.find_child("ModularAppearance", true, false) if body != null else null
    var success: bool = not loading.visible and requested.size() == 4 and loading.entry_paths.is_empty()
    success = success and attachment != null and attachment.has_node("Head")
    success = success and body != null and body.scene_file_path == "res://assets/male_topology_quad.glb"
    quit(int(not success))
