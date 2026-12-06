extends RefCounted
## Existing user-provided Mindcrystal Staff: original glTF geometry and texture.
## The visual grants no magic bonuses. Rules use standard 2014 quarterstaff dice.
const ID:String="mindcrystal_staff"
const GNOME_ID:String="unknown_gnome"
const GNOME_MODEL:String="res://assets/origin_preview_local/unknown_gnome_source.glb"
const SHIFTER_MODEL:String="res://assets/origin_preview_local/unknown_shifter_source.glb"
const STAFF=preload("res://assets/hub_v1/staff.glb")
const ATTACHMENT_NAME:String="GnomeMindcrystalStaffGrip"
const MESH_NAME:String="MindcrystalStaffEquipped"
static func asset_for_origin(origin:String)->String:
    if origin==GNOME_ID:return GNOME_MODEL
    if origin=="unknown_shifter":return SHIFTER_MODEL
    return ""
static func attach(model:Node3D,equipped:bool)->bool:
    if model==null:return false
    var rig:=model.find_child("Skeleton3D",true,false) as Skeleton3D
    if rig==null or rig.get_bone_count()!=28 or rig.find_bone("mixamorig_RightHand")<0:
        push_error("GNOME_STAFF_ASSET_GATE: source 28-bone rig or right hand missing")
        return false
    var grip:=rig.get_node_or_null(ATTACHMENT_NAME) as BoneAttachment3D
    if grip==null:
        grip=BoneAttachment3D.new()
        grip.name=ATTACHMENT_NAME
        grip.bone_name="mixamorig_RightHand"
        rig.add_child(grip)
        var staff:=STAFF.instantiate() as Node3D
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
    grip.visible=equipped
    return true
