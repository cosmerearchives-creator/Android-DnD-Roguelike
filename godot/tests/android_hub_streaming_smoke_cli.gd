extends SceneTree
# Mobile hub streaming test on a desktop/headless runner; no changes to saves.
func _initialize()->void:call_deferred("_run")
func _fail(reason:String)->void:
    printerr("HUB_STREAM_FAIL ",reason)
    quit(1)
func _frames(count:int)->void:
    for i in count:await process_frame
func _run()->void:
    var world:=Node3D.new()
    root.add_child(world)
    var player:=CharacterBody3D.new()
    player.name="MobileTestPlayer"
    world.add_child(player)
    var scene:PackedScene=load("res://hub_v1.tscn") as PackedScene
    if scene==null:
        _fail("hub_v1.tscn missing")
        return
    var hub=scene.instantiate() as Node3D
    hub.scenery_only=true
    hub.mobile_streaming_enabled=true
    hub.stream_target=player
    world.add_child(hub)
    await _frames(20)
    if not hub.loading_ready or hub.get_node_or_null("VaelithAstralElf")==null or hub.get_node_or_null("BountyBoardCartographersShrine")==null:
        _fail("essential near-center assets missing")
        return
    if hub.get_node_or_null("CattleFarmland")!=null or hub.get_node_or_null("BlacksmithWorkshop")!=null or hub.get_node_or_null("MerchantHouse")!=null:
        _fail("distant models loaded at spawn")
        return
    var initial_mb:int=roundi(OS.get_static_memory_usage()/1048576.0)
    print("HUB_STREAM_INITIAL_MB=",initial_mb)
    player.position=Vector3(29,0,-4)
    hub._stream_distant_hub()
    await _frames(2)
    hub._stream_distant_hub()
    await _frames(2)
    if hub.get_node_or_null("BlacksmithWorkshop")==null or hub.get_node_or_null("IronhideMinotaurBlacksmith")==null or hub.hammer==null:
        _fail("blacksmith group failed to stream")
        return
    var blacksmith_rig=hub.blacksmith.find_child("Skeleton3D",true,false) as Skeleton3D
    if blacksmith_rig==null or blacksmith_rig.get_bone_count()!=28:
        _fail("original minotaur rig mismatched")
        return
    print("HUB_STREAM_BLACKSMITH_MB=",roundi(OS.get_static_memory_usage()/1048576.0))
    player.position=Vector3(-29,0,-7)
    hub._stream_distant_hub()
    await _frames(2)
    hub._stream_distant_hub()
    await _frames(2)
    if hub.get_node_or_null("BlacksmithWorkshop")!=null or hub.get_node_or_null("MerchantHouse")==null:
        _fail("old blacksmith not unloaded or merchant missing")
        return
    print("HUB_STREAM_MERCHANT_MB=",roundi(OS.get_static_memory_usage()/1048576.0))
    player.position=Vector3(-8,0,29)
    hub._stream_distant_hub()
    await _frames(2)
    hub._stream_distant_hub()
    await _frames(2)
    var farmland=hub.get_node_or_null("CattleFarmland")
    if farmland==null or hub.get_node_or_null("MerchantHouse")!=null:
        _fail("merchant not unloaded or farm missing")
        return
    for i in range(1,4):
        var cow=farmland.get_node_or_null("PastureCow%d" % i)
        if cow==null:
            _fail("source cow missing")
            return
        var rig=cow.find_child("Skeleton3D",true,false) as Skeleton3D
        if rig==null or rig.get_bone_count()!=33:
            _fail("cow original bone mapping invalid")
            return
    print("HUB_STREAM_FARM_MB=",roundi(OS.get_static_memory_usage()/1048576.0))
    player.position=Vector3.ZERO
    hub._stream_distant_hub()
    await _frames(2)
    hub._stream_distant_hub()
    await _frames(2)
    if hub.get_node_or_null("CattleFarmland")!=null or hub.get_node_or_null("BlacksmithWorkshop")!=null or hub.get_node_or_null("MerchantHouse")!=null:
        _fail("distant groups leaked after return")
        return
    print("HUB_STREAM_PASS initial_mb=",initial_mb," final_mb=",roundi(OS.get_static_memory_usage()/1048576.0)," near center assets and source rigs retained")
    quit(0)
