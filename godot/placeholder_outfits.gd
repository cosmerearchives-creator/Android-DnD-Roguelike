extends RefCounted
## Low-poly rigid outfit previews attached to the user's original skeleton.
## Do not create, remap, omit or modify any skeleton bone, mesh skin or texture.
const LEATHER=preload("res://placeholder_leather_armor.gd")
const ROOT_PREFIX:="TestOutfit_"
const OPTIONS=["chain_shirt","chain_mail","robe_of_wisdom"]

static func material(color:String,metal:float=0.0)->StandardMaterial3D:
    var m:=StandardMaterial3D.new()
    m.albedo_color=Color(color)
    m.metallic=metal
    m.roughness=0.75 if metal>0.0 else 0.95
    m.cull_mode=BaseMaterial3D.CULL_DISABLED
    return m

static func _piece(skeleton:Skeleton3D,preset:String,bone_name:String,label:String,
        at:Vector3,dimensions:Vector3,finish:Material,rounded:bool=false)->void:
    var bone_index:int=LEATHER._bone(skeleton,bone_name)
    assert(bone_index>=0,"Missing original supplied bone "+bone_name)
    var bind:=BoneAttachment3D.new()
    bind.name=ROOT_PREFIX+preset+"_"+label
    skeleton.add_child(bind)
    bind.bone_idx=bone_index
    var source_mesh:Mesh
    if rounded:
        var cylinder:=CylinderMesh.new()
        cylinder.top_radius=dimensions.x
        cylinder.bottom_radius=dimensions.z
        cylinder.height=dimensions.y
        cylinder.radial_segments=8
        source_mesh=cylinder
    else:
        var box:=BoxMesh.new()
        box.size=dimensions
        source_mesh=box
    var visual:=MeshInstance3D.new()
    visual.name=label
    visual.mesh=source_mesh
    visual.material_override=finish
    visual.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    bind.add_child(visual)
    visual.transform=skeleton.get_bone_global_rest(bone_index).affine_inverse()*Transform3D(Basis.IDENTITY,at)

static func _build(skeleton:Skeleton3D,preset:String,female:bool)->void:
    var width:float=0.49 if female else 0.58
    var base:Material
    var trim:Material
    var secondary:Material
    if preset=="chain_shirt":
        base=material("#636a71",0.60)
        trim=material("#29353b",0.20)
        secondary=material("#a2aab0",0.75)
    elif preset=="chain_mail":
        base=material("#566475",0.80)
        trim=material("#a5b4bb",0.65)
        secondary=material("#252e3c",0.20)
    else:
        base=material("#4e435a")
        trim=material("#b5a17f")
        secondary=material("#756585")
    var is_robe:bool=preset=="robe_of_wisdom"
    var heavy:bool=preset=="chain_mail"
    var torso_radius:float=0.31 if female else 0.35
    _piece(skeleton,preset,"mixamorig_Spine1","Torso",
        Vector3(0,1.205,0.075),
        Vector3(torso_radius+(-0.03 if is_robe else 0.035 if heavy else 0.0),0.50,0.30 if female else 0.34),
        base,true)
    _piece(skeleton,preset,"mixamorig_Spine2","NeckTrim",
        Vector3(0,1.47,0.085),
        Vector3(0.20,0.065,0.22),trim,true)
    _piece(skeleton,preset,"mixamorig_Hips","Waist",
        Vector3(0,1.005,0.055),
        Vector3(0.32 if female else 0.37,0.10,0.32 if female else 0.37),trim,true)
    for side in [-1,1]:
        var limb:String="Left" if side>0 else "Right"
        _piece(skeleton,preset,"mixamorig_"+limb+"Arm",limb+"Shoulder",
            Vector3(side*width*0.62,1.35,0.067),
            Vector3(0.195 if heavy else 0.13,0.14 if heavy else 0.11,0.25),
            trim if heavy else secondary)
        _piece(skeleton,preset,"mixamorig_"+limb+"ForeArm",limb+"Cuff",
            Vector3(side*width*0.75,1.11,0.045),
            Vector3(0.086 if heavy else 0.070,0.15,0.086 if heavy else 0.070),
            trim,true)
    if is_robe:
        # Attached to authored hip bone. Deliberately simple split rigid skirt,
        # not a skinned cloth mesh or improvised animation.
        for side in [-1,1]:
            _piece(skeleton,preset,"mixamorig_Hips","Skirt%d" % side,
                Vector3(side*0.16,0.73,0.075),
                Vector3(0.235,0.54,0.27),base,true)
        _piece(skeleton,preset,"mixamorig_Spine2","RobeSash",
            Vector3(0,1.355,0.407),
            Vector3(width*0.82,0.046,0.035),trim)
    elif heavy:
        for side in [-1,1]:
            var label:String="Left" if side>0 else "Right"
            _piece(skeleton,preset,"mixamorig_Hips",label+"Fauld",
                Vector3(side*0.18,0.86,0.078),
                Vector3(0.24,0.23,0.30),secondary,true)
        _piece(skeleton,preset,"mixamorig_Spine1","BreastPlate",
            Vector3(0,1.275,0.40),
            Vector3(width*0.78,0.16,0.046),trim)
    else:
        _piece(skeleton,preset,"mixamorig_Spine1","ChainOverlay",
            Vector3(0,1.275,0.39),
            Vector3(width*0.71,0.18,0.036),secondary)
    # Total meshes: medium 8, heavy 10, robe 10.

static func apply(model:Node3D,item_id:String)->bool:
    var skeleton:Skeleton3D=LEATHER._skeleton(model)
    if skeleton!=null:
        for node in skeleton.get_children():
            if node is BoneAttachment3D and node.name.begins_with(ROOT_PREFIX):
                node.visible=item_id in OPTIONS and node.name.begins_with(ROOT_PREFIX+item_id+"_")
    if item_id not in OPTIONS:return true
    var check:Dictionary=LEATHER.validate_skeleton(model)
    if not bool(check.get("ok",false)):
        push_error("STOP: incompatible original supplied skeleton for outfit "+item_id+": "+str(check.get("reason","")))
        return false
    skeleton=check["skeleton"]
    for node in skeleton.get_children():
        if node is BoneAttachment3D and node.name.begins_with(ROOT_PREFIX+item_id+"_"):return true
    var female:bool=str(model.scene_file_path).get_file().begins_with("female")
    _build(skeleton,item_id,female)
    return true
