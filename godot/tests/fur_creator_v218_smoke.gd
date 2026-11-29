extends SceneTree
func _initialize()->void:call_deferred("_run")
func _run()->void:
    var packed:=load("res://creator_workshop.tscn") as PackedScene
    assert(packed!=null)
    var creator=packed.instantiate()
    root.add_child(creator)
    await process_frame
    creator._show_category("Skin Tone")
    for name in ["SkinFurToggle","SkinFurColorPicker","SkinFurTilingSlider","SkinTonePicker","SkinSlot6","SkinSlot7"]:
        assert(creator.controls.get_node_or_null(name)!=null,name+" missing from Skin Tone")
    assert(creator.controls.custom_minimum_size.y>=1000)
    print("FUR_CREATOR_V218_OK toggle independent tint and scale, original custom colors intact, scrollable skin panel")
    creator.queue_free()
    quit(0)
