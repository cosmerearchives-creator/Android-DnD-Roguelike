extends SceneTree

const APPEARANCE := preload("res://character_appearance.gd")
const TRANSFER := preload("res://alignment_profile_transfer.gd")

func _initialize() -> void:
    call_deferred("_check")

func _check() -> void:
    var ui := (load("res://creator_workshop.tscn") as PackedScene).instantiate()
    root.add_child(ui)
    await process_frame
    ui._choose_race("Aasimar")
    ui._show_category("Heads")
    var human_asset := APPEARANCE.RACE_HEADS.textured_asset_for(ui.appearance)
    assert(human_asset.ends_with("_human.glb"))
    var desired := Vector3(0.02, -0.035, 0.045)
    var rotation := Vector3(6, -7, 9)
    ui.appearance["head_offset"] = desired
    ui.appearance["head_rotation"] = rotation
    ui.appearance["head_scale"] = 1.12
    ui.controls.get_node("HeadFitName").text = "Aasimar fitting"
    ui.controls.get_node("SaveHeadFit").pressed.emit()
    var persisted := APPEARANCE.settings()
    var fit: Dictionary = APPEARANCE.head_fit_presets(persisted, human_asset)["Aasimar fitting"]
    assert(fit.size() == 3 and not fit.has("skin_color"))
    var transfer := TRANSFER.create_json()
    assert(transfer.ok and TRANSFER.inspect_json(transfer.json).ok)
    ui._choose_race("Human")
    ui._show_category("Heads")
    var picker := ui.controls.get_node("HeadFitPresets") as OptionButton
    assert(picker.item_count == 1 and picker.get_item_text(0) == "Aasimar fitting")
    ui.appearance["head_offset"] = Vector3.ZERO
    ui.appearance["head_rotation"] = Vector3.ZERO
    ui.appearance["head_scale"] = 1.0
    var unchanged: Dictionary = ui.appearance.duplicate(true)
    ui.controls.get_node("LoadHeadFit").pressed.emit()
    assert(ui.appearance.head_offset.is_equal_approx(desired))
    assert(ui.appearance.head_rotation.is_equal_approx(rotation))
    assert(is_equal_approx(ui.appearance.head_scale, 1.12))
    for key in ["skin_color", "skin_slot", "hair", "eye_color", "lip_color", "race", "subrace", "gender", "head_family"]:
        assert(ui.appearance.get(key) == unchanged.get(key))
    ui._choose_race("Dwarf")
    ui._show_category("Heads")
    assert(ui.controls.get_node("LoadHeadFit").disabled)
    assert(APPEARANCE.head_fit_presets(APPEARANCE.settings(), human_asset).size() == 1)
    ui.queue_free()
    await process_frame
    print("HEAD_FIT_PRESETS_OK")
    quit()
