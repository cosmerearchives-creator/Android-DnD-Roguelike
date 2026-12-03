extends RefCounted
## Very low-poly rigid Leather Armor preview. Reuses an *existing supplied*
## character Skeleton3D and its entire bone hierarchy, never generates a rig,
## edits imported skin weights or modifies source meshes/textures.
const ROOT_NAME := "LeatherPlaceholderVisual"
const SUPPORTED_BONE_COUNTS := [28,66,82]
const REQUIRED := [
    "mixamorig_Hips","mixamorig_Spine1","mixamorig_Spine2",
    "mixamorig_LeftArm","mixamorig_RightArm",
    "mixamorig_LeftForeArm","mixamorig_RightForeArm"
]

static func _skeleton(node:Node)->Skeleton3D:
    if node is Skeleton3D:return node
    for child in node.get_children():
        var found:Skeleton3D=_skeleton(child)
        if found!=null:return found
    return null

static func _bone(skeleton:Skeleton3D,name:String)->int:
    # Godot import canonicalizes Mixamo ':' to '_' without altering source files.
    var id:int=skeleton.find_bone(name)
    if id<0:id=skeleton.find_bone(name.replace("_",":"))
    return id

static func validate_skeleton(model:Node3D)->Dictionary:
    var skeleton:Skeleton3D=_skeleton(model)
    if skeleton==null:return {"ok":false,"reason":"Supplied Skeleton3D missing"}
    if skeleton.get_bone_count() not in SUPPORTED_BONE_COUNTS:
        return {"ok":false,"reason":"Unsupported supplied skeleton bone count %d" % skeleton.get_bone_count()}
    for name in REQUIRED:
        var index:int=_bone(skeleton,name)
        if index<0:return {"ok":false,"reason":"Missing supplied bone "+name}
        if not skeleton.get_bone_global_rest(index).origin.is_finite():
            return {"ok":false,"reason":"Invalid supplied bone rest "+name}
    if skeleton.get_bone_parent(_bone(skeleton,"mixamorig_Spine1"))<0:
        return {"ok":false,"reason":"Invalid supplied spine hierarchy"}
    return {"ok":true,"skeleton":skeleton,"count":skeleton.get_bone_count()}

static func _leather_color(hex:String)->StandardMaterial3D:
    var mat:=StandardMaterial3D.new()
    mat.albedo_color=Color(hex)
    mat.metallic=0.03
    mat.roughness=0.91
    mat.cull_mode=BaseMaterial3D.CULL_DISABLED
    return mat

static func _piece(skeleton:Skeleton3D,bone_name:String,label:String,
    at:Vector3,dimensions:Vector3,material:Material,rounded:bool=false)->void:
    var index:int=_bone(skeleton,bone_name)
    var attachment:=BoneAttachment3D.new()
    attachment.name=ROOT_NAME+"_"+label
    skeleton.add_child(attachment)
    attachment.bone_idx=index
    var mesh:Mesh
    if rounded:
        var cylinder:=CylinderMesh.new()
        cylinder.top_radius=dimensions.x
        cylinder.bottom_radius=dimensions.z
        cylinder.height=dimensions.y
        cylinder.radial_segments=8
        mesh=cylinder
    else:
        var box:=BoxMesh.new()
        box.size=dimensions
        mesh=box
    var visual:=MeshInstance3D.new()
    visual.name=label
    visual.mesh=mesh
    visual.material_override=material
    visual.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    attachment.add_child(visual)
    # Convert each authored model-space rest position to that bone's local
    # rest frame, so no per-rig skeleton or animation replacement is needed.
    visual.transform=skeleton.get_bone_global_rest(index).affine_inverse() * Transform3D(Basis.IDENTITY,at)

static func apply(model:Node3D,item_id:String)->bool:
    var skeleton:Skeleton3D=_skeleton(model)
    var found:bool=false
    if skeleton!=null:
        for child in skeleton.get_children():
            if child is BoneAttachment3D and child.name.begins_with(ROOT_NAME+"_"):
                child.visible=item_id=="leather_armor"
                found=true
    if item_id!="leather_armor":return true
    var check:Dictionary=validate_skeleton(model)
    if not bool(check.get("ok",false)):
        push_error("STOP: leather preview requires compatible user-supplied skeleton: "+str(check.get("reason","")))
        return false
    if found:return true
    skeleton=check["skeleton"]
    var female:bool=str(model.scene_file_path).get_file().begins_with("female")
    var width:float=0.49 if female else 0.58
    var outer:Material=_leather_color("#66412b")
    var trim:Material=_leather_color("#ae8251")
    _piece(skeleton,"mixamorig_Spine1","LeatherCuirass",
        Vector3(0,1.205,0.07),Vector3(0.31 if female else 0.35,0.48,0.27 if female else 0.31),outer,true)
    _piece(skeleton,"mixamorig_Spine2","LeatherChestStrap",
        Vector3(0,1.36,0.386),Vector3(width*0.81,0.045,0.032),trim)
    _piece(skeleton,"mixamorig_Hips","LeatherBelt",
        Vector3(0,1.01,0.045),Vector3(0.29 if female else 0.34,0.11,0.29 if female else 0.34),trim,true)
    for side in [-1,1]:
        var prefix:String="Left" if side>0 else "Right"
        _piece(skeleton,"mixamorig_"+prefix+"Arm",prefix+"Shoulder",
            Vector3(side*(width*0.61),1.345,0.065),Vector3(0.15,0.10,0.23),outer)
        _piece(skeleton,"mixamorig_"+prefix+"ForeArm",prefix+"Cuff",
            Vector3(side*(width*0.75),1.105,0.04),Vector3(0.073,0.14,0.073),trim,true)
    return true
