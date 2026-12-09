extends SceneTree
## v0.3.291 farm removal, both eager PC and bounded mobile hub streaming.
const HUB=preload("res://hub_v1.tscn")

func _initialize()->void:
    call_deferred("_run")

func _fail(reason:String)->void:
    printerr("HUB_NO_FARM_V291_FAIL "+reason)
    quit(1)

func _assert_farm_absent(hub:Node3D)->bool:
    for name in ["CattleFarmland","CattlePastureApproach","CowPastureFence",
                 "PastureCow1","PastureCow2","PastureCow3",
                 "HayWagonNearPasture","HayWagonCollider",
                 "NorthCowFenceCollider","SouthCowFenceCollider",
                 "WestCowFenceCollider","EastCowFenceCollider"]:
        if hub.find_child(name,true,false)!=null:
            _fail("removed farm node remains: "+name)
            return false
    return true

func _run()->void:
    var pc:Node3D=HUB.instantiate()
    pc.scenery_only=true
    root.add_child(pc)
    for i in 5:await process_frame
    if not pc.loading_ready:
        _fail("normal hub never became ready");return
    for required in ["BlacksmithWorkshop","MerchantHouse",
                     "VaelithAstralElf","BountyBoardCartographersShrine"]:
        if pc.get_node_or_null(required)==null:
            _fail("retained hub element missing: "+required);return
    if not _assert_farm_absent(pc):return
    var pc_mb:int=roundi(OS.get_static_memory_usage()/1048576.0)
    pc.queue_free()
    for i in 5:await process_frame

    var player:=CharacterBody3D.new()
    root.add_child(player)
    var mobile:Node3D=HUB.instantiate()
    mobile.scenery_only=true
    mobile.mobile_streaming_enabled=true
    mobile.stream_target=player
    root.add_child(mobile)
    for i in 5:await process_frame
    if not mobile.loading_ready:
        _fail("streamed mobile hub never became ready");return
    mobile.configure_stream_distance(20.0)
    for location in [Vector3(-8,0,29),Vector3(-8,0,38.8),
                     Vector3(-29,0,-7),Vector3(29,0,-4),Vector3.ZERO]:
        player.position=location
        for i in 3:
            mobile._stream_distant_hub()
            await process_frame
        if not _assert_farm_absent(mobile):return
        var selected:Array=mobile._preferred_stream_groups(player.position)
        if selected.has("farm"):
            _fail("farm still in runtime streaming schedule");return
    if mobile.get_node_or_null("VaelithAstralElf")==null:
        _fail("guide was removed with the farm");return
    print("HUB_NO_FARM_V291_OK normal_hub_MB=",pc_mb,
          " mobile_streamed=true farm_nodes=0 merchant_and_blacksmith_preserved=true")
    quit(0)
