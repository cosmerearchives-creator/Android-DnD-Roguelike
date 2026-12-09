extends SceneTree
const PHONE=preload("res://phone_quality.gd")
const GRASS=preload("res://grass_preferences.gd")
const WORLD_PATH="res://procedural_expedition.tscn"
func _initialize()->void:call_deferred("_run")
func fail(msg:String)->void:
    printerr("MOBILE_EXPEDITION_V292_FAIL "+msg)
    quit(1)
func _run()->void:
    if not PHONE.is_phone():fail("mobile simulation environment not enabled");return
    if GRASS.has_override():fail("isolated test unexpectedly has an override");return
    for entry in [
        {"name":PHONE.ULTRA_PERFORMANCE,"expected":false},
        {"name":PHONE.SUPER_PERFORMANCE,"expected":false},
        {"name":PHONE.PERFORMANCE,"expected":true},
        {"name":PHONE.BALANCED,"expected":true},
        {"name":PHONE.QUALITY,"expected":true}
    ]:
        if not PHONE.save(str(entry.name)) or PHONE.uses_3d_grass_tile()!=bool(entry.expected):
            fail("first-run 3D grass default wrong for "+str(entry.name));return
    # The visible checkbox follows newly selected defaults until the first
    # manual override. It must not silently remain ON after choosing Ultra.
    if not PHONE.save(PHONE.PERFORMANCE):fail("could not restore default Performance");return
    var defaults_menu=(load("res://front_menu.tscn") as PackedScene).instantiate()
    root.add_child(defaults_menu)
    await process_frame
    defaults_menu.performance_settings()
    var defaults_toggle:=defaults_menu.find_child("Grass3DToggle",true,false) as CheckButton
    var preset_selector:=defaults_menu.find_child("PhoneQualityPreset",true,false) as OptionButton
    if defaults_toggle==null or preset_selector==null or not defaults_toggle.button_pressed:
        fail("first-run grass toggle did not show Performance default ON");return
    preset_selector.select(0)
    preset_selector.item_selected.emit(0)
    if defaults_toggle.button_pressed:
        fail("Ultra default OFF was not reflected in the grass checkbox");return
    preset_selector.select(2)
    preset_selector.item_selected.emit(2)
    if not defaults_toggle.button_pressed:
        fail("Performance default ON was not reflected after preset change");return
    defaults_menu.queue_free()
    await process_frame
    if not PHONE.save(PHONE.ULTRA_PERFORMANCE):fail("could not save Ultra");return
    if not GRASS.save_enabled(true) or not PHONE.uses_3d_grass_tile():
        fail("Ultra mode cannot opt in to 3D grass");return
    var menu=(load("res://front_menu.tscn") as PackedScene).instantiate()
    root.add_child(menu)
    await process_frame
    menu.performance_settings()
    var toggle:=menu.find_child("Grass3DToggle",true,false) as CheckButton
    if toggle==null or not toggle.button_pressed:
        fail("settings grass toggle missing or not showing saved state");return
    toggle.button_pressed=false
    if not GRASS.has_override() or PHONE.uses_3d_grass_tile():
        fail("off toggle did not persist");return
    toggle.button_pressed=true
    if not PHONE.uses_3d_grass_tile():
        fail("on toggle did not persist");return
    menu.queue_free()
    await process_frame
    if change_scene_to_file(WORLD_PATH)!=OK:
        fail("procedural world scene failed to load");return
    for i in 13:await process_frame
    var world:Node3D=current_scene
    if world==null or world.pc_mode or world.procedural_expedition==null:
        fail("simulated mobile procedural world not ready");return
    var expedition:Node3D=world.procedural_expedition
    if not expedition.grass_enabled or expedition.get_node_or_null("ReturnPortal")==null:
        fail("3D grass override or return portal missing");return
    # Deliberately run the full desktop visual assets on Android; only
    # streaming radius is bounded for RAM. This is not a mobile LOD preset.
    if not expedition.pc_high or world.camera.far<600.0:
        fail("Android is still using simplified graphics or short draw range");return
    if expedition.get_node_or_null("GeneratedDistantMountainRelief")==null:
        fail("continuous procedural mountain horizon missing");return
    var layers:Dictionary=expedition.chunks
    if layers.size()>49:
        fail("unbounded mobile terrain chunks: "+str(layers.size()));return
    var before:int=expedition.generated_count
    world.player.global_position=Vector3(110,10,110)
    for i in 15:await process_frame
    if expedition.generated_count<=before or expedition.chunks.size()>49:
        fail("mobile terrain streaming failed or exceeded budget");return
    # Quick sight-seeing jumps must not accumulate distant GLB scenes,
    # terrain colliders or 3D grass outside the bounded mobile residency.
    for checkpoint in 8:
        world.expedition_controller.visit_next_landmark()
        for j in 5:await process_frame
        if expedition.chunks.size()>49:
            fail("rapid mobile landmark jump retained excess terrain chunks");return
    if not GRASS.save_enabled(false):fail("cannot save off");return
    if change_scene_to_file(WORLD_PATH)!=OK:fail("cannot reload generated world");return
    for i in 5:await process_frame
    world=current_scene
    expedition=world.procedural_expedition
    if expedition.grass_enabled:
        fail("saved off-toggle ignored on reload");return
    var memory_mib:int=roundi(OS.get_static_memory_usage()/1048576.0)
    if memory_mib>1800:fail("mobile static memory > 1800 MiB: "+str(memory_mib));return
    print("MOBILE_EXPEDITION_V292_OK grass_override=true off_and_on=true mobile_chunk_cap=49 static_MiB=",memory_mib)
    quit(0)
