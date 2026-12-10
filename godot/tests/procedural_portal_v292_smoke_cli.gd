extends SceneTree
const HUB_PATH="res://world_hub.tscn"
const EXPEDITION="res://procedural_expedition.tscn"
func _initialize()->void:call_deferred("_run")
func fail(msg:String)->void:
    printerr("PROCEDURAL_PORTAL_V292_FAIL "+msg)
    paused=false
    quit(1)
func _wait_scene(path:String)->Node3D:
    for i in 140:
        await process_frame
        if current_scene!=null and current_scene.scene_file_path==path:return current_scene
    return null
func _run()->void:
    root.size=Vector2i(1280,720)
    if change_scene_to_file(HUB_PATH)!=OK:fail("hub unavailable");return
    var hub:Node3D=await _wait_scene(HUB_PATH)
    if hub==null or hub.quest_controller==null:fail("hub/quest controller failed");return
    var quest:Node=hub.quest_controller
    if not quest.state.has("status"):fail("bounty state not initialized");return
    var previous:String=str(quest.state.status)
    quest.open_destinations()
    if not quest.menu_open() or not paused or quest.destinations_panel==null:
        fail("portal destinations did not open and pause");return
    if quest.destination_bounty_button.disabled!=(previous not in ["accepted","active"]):
        fail("bounty destination button was not gated to accepted quest");return
    var destination_button:Button=quest.destinations_panel.find_child("PortalGeneratedWorld",true,false) as Button
    if destination_button==null or destination_button.disabled:
        fail("generated destination not offered from the hub portal");return
    quest.close_destinations()
    if paused or quest.menu_open():fail("cancel did not restore gameplay");return
    quest.open_destinations()
    destination_button.pressed.emit()
    if not hub.hub_scenery.portal_active or paused or current_scene!=hub:
        fail("choosing the Wilds did not light the portal in place");return
    var gate:Node3D=hub.hub_scenery.get_node("ArcanePortalNearVaelith")
    for local in [Vector3(0,0.6,1.5),Vector3(0,0.6,0.3),Vector3(0,0.6,-0.4)]:
        hub.player.global_position=gate.to_global(local)
        quest._process(0.016)
    if not quest.transitioning:fail("walking through the hub portal did not travel");return
    var generated:Node3D=await _wait_scene(EXPEDITION)
    if generated==null or generated.procedural_expedition==null:
        fail("portal failed to enter generated realm");return
    if generated.expedition_controller==null or not generated.procedural_expedition_mode:
        fail("return controller or world mode missing");return
    var ret:Node3D=generated.procedural_expedition.get_node("ReturnPortal")
    if ret.get_node_or_null("PortalDestinationPedestal")==null or not ret.get_node("PortalOnState").visible:
        fail("Wilds portal missing pedestal or not lit");return
    generated.player.global_position=ret.to_global(Vector3(0,1.0,-1.2))
    generated.expedition_controller._check_portal_crossing()
    generated.player.global_position=ret.to_global(Vector3(0,1.0,0.6))
    generated.expedition_controller._check_portal_crossing()
    if not generated.expedition_controller.transitioning:fail("walking through the Wilds portal did not return");return
    hub=await _wait_scene(HUB_PATH)
    if hub==null or hub.quest_controller==null:
        fail("generated realm could not return to original hub");return
    if str(hub.quest_controller.state.status)!=previous:
        fail("experiment altered bounty state");return
    print("PROCEDURAL_PORTAL_V292_OK hub_to_generated_to_hub=true bounty_state=",previous)
    quit(0)
