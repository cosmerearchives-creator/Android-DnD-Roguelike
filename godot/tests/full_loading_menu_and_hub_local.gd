extends SceneTree
## Actual UI: menu buttons trigger persistent loading overlays, then original
## selector and native world hub. Use isolated APPDATA to protect player saves.
const OUT="G:/ChatGPT Projects/Forests of Hell/Asset Imports 2026-12-06/"
func _initialize()->void:call_deferred("_run")
func _fail(reason:String)->void:
    printerr("LOADING_FLOW_FAIL ",reason)
    quit(1)
func _frames(n:int)->void:
    for i in n:await process_frame
func _button(node:Node,label:String)->Button:
    for child in node.find_children("*","Button",true,false):
        var candidate:=child as Button
        if candidate.text==label:return candidate
    return null
func _image(file:String)->void:
    if DisplayServer.get_name()=="headless":return
    var result:=root.get_texture().get_image().save_png(OUT+file)
    print("LOADING_FLOW_CAPTURE ",file," saved=",result)
func _run()->void:
    var start:Error=change_scene_to_file("res://front_menu.tscn")
    if start!=OK:_fail("menu failed");return
    await _frames(5)
    var menu=current_scene
    var button=_button(menu,"New Character")
    if button==null:_fail("New Character button missing");return
    button.pressed.emit()
    var loading=root.get_node_or_null("ForestLoading")
    if loading==null or not loading.visible or loading.loading_scene_target!="res://origin_character_select.tscn":
        _fail("No loading overlay immediately after New Character");return
    if not "character" in loading.subtitle.text.to_lower():
        _fail("Character loading message absent: "+loading.subtitle.text);return
    print("LOADING_FLOW_CHARACTER_OVERLAY_IMMEDIATE_OK ",loading.subtitle.text)
    await _frames(2)
    _image("Character Selection Loading Screen.png")
    var started:int=Time.get_ticks_msec()
    var selector:Node=null
    for i in 2400:
        if current_scene!=null and current_scene.name=="OriginCharacterSelect" and not loading.visible:
            selector=current_scene
            break
        await process_frame
    if selector==null:
        _fail("Selector did not become ready or overlay never dismissed: "+str([current_scene,loading.subtitle.text]));return
    var ids:Array=[]
    for entry in selector.ROSTER:ids.append(str(entry["id"]))
    if ids!=["unknown_tiefling","unknown_aasimar","unknown_sea_elf_archer","unknown_gnome","unknown_shifter","unknown_sea_elf"]:
        _fail("Wrong packaged selector roster: "+str(ids));return
    if selector.stage_figures.size()!=6:
        _fail("Six original characters not staged");return
    _image("Corrected Selection Tiefling and Male Sea Elf.png")
    print("LOADING_FLOW_CHARACTER_READY_OK elapsed_ms=",Time.get_ticks_msec()-started," names=",ids)
    # Return via existing menu, without touching the persistent saved hero.
    if change_scene_to_file("res://front_menu.tscn")!=OK:
        _fail("Could not return to menu");return
    await _frames(5)
    menu=current_scene
    button=_button(menu,"Enter Hub")
    if button==null:_fail("Enter Hub button missing");return
    button.pressed.emit()
    if not loading.visible or loading.loading_scene_target!="res://world_hub.tscn":
        _fail("No visible loading overlay immediately after Enter Hub");return
    if not "hub" in loading.subtitle.text.to_lower():
        _fail("Hub loading message absent: "+loading.subtitle.text);return
    print("LOADING_FLOW_HUB_OVERLAY_IMMEDIATE_OK ",loading.subtitle.text)
    await _frames(2)
    _image("Hub Loading Screen.png")
    started=Time.get_ticks_msec()
    var hub:Node=null
    for i in 2400:
        if current_scene!=null and current_scene.get("hub_mode")==true and not loading.visible:
            hub=current_scene
            break
        await process_frame
    if hub==null:
        _fail("Native gameplay hub did not become ready: "+str([current_scene,loading.subtitle.text]));return
    if hub.player==null or hub.hud==null or hub.camera==null or hub.get_node_or_null("HubSceneryOnly")==null:
        _fail("Original controller/HUD/camera/hub assets missing");return
    var scenery=hub.get_node("HubSceneryOnly")
    if scenery.hub_camera!=null or scenery.gnome_actor!=null:
        _fail("Old duplicate prototype camera/player leaked into native game");return
    _image("Full Game Hub After Loading.png")
    print("LOADING_FLOW_HUB_READY_OK elapsed_ms=",Time.get_ticks_msec()-started,
          " original_camera=",hub.camera.projection," native_player=",hub.player.name)
    print("LOADING_FLOW_PASS selector_loading_visible hub_loading_visible corrected_roster original_world")
    hub._leave_world()
    await _frames(5)
    quit(0)
