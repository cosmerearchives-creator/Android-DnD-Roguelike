extends SceneTree
func _initialize()->void:call_deferred("_run")
func _fail(reason:String)->void:
    printerr("HUB_EQUIPMENT_FAIL ",reason)
    quit(1)
func _run()->void:
    var inv=preload("res://inventory_data.gd")
    inv.test_room_mode=false
    inv.set_active_character("unknown_gnome","Wizard","Gnome","Forest Gnome")
    var g=inv.new()
    if g.count_of("mindcrystal_staff")!=1:_fail("missing original staff");return
    if g.count_of("common_clothes")>0:_fail("common clothes not removed");return
    if g.count_of("chain_mail")>0:_fail("starting armor not converted");return
    if not g.compatible("mindcrystal_staff","Main Hand"):_fail("gnome cannot equip staff");return
    if not g.set_slot("Main Hand","mindcrystal_staff"):_fail("gnome staff equip failed");return
    inv.set_active_character("unknown_shifter","Monk","Shifter","Longtooth")
    var s=inv.new()
    if not s.compatible("mindcrystal_staff","Main Hand"):_fail("monk should be staff proficient");return
    if not s.set_slot("Main Hand","mindcrystal_staff"):_fail("staff ownership transfer failed");return
    if not s.wearers("mindcrystal_staff").has("unknown_shifter"):_fail("new wearer not recorded");return
    inv.set_active_character("unknown_gnome","Wizard","Gnome","Forest Gnome")
    var back=inv.new()
    if back.equipped_id("Main Hand")!="":_fail("original wearer not unequipped");return
    print("HUB_EQUIPMENT_TRANSFER_PASS owner=",s.wearers("mindcrystal_staff"))
    quit(0)
