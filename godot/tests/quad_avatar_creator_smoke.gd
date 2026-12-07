extends SceneTree
const SHARED = preload("res://humanoid_shared_animations.gd")
const WEAPONS = preload("res://weapon_catalog.gd")
const APPEARANCE = preload("res://character_appearance.gd")
var failures := 0

func _initialize() -> void:
    call_deferred("_check")

func require(condition: bool, message: String) -> void:
    if condition: return
    failures += 1
    push_error(message)

func _choice_buttons(container: Control) -> Array:
    # The category picker is an OptionButton, which also inherits Button.
    return container.get_children().filter(func(node): return node is Button and not (node is OptionButton))

func _check() -> void:
    var creator := (load("res://creator_workshop.tscn") as PackedScene).instantiate()
    root.add_child(creator)
    await process_frame
    require(creator.active_page == "Race", "Creator started on the wrong tab")
    creator._select_page("Class")
    var class_buttons := _choice_buttons(creator._page_menu.get_child(0))
    var class_names := class_buttons.map(func(button): return button.text)
    require(class_names == ["Artificer", "Fighter", "Wizard", "Monk", "Cleric - War Domain", "Paladin", "Rogue"], "Available classes changed")
    for button in class_buttons:
        if button.text == "Wizard":
            button.pressed.emit()
            break
    require(creator._selected_class == "Wizard", "Class sidebar did not change the selected class")
    creator.appearance["race"] = "Gith"
    creator.appearance["subrace"] = "Githyanki"
    creator._racial_choices = {}
    creator._select_page("Proficiencies")
    require(creator._page_menu.visible, "Proficiency categories missing")
    creator._select_proficiency_category("Additional Skills")
    var buttons := _choice_buttons(creator.controls)
    require(buttons.size() > 3, "Expected multiple skill choices")
    if buttons.size() > 2:
        require(buttons[0].position.y == buttons[1].position.y and buttons[0].position.x != buttons[1].position.x and buttons[2].position.y > buttons[0].position.y, "Choices should fill exactly two columns")
        buttons[0].pressed.emit()
        require(creator._racial_choices.get("skills", []).size() == 1 and creator._racial_choices.get("tools", []).is_empty(), "Expected a single selected racial skill before switching categories")
    var picker: Array = creator.controls.get_children().filter(func(node): return node is OptionButton)
    require(picker.size() == 1, "Expected one proficiency category picker")
    var tools_index := -1
    if picker.size() == 1:
        var categories := picker[0] as OptionButton
        for index in categories.item_count:
            if categories.get_item_text(index).begins_with("Additional Tools ("):
                tools_index = index
                break
        if tools_index >= 0:
            categories.select(tools_index)
            categories.item_selected.emit(tools_index)
    require(tools_index >= 0 and creator._proficiency_category == "Additional Tools", "Category picker did not open Additional Tools")
    var tools := _choice_buttons(creator.controls)
    require(not tools.is_empty(), "Expected tool choices")
    if not tools.is_empty(): tools[0].pressed.emit()
    require(creator._racial_choices.get("skills", []).is_empty() and creator._racial_choices.get("tools", []).size() == 1, "Shared skill/tool limit broken")
    creator.queue_free()
    for gender in ["Female", "Male"]:
        var model := (load("res://assets/%s_topology_quad.glb" % gender.to_lower()) as PackedScene).instantiate() as Node3D
        root.add_child(model)
        var rig := SHARED.find_skeleton(model)
        var mesh := model.find_child("Mesh0", true, false) as MeshInstance3D
        var original := mesh.mesh
        APPEARANCE.apply(model, {"gender": gender, "race": "Human", "head_family": "Human"})
        var attachment := model.find_child("ModularAppearance", true, false)
        var head := attachment.get_node_or_null("Head") if attachment != null else null
        require(head != null and mesh.mesh != original, gender + ": head creation or prepared mesh failed")
        APPEARANCE.apply(model, {"gender": gender, "race": "Dwarf", "head_family": "Dwarf"})
        var new_head := attachment.get_node_or_null("Head") if attachment != null else null
        require(new_head != null and new_head != head, gender + ": head did not swap")
        var animator := SHARED.attach(model)
        require(rig.get_bone_count() == 28 and mesh.skin.get_bind_count() == 28, gender + ": source bindings changed")
        require(WEAPONS.attach_animations(model, animator), gender + ": weapon animation library rejected")
        require(WEAPONS.attach_visual(model, "longsword"), gender + ": weapon mount failed")
        model.queue_free()
    await process_frame
    print("Creator and quad body checks: failures=", failures)
    quit(int(failures > 0))
