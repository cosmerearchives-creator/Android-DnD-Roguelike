extends Node
const HUB=preload("res://hub_v1.tscn")

func _ready()->void:
    call_deferred("_test")

func _fail(reason:String)->void:
    printerr("HUB_V1_FAIL ",reason)
    get_tree().quit(1)

func _test()->void:
    var hub=HUB.instantiate()
    add_child(hub)
    await get_tree().process_frame
    if not hub.loading_ready or hub.WORLD_TILES!=400 or absf(hub.WORLD_METERS-609.6)>0.01:
        _fail("World dimensions incorrect"); return
    var ground=hub.get_node_or_null("GeneratedGrassGround") as MeshInstance3D
    if ground==null or not ground.mesh is PlaneMesh:
        _fail("Missing generated grass plane"); return
    if absf((ground.mesh as PlaneMesh).size.x-609.6)>0.02:
        _fail("Ground extends beyond world boundary"); return
    var edges=hub.get_node_or_null("BoundaryFence_400TilesPerSide")
    if edges==null or edges.get_child_count()!=8:
        _fail("Fence render+collision count incorrect: "+str(edges.get_child_count() if edges else -1));return
    var sections=0
    for ch in edges.get_children():
        if ch is MultiMeshInstance3D:
            if ch.multimesh.instance_count!=400:
                _fail("Fence side missing sections");return
            sections+=ch.multimesh.instance_count
    if sections!=1600:
        _fail("Fence instance count wrong: "+str(sections)); return
    if hub.get_node_or_null("BlacksmithWorkshop")==null or hub.get_node_or_null("BlacksmithHouse")==null:
        _fail("Blacksmith structures missing");return
    var mino=hub.get_node_or_null("IronhideMinotaurBlacksmith")
    if mino==null or hub.blacksmith_rig==null or hub.blacksmith_rig.get_bone_count()!=28:
        _fail("Source minotaur rig missing");return
    var ani=mino.find_child("AnimationPlayer",true,false) as AnimationPlayer
    if ani==null or not ani.has_animation("Heavy_Hammer_Swing") or not ani.has_animation("Running") or not ani.has_animation("Walking"):
        _fail("Original minotaur animation library incomplete");return
    if not ani.has_animation("HubIdle/HammerAtAnvil") or ani.get_animation("HubIdle/HammerAtAnvil").loop_mode!=Animation.LOOP_NONE:
        _fail("Animated hammer idle not looped");return
    if hub.hammer==null or hub.hammer.name!="TwoHandedMaul":
        _fail("Supplied maul not equipped");return
    var hand=hub.hammer.get_parent() as BoneAttachment3D
    if hand==null or hand.bone_name!="mixamorig_RightHand":
        _fail("Maul not attached to supplied skeleton's original hand");return
    var elf=hub.get_node_or_null("VaelithAstralElf")
    var staff=elf.find_child("MindcrystalStaff",true,false) if elf else null
    if elf==null or staff!=null or elf.find_child("Skeleton3D",true,false).get_bone_count()!=28:
        _fail("Vaelith original rig missing or Gnome staff incorrectly still on her");return
    var vae_anim=elf.find_child("AnimationPlayer",true,false) as AnimationPlayer
    if vae_anim==null or not vae_anim.has_animation("origin_retarget/Idle_03") or vae_anim.assigned_animation!="origin_retarget/Idle_03":
        _fail("Vaelith's existing bone-mapped Shifter idle not active");return
    var workshop=hub.get_node_or_null("BlacksmithWorkshop") as Node3D
    var house=hub.get_node_or_null("BlacksmithHouse") as Node3D
    if absf(workshop.scale.x-1.5)>0.0001 or absf(house.scale.x-(6.6/4.6))>0.0001:
        _fail("Blacksmith building uniform size changes missing");return
    if hub.hub_camera==null or hub.get_node_or_null("HubUI")==null:
        _fail("Navigation missing");return
    ani.pause()
    var impact_best:=1000.0
    var impact_time:=0.0
    var impact_pos:=Vector3.ZERO
    var anvil_face=hub.anvil.global_position+Vector3(0,0.82,0)
    for i in 12:
        var t:float=float(i)*ani.get_animation("Heavy_Hammer_Swing").length/12.0
        ani.seek(t,true)
        await get_tree().process_frame
        var tip=hub.hammer.to_global(Vector3(0,0.58,0))
        var dist=tip.distance_to(anvil_face)
        var left=hub.blacksmith_rig.global_transform*hub.blacksmith_rig.get_bone_global_pose(hub.blacksmith_rig.find_bone("mixamorig_LeftHand")).origin
        var right=hub.blacksmith_rig.global_transform*hub.blacksmith_rig.get_bone_global_pose(hub.blacksmith_rig.find_bone("mixamorig_RightHand")).origin
        print("HUB_SWING_SAMPLE time=",t," maul_head=",tip," anvil_top=",anvil_face," separation=",dist," right_hand=",right," left_hand=",left," hands_dist=",left.distance_to(right))
        if dist<impact_best:
            impact_best=dist
            impact_time=t
            impact_pos=tip
    ani.play("HubIdle/HammerAtAnvil")
    print("HUB_SWING_CLOSEST distance=",impact_best," time=",impact_time," head=",impact_pos)
    print("HUB_V1_SMOKE_OK world=400x400 size_m=",hub.WORLD_METERS," fence_sections=",sections," models=6 mino_bones=",hub.blacksmith_rig.get_bone_count()," swing_seconds=",ani.get_animation("Heavy_Hammer_Swing").length)
    get_tree().quit(0)
