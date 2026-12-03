extends SceneTree
const AP=preload("res://character_appearance.gd")
func _initialize()->void:call_deferred("_run")
func _run()->void:
    var path:="user://appearance.cfg"
    var prior_exists:=FileAccess.file_exists(path)
    var saved_bytes:PackedByteArray=FileAccess.get_file_as_bytes(path) if prior_exists else PackedByteArray()
    var creator:Control=(load("res://creator_workshop.tscn") as PackedScene).instantiate()
    root.add_child(creator)
    await process_frame
    var save_button:=creator.find_child("SaveAttachmentPoints",true,false) as Button
    var success:bool=save_button!=null
    if success:
        var expected:=Vector3(0.017,0.022,-0.034)
        creator.appearance["head_offset"]=expected
        save_button.pressed.emit()
        var reloaded:=AP.settings()
        success=(reloaded.get("head_offset",Vector3.ZERO) as Vector3).is_equal_approx(expected)
        success=success and str(creator._warning_label.text).contains("saved")
    if prior_exists:
        var file:=FileAccess.open(path,FileAccess.WRITE)
        if file!=null:
            file.store_buffer(saved_bytes)
            file.close()
    else:
        DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
    creator.queue_free()
    await process_frame
    if not success:
        printerr("CREATOR_ATTACHMENT_V270_FAILED: button or saved head attachment")
        quit(1)
        return
    print("CREATOR_ATTACHMENT_V270_OK: button commits attachment profile and restored prior save")
    quit(0)
