extends SceneTree
const TERRAIN=preload("res://expedition_terrain_settings.gd")
const FPS=preload("res://fps_counter_settings.gd")
const WORLD="res://procedural_expedition.tscn"
func _initialize()->void:call_deferred("_run")
func fail(reason:String)->void:
    printerr("TERRAIN_FPS_PAUSE_V296_FAIL "+reason)
    paused=false
    quit(1)
func _run()->void:
    if TERRAIN.current_chunks()!=49 or FPS.enabled():
        fail("fresh isolated preferences should default 49 chunks/FPS OFF");return
    var front=(load("res://front_menu.tscn") as PackedScene).instantiate()
    root.add_child(front)
    await process_frame
    front.performance_settings()
    var frontend:OptionButton=front.find_child("TerrainLoadingDistance",true,false)
    var frontend_fps:CheckButton=front.find_child("ShowFPSCounter",true,false)
    if frontend==null or frontend_fps==null or frontend.selected!=2 or frontend_fps.button_pressed:
        fail("main-menu graphic settings missing or incorrect");return
    frontend.select(1)
    frontend.item_selected.emit(1)
    frontend_fps.button_pressed=true
    if TERRAIN.current_chunks()!=25 or not FPS.enabled():
        fail("main menu settings not persisted");return
    front.queue_free()
    await process_frame
    if change_scene_to_file(WORLD)!=OK:fail("cannot open generated world");return
    for i in 22:await process_frame
    var world:Node3D=current_scene
    if world==null or world.procedural_expedition==null:
        fail("generated world missing");return
    var exp:Node3D=world.procedural_expedition
    if not world.pc_mode and (exp.load_radius!=2 or exp.keep_radius!=2):
        fail("saved mobile chunk radius not applied before chunk streaming");return
    if world.pc_mode and (exp.load_radius!=4 or exp.keep_radius!=4):
        fail("desktop native terrain radius unexpectedly changed");return
    var controller:Node=world.expedition_controller
    if not controller.fps_label.visible:
        fail("saved FPS setting not visible");return
    if world.pc_mode:
        var pc:Control=world._pc_pause
        if pc==null:fail("PC pause menu unavailable");return
        world.hud_action("Menu")
        pc.open_settings()
        var menu_chunks:OptionButton=pc.find_child("PauseTerrainLoadingDistance",true,false)
        var menu_fps:CheckButton=pc.find_child("PauseShowFPS",true,false)
        if menu_chunks==null or menu_fps==null or not menu_chunks.visible:
            fail("PC Pause Settings controls missing");return
        menu_chunks.select(0)
        menu_chunks.item_selected.emit(0)
        if exp.load_radius!=1 or exp.keep_radius!=1 or TERRAIN.current_chunks()!=9:
            fail("PC live pause edit did not shrink terrain ring");return
        menu_fps.button_pressed=false
        if FPS.enabled() or controller.fps_label.visible:
            fail("PC pause FPS toggle not live");return
        world._set_pause_visible(false)
    else:
        var panel:PanelContainer=world.menu_panel
        world.hud_action("Menu")
        var menu_chunks:OptionButton=panel.find_child("PauseTerrainLoadingDistance",true,false)
        var menu_fps:CheckButton=panel.find_child("PauseShowFPS",true,false)
        if menu_chunks==null or menu_fps==null or not panel.visible:
            fail("mobile Pause controls missing");return
        menu_chunks.select(0)
        menu_chunks.item_selected.emit(0)
        if exp.load_radius!=1 or exp.keep_radius!=1 or TERRAIN.current_chunks()!=9:
            fail("mobile live pause edit did not shrink terrain ring");return
        menu_fps.button_pressed=false
        if FPS.enabled() or controller.fps_label.visible:
            fail("mobile pause FPS toggle not live");return
        world.hud_action("Menu")
    for i in 6:await process_frame
    if exp.chunks.size()>9:
        fail("shrinking to 9 retained too many chunks: "+str(exp.chunks.size()));return
    if not exp.set_terrain_chunks(49):fail("could not restore 49");return
    for i in 30:await process_frame
    if exp.load_radius!=3 or exp.chunks.size()<=9 or exp.chunks.size()>49:
        fail("growing terrain rings does not stream live");return
    if not TERRAIN.save_chunks(49) or not FPS.save_enabled(false):
        fail("could not restore original defaults");return
    print("TERRAIN_FPS_PAUSE_V296_OK mobile=",not world.pc_mode,
        " pause_live=9->49 save_persistence=true fps_visible_toggle=true")
    quit(0)
