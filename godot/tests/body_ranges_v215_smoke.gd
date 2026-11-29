extends SceneTree
const AP=preload("res://character_appearance.gd")
func _initialize() -> void:call_deferred("_run")
func _run() -> void:
 var previous:Dictionary=AP.settings()
 root.size=Vector2i(1673,940)
 var ui:Control=(load("res://creator_workshop.tscn") as PackedScene).instantiate()
 root.add_child(ui)
 await process_frame
 ui._show_category("Body")
 var height:=ui.controls.get_node("PSDHeightSlider") as HSlider
 var frame:=ui.controls.get_node("PSDFrameSlider") as HSlider
 var weight:=ui.controls.get_node("PSDWeightSlider") as HSlider
 assert(height.min_value==30.0 and height.max_value==120.0)
 assert(frame.min_value==0.25 and frame.max_value==2.0)
 assert(weight.min_value==40.0 and weight.max_value==300.0)
 height.value=30
 frame.value=0.25
 weight.value=40
 var smallest:Vector3=AP.body_scale(ui.appearance)
 assert(is_equal_approx(smallest.y,30.0/68.0))
 assert(is_equal_approx(smallest.x,smallest.y*0.25))
 assert(is_equal_approx(smallest.z,smallest.y*40.0/145.0))
 assert(is_equal_approx(ui.model.scale.x,ui.model_base_scale*smallest.x))
 assert(is_equal_approx(ui.selected_height_inches,30.0))
 assert(is_equal_approx(ui.selected_weight_lb,40.0))
 height.value=120
 frame.value=2
 weight.value=300
 var biggest:Vector3=AP.body_scale(ui.appearance)
 assert(is_equal_approx(biggest.y,120.0/68.0))
 assert(is_equal_approx(biggest.x,biggest.y*2.0))
 assert(is_equal_approx(biggest.z,biggest.y*300.0/145.0))
 assert(is_equal_approx(ui.model.scale.z,ui.model_base_scale*biggest.z))
 assert(is_equal_approx(ui.selected_height_inches,120.0))
 assert(is_equal_approx(ui.selected_weight_lb,300.0))
 assert(is_equal_approx(float(AP.settings().get("weight_scale",0.0)),300.0/145.0))
 assert(is_equal_approx(float(AP.settings().get("height_scale",0.0)),120.0/68.0))
 var attach:BoneAttachment3D=ui.model.find_child("ModularAppearance",true,false) as BoneAttachment3D
 assert(attach!=null)
 assert(attach.bone_idx>=0)
 AP.save(previous)
 print("BODY_RANGES_V215_OK min 2ft6 40lb 0.25 max 10ft 300lb 2.0 and persistent full-scale visual")
 quit(0)
