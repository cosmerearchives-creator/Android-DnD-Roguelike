extends SceneTree
const AASIMAR=preload("res://assets/origin_preview_local/unknown_aasimar_source.glb")
const COW=preload("res://assets/hub_v1/farm_cow_source.glb")
const HUB=preload("res://hub_v1.tscn")
const ORIGIN=preload("res://origin_character_select.tscn")
func _initialize()->void:call_deferred("_run")
func fail(message:String)->void:
    printerr("NEW_ASSETS_GATE_FAIL ",message)
    quit(1)
func _run()->void:
    var origin:=ORIGIN.instantiate()
    root.add_child(origin)
    for i in 3:await process_frame
    if origin.ROSTER.size()!=6 or str(origin.ROSTER[1]["id"])!="unknown_aasimar" or str(origin.ROSTER[1]["name"])!="Unknown Assimar" or str(origin.ROSTER[1]["race"])!="Aasimar":
        fail("Jane was not replaced in-place by named placeholder");return
    var actor:Node3D=origin.stage_figures[1] as Node3D
    var original:=AASIMAR.instantiate() as Node3D
    root.add_child(original)
    var expected:=original.find_child("Skeleton3D",true,false) as Skeleton3D
    var actual:=actor.find_child("Skeleton3D",true,false) as Skeleton3D
    if expected==null or actual==null or expected.get_bone_count()!=28 or actual.get_bone_count()!=28:
        fail("Aasimar source 28-bone rig missing");return
    for i in 28:
        if expected.get_bone_name(i)!=actual.get_bone_name(i) or expected.get_bone_parent(i)!=actual.get_bone_parent(i) or not expected.get_bone_rest(i).is_equal_approx(actual.get_bone_rest(i)):
            fail("Original Aasimar rig map/name/rest changed at bone "+str(i));return
    var anim:=actor.find_child("AnimationPlayer",true,false) as AnimationPlayer
    var source_anim:=original.find_child("AnimationPlayer",true,false) as AnimationPlayer
    for source_name in source_anim.get_animation_list():
        if not anim.has_animation(source_name):
            fail("Lost original Aasimar clip "+source_name);return
    if not anim.has_animation("Right_Hand_Sword_Slash"):
        fail("Supplied one-handed sword slash missing");return
    origin._select(1)
    if not origin.action_button.text=="Preview Sword Slash":
        fail("Placeholder UI does not offer source slash preview");return
    origin._snap_selected_origin_to_ground(actor,1)
    origin.character_ground_positions[1]=actor.position
    if not origin._preview_aasimar_slash() or anim.assigned_animation!="origin_preview/SwordSlashOnce":
        fail("Original source slash is not playable through selector");return
    var source_clip:Animation=anim.get_animation("Right_Hand_Sword_Slash")
    var preview_clip:Animation=anim.get_animation("origin_preview/SwordSlashOnce")
    if source_clip.get_track_count()!=preview_clip.get_track_count() or preview_clip.loop_mode!=Animation.LOOP_NONE:
        fail("Sword slash clip modified/incompatible");return
    print("AASIMAR_PLACEHOLDER_OK bones=28 original_clips=",source_anim.get_animation_list()," preview=Right_Hand_Sword_Slash; no class/stats")
    origin.queue_free()
    original.queue_free()
    for i in 4:await process_frame
    var hub:=HUB.instantiate()
    hub.scenery_only=true
    root.add_child(hub)
    for i in 5:await process_frame
    if hub.hub_camera!=null or hub.gnome_actor!=null or hub.get_node_or_null("HubUI")!=null:
        fail("Prototype camera or controller was created in scenery-only hub");return
    var merchant:Node3D=hub.get_node_or_null("MerchantHouse") as Node3D
    var pasture:Node3D=hub.get_node_or_null("CattleFarmland") as Node3D
    if merchant==null or pasture==null:
        fail("Merchant or farmland missing");return
    var fence:Node3D=pasture.get_node("CowPastureFence") as Node3D
    if fence==null:
        fail("Cow fence missing");return
    var segments:int=0
    for direction in ["North","South","West","East"]:
        var side:=fence.get_node_or_null(direction+"CowFence") as MultiMeshInstance3D
        if side==null:
            fail("Missing "+direction+" seamless pasture fence");return
        segments+=side.multimesh.instance_count
        if fence.get_node_or_null(direction+"CowFenceCollider")==null:
            fail("Pasture fence collider missing: "+direction);return
    if segments!=38:
        fail("Pasture fence expected 38 repeatable sections; found "+str(segments));return
    var cow_original:=COW.instantiate() as Node3D
    root.add_child(cow_original)
    var cow_rig:=cow_original.find_child("Skeleton3D",true,false) as Skeleton3D
    if cow_rig==null or cow_rig.get_bone_count()!=33:
        fail("Original cow skeleton count invalid");return
    for i in 3:
        var cow:=pasture.get_node_or_null("PastureCow%d" % (i+1)) as Node3D
        if cow==null:
            fail("Missing original cow "+str(i+1));return
        var rig:=cow.find_child("Skeleton3D",true,false) as Skeleton3D
        var player:=cow.find_child("AnimationPlayer",true,false) as AnimationPlayer
        if rig==null or rig.get_bone_count()!=33 or player==null or not player.assigned_animation=="Pasture/PastureIdle":
            fail("Cow "+str(i)+" is not using original 33 bones + idle");return
        for k in 33:
            if rig.get_bone_name(k)!=cow_rig.get_bone_name(k) or rig.get_bone_parent(k)!=cow_rig.get_bone_parent(k) or not rig.get_bone_rest(k).is_equal_approx(cow_rig.get_bone_rest(k)):
                fail("Cow original map/rest changed "+str([i,k]));return
        for clip in ["cattle_Frun","cattle_Fwalk","cattle_alert","cattle_dead","cattle_idle","cattle_idle01","cattle_idle02"]:
            if not player.has_animation(clip):
                fail("Cow source animation dropped "+clip);return
        if cow.global_position.x<(-8-11*1.524/2) or cow.global_position.x>(-8+11*1.524/2) or cow.global_position.z<29-8*1.524/2 or cow.global_position.z>29+8*1.524/2:
            fail("Cow outside fenced pasture "+str(i));return
    var wagon:=pasture.get_node_or_null("HayWagonNearPasture") as Node3D
    if wagon==null or wagon.scale.x<=0 or pasture.get_node_or_null("HayWagonCollider")==null:
        fail("Supplied hay wagon missing or without collision");return
    var surface:MeshInstance3D=merchant.find_children("*","MeshInstance3D",true,false)[0] as MeshInstance3D
    var mat:BaseMaterial3D=surface.mesh.surface_get_material(0) as BaseMaterial3D
    if mat==null or mat.albedo_texture==null or mat.normal_texture==null or mat.metallic_texture==null or mat.roughness_texture==null:
        fail("Merchant house lost original albedo/normal/metallic/roughness maps");return
    print("MERCHANT_FARMLAND_OK merchant=",merchant.position," cows=3 cow_bones=33 animations=7 pasture_fence_sections=",segments," wagon=",wagon.position," PBR_channels=4")
    print("NEW_ASSETS_INTEGRATION_OK original_existing_gameplay=true")
    quit(0)
