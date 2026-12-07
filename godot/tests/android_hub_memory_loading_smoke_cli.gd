extends SceneTree
# Local regression for resource-driven Android hub entry. Does not modify saves.
func _initialize()->void:
    call_deferred("_run")
func _fail(reason:String)->void:
    printerr("ANDROID_HUB_MEMORY_FAIL ",reason)
    quit(1)
func _run()->void:
    var start:int=Time.get_ticks_msec()
    var result:Error=change_scene_to_file("res://world_hub.tscn")
    if result!=OK:
        _fail("change_scene_to_file error "+str(result))
        return
    var hub:Node=null
    for i in 240:
        await process_frame
        if current_scene!=null and current_scene.get("hub_mode")==true:
            hub=current_scene
            if hub.get_node_or_null("HubSceneryOnly")!=null and hub.get("player")!=null:
                break
    if hub==null:
        _fail("hub scene never appeared")
        return
    var scenery:=hub.get_node_or_null("HubSceneryOnly")
    if scenery==null or not scenery.loading_ready:
        _fail("scenery did not complete")
        return
    if hub.get("player")==null or hub.get("camera")==null or hub.get("hud")==null:
        _fail("world player/camera/HUD missing")
        return
    for name in ["BlacksmithWorkshop","BlacksmithHouse","MerchantHouse","CattleFarmland","IronhideMinotaurBlacksmith","VaelithAstralElf","ArcanePortalNearVaelith","BountyBoardCartographersShrine","TrainingDummies"]:
        if scenery.get_node_or_null(name)==null:
            _fail("hub node missing "+name)
            return
    var cows:=scenery.get_node("CattleFarmland")
    for index in range(1,4):
        var cow=cows.get_node_or_null("PastureCow%d" % index)
        if cow==null:
            _fail("cow missing "+str(index))
            return
        var rig=cow.find_child("Skeleton3D",true,false) as Skeleton3D
        if rig==null or rig.get_bone_count()!=33:
            _fail("cow source rig changed")
            return
    var minotaur=scenery.get_node("IronhideMinotaurBlacksmith")
    var source_rig=minotaur.find_child("Skeleton3D",true,false) as Skeleton3D
    if source_rig==null or source_rig.get_bone_count()!=28:
        _fail("minotaur source rig mismatch")
        return
    if scenery.hammer==null or scenery.hammer.name!="TwoHandedMaul":
        _fail("blacksmith maul not attached")
        return
    if scenery.portal_off_model==null or scenery.portal_on_model==null:
        _fail("portal models missing")
        return
    if not scenery.portal_off_model.visible or scenery.portal_on_model.visible:
        _fail("portal default state changed")
        return
    print("ANDROID_HUB_MEMORY_PASS all hub models, 33-bone cows, 28-bone minotaur, original maul, portal states, world player and HUD ready; elapsed_ms=",Time.get_ticks_msec()-start," static_mb=",roundi(OS.get_static_memory_usage()/1048576.0))
    quit(0)
