extends SceneTree
## PC default distance and shared slider test; isolated saves.
const DRAW=preload("res://draw_distance_settings.gd")
const MENU_PATH="res://front_menu.tscn"
func _initialize()->void:call_deferred("_run")
func fail(reason:String)->void:
    printerr("DRAW_DISTANCE_PC_V290_FAIL "+reason)
    quit(1)
func _run()->void:
    root.size=Vector2i(1600,900)
    # The default may be retuned; it must be in range and match the slider.
    var default_m:int=DRAW.current_m()
    if DRAW.is_mobile() or default_m<DRAW.MIN_M or default_m>DRAW.MAX_M:
        fail("PC default outside the allowed range: "+str(default_m));return
    var menu=(load(MENU_PATH) as PackedScene).instantiate()
    root.add_child(menu)
    await process_frame
    menu.performance_settings()
    var slider:=menu.find_child("DrawDistanceSlider",true,false) as HSlider
    if slider==null or int(slider.value)!=default_m:
        fail("PC performance slider missing or not showing the saved distance");return
    slider.value=55.0
    if DRAW.current_m()!=55:
        fail("PC preference not persisted");return
    menu.queue_free()
    await process_frame
    var world=(load("res://world.tscn") as PackedScene).instantiate()
    root.add_child(world)
    if not world.pc_mode or not is_equal_approx(world.draw_distance_m,55.0):
        fail("PC world ignored its local setting");return
    if not is_equal_approx(world.camera.far,63.0):
        fail("PC far clip did not reflect 55m setting");return
    if DRAW.forest_active_chunk_radius(55.0,false)!=2 or DRAW.forest_active_chunk_radius(100.0,false)!=3:
        fail("PC forest chunk distance tiers invalid");return
    print("DRAW_DISTANCE_PC_V290_OK saved55 camera63 default=",default_m)
    quit(0)
