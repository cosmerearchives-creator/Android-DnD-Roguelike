extends RefCounted
## Existing user-provided Mindcrystal Staff: original glTF geometry and texture.
## The visual grants no magic bonuses. Rules use standard 2014 quarterstaff dice.
const FITS=preload("res://weapon_fit_profiles.gd")
const FIT_KEY="unknown_gnome_mindcrystal_staff"
const ID:String="mindcrystal_staff"
const GNOME_ID:String="unknown_gnome"
const GNOME_MODEL:String="res://assets/gnome_staff/gnome_playable.scn"
## Present only on rigs that have the staff built into the skeleton.
const BUILT_IN_STAFF:="gnome_staff"
const SHIFTER_MODEL:String="res://assets/origin_preview_local/unknown_shifter_source.glb"
const STAFF_PATH="res://assets/hub_v1/staff.glb"
const ATTACHMENT_NAME:String="GnomeMindcrystalStaffGrip"
const MESH_NAME:String="MindcrystalStaffEquipped"
static func asset_for_origin(origin:String)->String:
    if origin==GNOME_ID:return GNOME_MODEL
    if origin=="unknown_shifter":return "res://assets/shifter_v2/shifter_v2_playable.scn"
    match origin:
        "unknown_tiefling":return "res://assets/tiefling_cleric/tiefling_cleric_playable.scn"
        "unknown_aasimar":return "res://assets/aasimar_paladin/aasimar_paladin_playable.scn"
        "unknown_sea_elf_archer":return "res://assets/sea_elf_rogue/sea_elf_rogue_playable.scn"
        "unknown_sea_elf":return "res://assets/sea_elf_artificer/sea_elf_artificer_playable.scn"
    return ""
static func attach(model:Node3D,equipped:bool)->bool:
    if model==null:return false
    var rig:=model.find_child("Skeleton3D",true,false) as Skeleton3D
    var built_in:int=rig.find_bone(BUILT_IN_STAFF) if rig!=null else -1
    if built_in>=0:
        # Unequipping shrinks the staff bones away to nothing.
        rig.set_bone_pose_scale(built_in,Vector3.ONE if equipped else Vector3.ONE*0.001)
        return true
    if rig==null or rig.get_bone_count() not in [28,58] or rig.find_bone("mixamorig_RightHand")<0:
        push_error("GNOME_STAFF_ASSET_GATE: source 28-bone rig or right hand missing")
        return false
    var grip:=rig.get_node_or_null(ATTACHMENT_NAME) as BoneAttachment3D
    if grip==null:
        grip=BoneAttachment3D.new()
        grip.name=ATTACHMENT_NAME
        grip.bone_name="mixamorig_RightHand"
        rig.add_child(grip)
        var staff:Node3D=(load(STAFF_PATH) as PackedScene).instantiate() as Node3D
        if staff==null:return false
        staff.name=MESH_NAME
        grip.add_child(staff)
        # The supplied staff is authored lengthwise along its local Y axis,
        # but the Mixamo right-hand bone faces downward/sideways at rest.
        # Cancel the ORIGINAL bone rest orientation in model-space, so the
        # staff stands upright while still moving with that hand in animation.
        var bone_id:int=rig.find_bone("mixamorig_RightHand")
        var model_basis:Basis=model.global_transform.basis.orthonormalized()
        var rig_basis:Basis=rig.global_transform.basis.orthonormalized()
        var original_pose:Basis=rig.get_bone_global_pose(bone_id).basis.orthonormalized()
        var bone_to_model:Basis=model_basis.inverse()*rig_basis*original_pose
        var correction:Basis=bone_to_model.inverse()
        # The original staff mesh itself has a 29.3-degree shaft tilt
        # (verified from all 2499 original vertices, not a guessed rotation).
        # Correct that slant while retaining the original mesh and textures.
        staff.basis=correction*Basis(Vector3.BACK,deg_to_rad(29.3))
        staff.scale=Vector3.ONE*0.80
        # One-hand grip about a third of the way up the staff. Unlike an
        # arbitrary hand-space offset, this stays consistent for the scaled
        # inventory portrait and for live world animation.
        staff.position=correction*Vector3(0,0.15,0)
        staff.set_meta("original_fit",staff.transform)
        var fits:Dictionary={"Right":staff.transform}
        var left_id:=rig.find_bone("mixamorig_LeftHand")
        if left_id>=0:
            var left_pose:=rig.get_bone_global_rest(left_id).basis.orthonormalized()
            var left_correction:Basis=(model_basis.inverse()*rig_basis*left_pose).inverse()
            fits["Left"]=Transform3D((left_correction*Basis(Vector3.BACK,deg_to_rad(29.3))).scaled(Vector3.ONE*0.8),left_correction*Vector3(0,0.15,0))
        staff.set_meta("original_fits",fits)
        if rig.get_bone_count()==58:
            var fingers:=preload("res://gnome_hand_grip.gd").new()
            fingers.name="FingerGrip"
            rig.add_child(fingers)
        var animator:=model.find_child("AnimationPlayer",true,false) as AnimationPlayer
        if animator:
            animator.animation_started.connect(func(clip:StringName):apply_fit(model,str(clip)))
    grip.visible=equipped
    var player:=model.find_child("AnimationPlayer",true,false) as AnimationPlayer
    apply_fit(model,str(player.assigned_animation) if player else "")
    return true


static func apply_fit(model:Node3D,clip:String,override:Dictionary={})->void:
    var staff:=model.find_child(MESH_NAME,true,false) as Node3D
    if staff==null or not staff.has_meta("original_fit"):return
    var fit:Dictionary=FITS.effective(FIT_KEY,0,"Main Hand",clip) if override.is_empty() else override
    var hand:String=str(fit.get("attachment_hand","Right"))
    if hand not in ["Left","Right"]:hand="Right"
    var grip:=staff.get_parent() as BoneAttachment3D
    grip.bone_name="mixamorig_"+hand+"Hand"
    var base:Transform3D=staff.get_meta("original_fits",{}).get(hand,staff.get_meta("original_fit"))
    var fingers:=grip.get_parent().get_node_or_null("FingerGrip")
    if fingers:
        fingers.configure(fit.get("finger_grips",{}),grip.visible)
    var rotation:Vector3=fit["rotation"]*PI/180.0
    staff.transform=base*Transform3D(Basis.from_euler(rotation).scaled(Vector3.ONE*float(fit["scale"])),fit["position"])
