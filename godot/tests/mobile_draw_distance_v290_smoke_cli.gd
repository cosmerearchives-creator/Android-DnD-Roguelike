extends SceneTree
## Per-device draw-distance/Android bounded hub regression.
## Run in isolated APPDATA with FOH_TEST_MOBILE_STARTUP=1 and
## FOH_TEST_MOBILE_HUB_STREAMING=1; never touch player save data.
const DRAW=preload("res://draw_distance_settings.gd")
const PHONE=preload("res://phone_quality.gd")
const MENU_PATH="res://front_menu.tscn"

func _initialize()->void:call_deferred("_run")

func fail(reason:String)->void:
    printerr("DRAW_DISTANCE_V290_FAIL "+reason)
    quit(1)

func _run()->void:
    root.size=Vector2i(1536,708)
    # Defaults may be retuned; they must stay in range and rise with quality.
    if not DRAW.is_mobile() or DRAW.current_m()<DRAW.MIN_M or DRAW.current_m()>DRAW.MAX_M:
        fail("fresh mobile default outside the allowed range");return
    var previous:int=0
    for preset in [PHONE.ULTRA_PERFORMANCE,PHONE.SUPER_PERFORMANCE,PHONE.PERFORMANCE,PHONE.BALANCED,PHONE.QUALITY]:
        if not PHONE.save(str(preset)):fail("could not save preset "+str(preset));return
        var metres:int=DRAW.current_m()
        if metres<DRAW.MIN_M or metres>DRAW.MAX_M or metres<previous:
            fail("per-preset draw distance out of range or not rising: "+str(preset)+"="+str(metres));return
        previous=metres
    if not PHONE.save(PHONE.PERFORMANCE):
        fail("could not restore Performance mode");return
    if DRAW.save_m(19) or DRAW.save_m(101):
        fail("out-of-range preferences saved");return
    if not DRAW.save_m(20) or DRAW.current_m()!=20:
        fail("20m minimum not persisted");return
    if DRAW.hub_load_radius(20.0)>=DRAW.hub_load_radius(40.0):
        fail("higher setting does not extend hub preload");return
    if DRAW.hub_unload_radius(40.0)<=DRAW.hub_load_radius(40.0):
        fail("hub unload lacks hysteresis");return
    if DRAW.hub_max_groups(40.0)!=1 or DRAW.hub_max_groups(70.0)!=2 or DRAW.hub_max_groups(100.0)!=3:
        fail("high-resolution hub residency caps incorrect");return
    if DRAW.forest_active_chunk_radius(40.0,true)>1 or DRAW.forest_active_chunk_radius(100.0,true)>2:
        fail("phone forest residency unbounded");return
    var menu=(load(MENU_PATH) as PackedScene).instantiate()
    root.add_child(menu)
    await process_frame
    menu.performance_settings()
    var slider:=menu.find_child("DrawDistanceSlider",true,false) as HSlider
    var label:=menu.find_child("DrawDistanceStatus",true,false) as Label
    if slider==null or label==null:
        fail("draw distance slider missing from Performance settings");return
    if slider.min_value!=20.0 or slider.max_value!=100.0 or slider.value!=20.0:
        fail("slider range or saved value incorrect");return
    slider.value=100.0
    if DRAW.current_m()!=100 or not label.text.contains("100 m"):
        fail("100m setting not saved/previewed");return
    slider.value=40.0
    if DRAW.current_m()!=40:
        fail("40m setting not restored");return
    menu.queue_free()
    await process_frame
    if change_scene_to_file("res://world_hub.tscn")!=OK:
        fail("world_hub unavailable");return
    for i in 12:await process_frame
    var world:Node3D=current_scene
    if world==null or world.pc_mode or world.camera==null:
        fail("mobile world not initialized");return
    if not is_equal_approx(float(world.draw_distance_m),40.0) or not is_equal_approx(world.camera.far,48.0):
        fail("camera did not apply 40m device setting");return
    var hub:Node3D=world.hub_scenery
    if hub==null or not bool(hub.get("mobile_streaming_enabled")):
        fail("hub streaming not enabled");return
    if not is_equal_approx(float(hub.get("stream_load_radius")),48.0) or int(hub.get("stream_max_groups"))!=1:
        fail("hub still using old fixed 19m streaming distance");return
    # Turning the camera must never change which group is eligible.
    # This avoids the old viewport-facing "disappearing buildings" effect.
    var before_turn:Array=hub.call("_preferred_stream_groups",world.player.position)
    world.camera.rotation.y+=PI
    var after_turn:Array=hub.call("_preferred_stream_groups",world.player.position)
    if before_turn!=after_turn:
        fail("hub scenery still gated by camera-facing line of sight");return
    # Groups load their files in the background; update until settled.
    for i in 900:
        hub.call("_stream_distant_hub")
        await process_frame
        if i>=3 and hub._stream_requested.is_empty():break
    var present:int=0
    for name in ["BlacksmithWorkshop","MerchantHouse","CattleFarmland"]:
        if hub.get_node_or_null(name)!=null:present+=1
    if present!=1:
        fail("40m preload must show one heavy hub group at spawn, not "+str(present));return
    if hub.get_node_or_null("CattleFarmland")!=null or hub.get_node_or_null("CattlePastureApproach")!=null:
        fail("removed livestock farm or approach path still present");return
    var resident_mb:int=roundi(OS.get_static_memory_usage()/1048576.0)
    if resident_mb>1800:
        fail("heavy hub memory unexpectedly exceeds 1800MB: "+str(resident_mb));return
    # A low-end setting still unloads distant groups. All original models
    # remain intact on disk; only the node residency changes.
    hub.call("configure_stream_distance",20.0)
    world.player.global_position=Vector3(110,0,0)
    hub.call("_stream_distant_hub")
    await process_frame
    for name in ["BlacksmithWorkshop","MerchantHouse","CattleFarmland"]:
        if hub.get_node_or_null(name)!=null:
            fail("distant zone remained after decreasing view distance");return
    print("DRAW_DISTANCE_V290_OK 20-100 saved slider default40 camera48 preload48 one-group-cap resident_mb=",resident_mb)
    quit(0)
