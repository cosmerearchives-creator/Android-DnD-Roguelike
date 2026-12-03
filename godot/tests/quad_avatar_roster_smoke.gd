extends SceneTree
const APPEARANCE = preload("res://character_appearance.gd")
const RULES = preload("res://race_head_rules.gd")

func _initialize() -> void:
    call_deferred("_check")

func _check() -> void:
    var failures := 0
    var used := {}
    for gender in ["Female", "Male"]:
        var model := (load("res://assets/%s_topology_quad.glb" % gender.to_lower()) as PackedScene).instantiate() as Node3D
        root.add_child(model)
        for profile: String in RULES.HEAD_OPTIONS:
            for family: String in RULES.HEAD_OPTIONS[profile]:
                var config := {"gender": gender, "race": profile, "head_family": family}
                var path := RULES.textured_asset_for(config)
                if path == "" or not ResourceLoader.exists(path):
                    push_error("Missing head for %s %s %s" % [gender, profile, family])
                    failures += 1
                    continue
                if used.has(path): continue
                APPEARANCE.apply(model, config)
                var mount := model.find_child("ModularAppearance", true, false)
                var head := mount.get_node_or_null("Head") if mount != null else null
                if head == null or head.get_meta("appearance_asset_path", "") != path:
                    push_error("Head attachment failed: " + path)
                    failures += 1
                else:
                    var textured := false
                    for piece in head.find_children("*", "MeshInstance3D", true, false):
                        for surface in piece.mesh.get_surface_count():
                            var material := piece.get_active_material(surface) as StandardMaterial3D
                            if material != null and material.albedo_texture != null: textured = true
                    if not textured:
                        push_error("No imported albedo texture: " + path)
                        failures += 1
                used[path] = true
                await process_frame
        model.queue_free()
        await process_frame
    print("RACE_TEXTURED_HEADS tested=", used.size(), " failures=", failures)
    quit(int(failures > 0 or used.size() != 24))
