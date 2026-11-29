extends SceneTree
const W=preload("res://weapon_catalog.gd")
func _initialize()->void:call_deferred("_run")
func _run()->void:
    root.size=Vector2i(1600,900)
    var scene:=load("res://equipment_fitting_room.tscn") as PackedScene
    assert(scene!=null)
    var ui:=scene.instantiate()
    root.add_child(ui)
    await process_frame
    assert(ui.weapon_keys.has("greataxe"))
    ui._weapon_changed(ui.weapon_keys.find("greataxe"))
    ui.animator.pause()
    ui._paused=true
    for i in 12:await process_frame
    var attach:=ui.model.find_child(W.ATTACHMENT_NAME,true,false) as BoneAttachment3D
    var fitting:=attach.get_node_or_null(W.FIT_OFFSET_NAME) as Node3D
    var source:=fitting.get_node_or_null("SourceWeapon") as Node3D
    assert(source!=null)
    var before:=fitting.to_global(source.position)
    var image:=root.get_texture().get_image()
    assert(image.save_png("G:/ChatGPT Projects/Forests of Hell/Creator Review/equipment_axe_roll_v221_before.png")==OK)
    (ui.controls["Roll"] as SpinBox).value=55.0
    for i in 12:await process_frame
    var after:=fitting.to_global(source.position)
    assert(before.distance_to(after)<0.0001,"Axe Roll shifted the stable visual anchor")
    image=root.get_texture().get_image()
    assert(image.save_png("G:/ChatGPT Projects/Forests of Hell/Creator Review/equipment_axe_roll_v221_after.png")==OK)
    print("AXE_ROLL_GPU_V221_OK stable visual anchor, 55 degree roll, existing supplied greataxe, two source screenshots")
    ui.queue_free()
    quit(0)
