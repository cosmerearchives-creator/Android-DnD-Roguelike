extends SceneTree
# Retained legacy filename: the current test covers the still-active merchant
# house and confirms the former cattle farm is completely absent. The Aasimar
# character/weapon is exercised by final_character_weapon_smoke_cli.gd.
const HUB=preload("res://hub_v1.tscn")

func _initialize()->void:
    call_deferred("_run")

func _fail(message:String)->void:
    printerr("MERCHANT_NO_FARM_FAIL "+message)
    quit(1)

func _run()->void:
    var hub:Node3D=HUB.instantiate()
    hub.scenery_only=true
    root.add_child(hub)
    for i in 5:await process_frame
    if not hub.loading_ready:
        _fail("hub prototype did not complete");return
    var merchant:Node3D=hub.get_node_or_null("MerchantHouse")
    if merchant==null:
        _fail("merchant house missing");return
    for removed in ["CattleFarmland","CattlePastureApproach","CowPastureFence",
                    "PastureCow1","PastureCow2","PastureCow3",
                    "HayWagonNearPasture","HayWagonCollider"]:
        if hub.find_child(removed,true,false)!=null:
            _fail("removed farm element still appears: "+removed);return
    var meshes:=merchant.find_children("*","MeshInstance3D",true,false)
    if meshes.is_empty():
        _fail("merchant house geometry missing");return
    var surface:=meshes[0] as MeshInstance3D
    var mat:BaseMaterial3D=surface.mesh.surface_get_material(0) as BaseMaterial3D
    if mat==null or mat.albedo_texture==null or mat.normal_texture==null or mat.metallic_texture==null or mat.roughness_texture==null:
        _fail("merchant lost original albedo/normal/metallic/roughness maps");return
    print("MERCHANT_NO_FARM_OK merchant=",merchant.position,
          " PBR_channels=4 farm_nodes=0")
    quit(0)
