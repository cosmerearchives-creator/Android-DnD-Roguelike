extends SceneTree
const AP=preload("res://character_appearance.gd")
const OUTPUT="G:/ChatGPT Projects/Forests of Hell/Workflow Pipeline QA/"

func _initialize()->void:call_deferred("_run")
func _run()->void:
    root.size=Vector2i(1673,940)
    var ui:Control=(load("res://creator_workshop.tscn") as PackedScene).instantiate()
    root.add_child(ui)
    await process_frame
    ui.gender_selection="Female"
    AP.switch_gender(ui.appearance,"Female")
    ui._refresh_model()
    ui.appearance["fur_enabled"]=false
    ui.appearance["skin_pattern"]=0
    ui.appearance["hair"]=0
    ui.appearance["beard"]=0
    AP.select_ears(ui.appearance,0)
    AP.select_head(ui.appearance,1)
    ui._update_appearance()
    ui._show_category("Heads")
    assert(ui.controls.get_node_or_null("HeadStyle0")!=null)
    assert(ui.controls.get_node_or_null("HeadStyle1")!=null)
    assert(ui.controls.get_node_or_null("HeadSizeSlider")!=null)
    for axis in range(3):
        assert(ui.controls.get_node_or_null("HeadAxisSlider%d" % axis)!=null)
        assert(ui.controls.get_node_or_null("HeadRotationSlider%d" % axis)!=null)
    assert(ui.controls.get_node_or_null("HeadResetFit")!=null)
    await _capture("v228_head_full_body")
    ui.camera.size=0.85
    ui.camera.position.y=1.63
    ui.camera.look_at(Vector3(0,1.63,0))
    await _capture("v228_head_front")
    ui.model.rotation.y=PI/2.0
    await _capture("v228_head_side")
    ui.model.rotation.y=PI
    await _capture("v228_head_back")
    AP.select_head(ui.appearance,0)
    ui.model.rotation.y=0
    ui._update_appearance()
    await _capture("v228_original_head_front")
    print("HEAD_BODY_PALETTE_V228_CAPTURE_OK Appearance Heads controls and real GPU captures")
    ui.queue_free()
    quit(0)

func _capture(name:String)->void:
    for frame in range(4):await process_frame
    await RenderingServer.frame_post_draw
    var dest:String=OUTPUT+name+".png"
    var img:=root.get_texture().get_image()
    assert(img!=null and img.get_width()>100)
    assert(img.save_png(dest)==OK)
    print("CAPTURE ",dest," ",img.get_width(),"x",img.get_height())
