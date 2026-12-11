extends SceneTree
func _initialize()->void:call_deferred("_run")
func _fail(reason:String)->void:
    printerr("HUB_PARTY_FAIL ",reason)
    quit(1)
func _run()->void:
    if change_scene_to_file("res://world_hub.tscn")!=OK:
        _fail("World hub scene could not initialize")
        return
    for i in 28:await process_frame
    var world:Node=current_scene
    if world==null or not world.hub_mode or world.hub_party_controller==null:
        _fail("Hub party controller did not initialize")
        return
    var roster=load("res://hub_party_roster.gd")
    var bank=load("res://hub_essence_bank.gd")
    var gear=load("res://inventory_data.gd")
    if roster.ids().size()!=6:_fail("Expected six playable characters");return
    var before:Dictionary=bank.read()
    bank.grant_starters()
    var after:Dictionary=bank.read()
    if before.get("essence_cp",0)!=after.get("essence_cp",0):
        _fail("Duplicated Essence on second grant")
        return
    var item=gear.new()
    if item.count_of("mindcrystal_staff")!=1:_fail("One starting staff missing");return
    if item.count_of("common_clothes")>0:_fail("Common Clothes remained");return
    print("HUB_PARTY_BANK_PASS essence=",bank.amount()," grants=",before.get("starting_grants",{}).size())
    var target_id="unknown_gnome" if world.hub_party_controller.active_id!="unknown_gnome" else "unknown_shifter"
    var target:Dictionary=roster.entry(target_id)
    world.player.global_position=load("res://hub_layout.gd").hero(target_id).origin+Vector3(0,0,1.5)
    for i in 10:
        world.hub_party_controller._update_mobile_streaming()
        await process_frame
        if world.hub_party_controller.companions.has(target_id):break
    if not world.hub_party_controller.companions.has(target_id):
        _fail("Target companion not spawned")
        return
    if not world.hub_party_controller.switch_to(target_id):
        _fail("Nearby character switching was rejected")
        return
    if world.hub_party_controller.active_id!=target_id or str(world.player_character.get("origin_id",""))!=target_id:
        _fail("Controller and character record disagree")
        return
    if world.hud==null or world.camera==null:_fail("Camera or HUD missing after switch");return
    print("HUB_PARTY_SWITCH_PASS new=",target_id," hp=",world.player_hp," class=",world._hero_class)
    quit(0)
