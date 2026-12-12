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
    # Weapon type belongs to the origin (origin_weapons.gd): the Shifter is bare-handed.
    if s.compatible("mindcrystal_staff","Main Hand"):_fail("the Shifter must not hold the Gnome's staff");return
    if s.set_slot("Main Hand","mindcrystal_staff"):_fail("a refused weapon was equipped");return
    inv.set_active_character("unknown_gnome","Wizard","Gnome","Forest Gnome")
    var back=inv.new()
    if back.equipped_id("Main Hand")!="mindcrystal_staff":_fail("the Gnome lost the staff");return
    print("HUB_EQUIPMENT_TRANSFER_PASS owner=",back.wearers("mindcrystal_staff"))
    quit(0)
