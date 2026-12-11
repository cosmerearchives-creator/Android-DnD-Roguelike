extends SceneTree
# Integrated native world-hub memory regression.
# Run with FOH_TEST_MOBILE_HUB_STREAMING=1 and isolated APPDATA.
const DRAW=preload("res://draw_distance_settings.gd")
func _initialize()->void:call_deferred("_run")
func _fail(reason:String)->void:
    printerr("WORLD_HUB_STREAM_FAIL ",reason)
    quit(1)
func _frames(n:int)->void:
    for i in n:await process_frame
# Streamed groups load their source files in the background, so keep
# updating until no read is outstanding (or ~15 s pass).
func _settle(target:Node)->void:
    for i in 900:
        target._stream_distant_hub()
        await process_frame
        if i>=3 and target._stream_requested.is_empty():return
func _run()->void:
    if OS.get_environment("FOH_TEST_MOBILE_HUB_STREAMING")!="1":
        _fail("isolated mobile streaming switch not enabled")
        return
    # Preserve the original low-memory 19m-zone expectations by selecting
    # the new 20m setting in this isolated regression only.
    if not DRAW.save_m(20):
        _fail("could not configure low-memory draw distance");return
    if change_scene_to_file("res://world_hub.tscn")!=OK:
        _fail("native world_hub.tscn failed")
        return
    await _frames(9)
    var world=current_scene
    if world==null or not world.hub_mode:
        _fail("world hub never opened")
        return
    if world.player==null or world.hud==null or world.camera==null:
        _fail("native player, HUD or camera missing")
        return
    var scenery=world.hub_scenery
    if scenery==null or not scenery.loading_ready or not scenery.mobile_streaming_enabled:
        _fail("scenery streaming not enabled and ready")
        return
    if scenery.stream_target!=world.player:
        _fail("stream target is not the real player")
        return
    if scenery.get_node_or_null("BountyBoardCartographersShrine")==null or scenery.get_node_or_null("VaelithAstralElf")==null:
        _fail("core hub NPC or quest board missing")
        return
    if scenery.get_node_or_null("BlacksmithWorkshop")!=null or scenery.get_node_or_null("CattleFarmland")!=null or scenery.get_node_or_null("MerchantHouse")!=null:
        _fail("distant models unexpectedly loaded at native hub spawn")
        return
    var initial_mb=roundi(OS.get_static_memory_usage()/1048576.0)
    print("WORLD_HUB_STREAM_INITIAL_MB=",initial_mb)
    world.player.global_position=scenery._group_position("blacksmith")+Vector3(0,0,6)
    await _settle(scenery)
    if scenery.get_node_or_null("BlacksmithWorkshop")==null or scenery.hammer!=null or scenery.blacksmith_rig==null:
        _fail("native blacksmith zone failed")
        return
    print("WORLD_HUB_STREAM_BLACKSMITH_MB=",roundi(OS.get_static_memory_usage()/1048576.0))
    world.player.global_position=scenery._group_position("merchant")+Vector3(6,0,0)
    await _settle(scenery)
    if scenery.get_node_or_null("BlacksmithWorkshop")!=null or scenery.get_node_or_null("MerchantHouse")==null:
        _fail("native merchant load or blacksmith unload failed")
        return
    world.player.global_position=Vector3(-60,0,40)
    await _settle(scenery)
    # The entire former livestock farm was removed; approaching its old
    # coordinates must never instantiate cows, fences, hay or farm ground.
    if scenery.get_node_or_null("CattleFarmland")!=null or scenery.get_node_or_null("MerchantHouse")!=null:
        _fail("former farm area unexpectedly spawned scenery or retained merchant")
        return
    if scenery.get_node_or_null("CattlePastureApproach")!=null:
        _fail("former pasture dirt path was not removed")
        return
    print("WORLD_HUB_STREAM_FARM_REMOVED_MB=",roundi(OS.get_static_memory_usage()/1048576.0))
    world.player.global_position=Vector3.ZERO
    await _settle(scenery)
    if scenery.get_node_or_null("CattleFarmland")!=null:
        _fail("removed farm reappeared after returning to spawn")
        return
    print("WORLD_HUB_STREAM_PASS initial_mb=",initial_mb," final_mb=",roundi(OS.get_static_memory_usage()/1048576.0)," selected_player=",world.player.name)
    quit(0)
