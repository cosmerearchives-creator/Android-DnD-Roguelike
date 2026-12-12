extends SceneTree
const SIGNATURE=preload("res://origin_signature_equipment.gd")
const INVENTORY=preload("res://inventory_data.gd")
const STATS=preload("res://weapon_stats.gd")
const ROSTER=preload("res://hub_party_roster.gd")
func _initialize()->void:call_deferred("_run")
func _fail(message:String)->void:
    printerr("FINAL_CHARACTER_EQUIPMENT_FAIL "+message)
    quit(1)
func _run()->void:
    INVENTORY.test_room_mode=false
    var passed:int=0
    for row in ROSTER.ENTRIES:
        var id:String=str(row.id)
        INVENTORY.set_active_character(id,str(row["class"]),str(row["race"]),str(row["subrace"]))
        var inventory=INVENTORY.new()
        if id in SIGNATURE.ASSIGNMENTS:
            var original:PackedScene=load(str(row.asset)) as PackedScene
            if original==null:_fail("missing original "+id);return
            var actor=original.instantiate() as Node3D
            if actor==null:_fail("invalid actor "+id);return
            var rig=actor.find_child("Skeleton3D",true,false) as Skeleton3D
            if rig==null or rig.get_bone_count()!=int({"unknown_sea_elf_archer":65,"unknown_sea_elf":35,"unknown_tiefling":56}.get(id,52 if actor.has_meta("holds_sword") else 28)):_fail("original skeleton mismatch "+id);return
            if actor.has_meta("holds_gear"):
                # Replacement Tiefling Cleric: mace and shield are in her model, nothing is mounted.
                for slot in SIGNATURE.ASSIGNMENTS[id]:
                    if not SIGNATURE.attach(actor,id,str(slot),str(SIGNATURE.ASSIGNMENTS[id][slot])) or actor.find_child("OriginSignature"+str(slot).replace(" ",""),true,false)!=null:_fail("second weapon mounted "+id+":"+str(slot));return
                passed+=1
                actor.free()
                continue
            if actor.has_meta("holds_sword"):
                # Custom Aasimar Paladin: the sword is in her model, nothing is mounted.
                if not SIGNATURE.attach(actor,id,"Main Hand",str(SIGNATURE.ASSIGNMENTS[id]["Main Hand"])) or actor.find_child("OriginSignatureMainHand",true,false)!=null:_fail("second sword mounted "+id);return
                passed+=1
                actor.free()
                continue
            for slot in SIGNATURE.ASSIGNMENTS[id]:
                var weapon_id:String=str(SIGNATURE.ASSIGNMENTS[id][slot])
                if inventory.equipped_id(str(slot))!=weapon_id:_fail("wrong assigned item "+id+":"+str(slot));return
                if not inventory.compatible(weapon_id,str(slot)):_fail("incompatible "+id+":"+weapon_id);return
                if not SIGNATURE.attach(actor,id,str(slot),weapon_id):_fail("attach "+id+":"+weapon_id);return
                var scene=load(str(SIGNATURE.PATHS[weapon_id])) as PackedScene
                var prop=scene.instantiate() as Node3D
                var mesh=prop.find_child("*",true,false)
                if prop==null or mesh==null:_fail("prop scene "+weapon_id);return
                prop.free()
                var bone=actor.find_child("OriginSignature"+str(slot).replace(" ",""),true,false) as BoneAttachment3D
                if bone==null or bone.get_child_count()!=1:_fail("attachment absent "+weapon_id);return
                if str(slot)=="Main Hand":
                    var rules:Dictionary=STATS.data(weapon_id)
                    if rules.is_empty():_fail("missing weapon rules "+weapon_id);return
                    passed+=1
            actor.free()
    if STATS.data("voidreaver_greatsword").get("damage_dice",0)!=2 or STATS.data("voidreaver_greatsword").get("damage_sides",0)!=6:_fail("greatsword dice");return
    if STATS.ammunition_for("azuremoon_bow")!="arrow":_fail("bow ammo");return
    if STATS.ammunition_for("azure_starforged_cannon")!="crossbow_bolt":_fail("cannon ammo");return
    INVENTORY.set_active_character("unknown_tiefling","Cleric","Tiefling","Asmodeus Tiefling")
    var cleric=INVENTORY.new()
    if cleric.equipped_id("Off Hand")!="sunforged_aegis":_fail("shield ownership");return
    if cleric.count_of("arrow")<1 or cleric.count_of("crossbow_bolt")<1:_fail("missing ammunition");return
    if not cleric.compatible("sunforged_aegis","Off Hand"):_fail("shield proficiency");return
    print("FINAL_CHARACTER_EQUIPMENT_PASS mounted=",passed," shield=",cleric.equipped_id("Off Hand"))
    quit(0)
