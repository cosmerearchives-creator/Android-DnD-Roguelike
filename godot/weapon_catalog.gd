extends RefCounted
## Exact unmodified source GLB variants; 2014 weapon families from supplied Sheet1.
## GLB meshes/materials are loaded only for the selected equipped weapon.
const SHARED=preload("res://humanoid_shared_animations.gd")
const FIT=preload("res://weapon_fit_profiles.gd")
const GRIP=preload("res://weapon_hand_grip.gd")
const RETARGET=preload("res://weapon_animation_retarget.gd")
const STATS=preload("res://weapon_stats.gd")
const ANIMATION_SOURCE="res://assets/weapon_animations/animation_package.glb"
const FIT_OFFSET_NAME="WeaponFitOffset"
const ATTACHMENT_NAME="EquippedWeapon"
const ANIMATION_LIBRARY_NAME="Weapon"
const ATTACK_CLIPS={
    "one_handed_slash":"Weapon/Right_Hand_Sword_Slash",
    "one_handed_thrust":"Weapon/Dagger_Stab",
    "one_handed_blunt":"Weapon/Left_Slash",
    "signature_cannon":"Weapon/Crossbow",
    "two_handed_slash":"Weapon/Heavy_Hammer_Swing",
    "two_handed_blunt":"Weapon/Heavy_Hammer_Swing",
    "polearm_thrust":"Weapon/spear_stab",
    "polearm_sweep":"Weapon/Left_Slash",
    "bow":"Weapon/Archery_Shot",
    "crossbow_two":"Weapon/Crossbow",
    "crossbow_one":"Weapon/hand_crossbow",
    "flexible":"Weapon/Left_Slash",
    "thrown":"Pending_Attack_Throw_01_Heavy",
    "specialized":"Pending_Attack_Throw_01_Heavy",
}
static var _manifest:Dictionary={}
static var _clip_cache:AnimationLibrary
static var _quad_clip_cache: Dictionary = {}

static func catalog()->Dictionary:
    if _manifest.is_empty():
        var text:=FileAccess.get_file_as_string("res://weapon_manifest.json")
        var decoded:Variant=JSON.parse_string(text)
        if decoded is Dictionary:_manifest=decoded
    return _manifest.get("items",{})

static func variants(item_id:String)->Array:
    var rows:Variant=catalog().get(item_id,[])
    return rows if rows is Array else []

static func variant(item_id:String,index:int=0)->Dictionary:
    var entries:=variants(item_id)
    return entries[wrapi(index,0,entries.size())] as Dictionary if not entries.is_empty() else {}

static func family(item_id:String)->String:
    return str(variant(item_id).get("family",""))

static func attack_clip(item_id:String)->String:
    return str(ATTACK_CLIPS.get(family(item_id),""))

static func idle_clip(item_id:String)->String:
    return "Weapon/Idle_5" if not variants(item_id).is_empty() else "Idle"

static func _rig_compatible(source:Skeleton3D,target:Skeleton3D)->bool:
    if source==null or target==null or source.get_bone_count()!=target.get_bone_count():
        return false
    for i in range(source.get_bone_count()):
        if source.get_bone_name(i)!=target.get_bone_name(i):
            return false
        if source.get_bone_parent(i)!=target.get_bone_parent(i):
            return false
        if not source.get_bone_rest(i).is_equal_approx(target.get_bone_rest(i)):
            return false
    return true

static func attach_animations(model:Node3D, animator:AnimationPlayer)->bool:
    if not is_instance_valid(animator):return false
    if animator.has_animation_library(ANIMATION_LIBRARY_NAME):return true
    var target:=SHARED.find_skeleton(model)
    if target==null:return false
    var quad_key := ""
    if model.scene_file_path in RETARGET.QUAD_BODY_PATHS:
        quad_key = model.scene_file_path + "|" + str(model.get_path_to(target))
        if _quad_clip_cache.has(quad_key):
            animator.add_animation_library(ANIMATION_LIBRARY_NAME, _quad_clip_cache[quad_key])
            return true
    var original:Node3D=(load(ANIMATION_SOURCE) as PackedScene).instantiate()
    var source:=SHARED.find_skeleton(original)
    var original_player:=SHARED.find_animator(original)
    if original_player==null or source==null:
        original.free()
        push_error("STOP: supplied weapon animation skeleton or clips missing")
        return false
    if not _rig_compatible(source,target):
        # Only the exactly verified 82-bone user-supplied male is allowed here.
        # All 66 original bone tracks (including 40 fingers) are retargeted;
        # all 16 additional user-supplied male bones remain unchanged.
        var mapped_library:AnimationLibrary=RETARGET.retarget_all(source,target,original_player,model)
        original.free()
        if mapped_library==null:
            push_error("STOP: supplied weapon-clip bone/rest map incomplete or incompatible")
            return false
        if quad_key != "": _quad_clip_cache[quad_key] = mapped_library
        animator.add_animation_library(ANIMATION_LIBRARY_NAME,mapped_library)
        return true
    var origin_root:Node=original_player.get_node(original_player.root_node)
    var target_root:Node=animator.get_node(animator.root_node)
    if origin_root==null or target_root==null:
        original.free()
        push_error("Weapon animation root paths are incompatible")
        return false
    # Every original animation track must point to its exact corresponding
    # user-supplied bone in the target. Never omit unmatched tracks.
    for name in original_player.get_animation_list():
        var clip:=original_player.get_animation(name)
        for track in range(clip.get_track_count()):
            var path:=clip.track_get_path(track)
            var n:=NodePath(String(path.get_concatenated_names()))
            if not origin_root.has_node(n) or not target_root.has_node(n):
                original.free()
                push_error("STOP: missing supplied weapon animation track path: "+str(path))
                return false
            if path.get_subname_count()>0 and target.find_bone(String(path.get_subname(0)))<0:
                original.free()
                push_error("STOP: unmapped supplied weapon animation bone: "+str(path))
                return false
    if _clip_cache==null:
        _clip_cache=AnimationLibrary.new()
        for name in original_player.get_animation_list():
            _clip_cache.add_animation(name,original_player.get_animation(name))
    original.free()
    animator.add_animation_library(ANIMATION_LIBRARY_NAME,_clip_cache)
    return true

static func _bounds(node:Node3D,parent:Transform3D)->AABB:
    var t:=parent*node.transform
    var result:=AABB()
    var found:=false
    if node is MeshInstance3D and (node as MeshInstance3D).mesh!=null:
        var local: AABB=(node as MeshInstance3D).get_aabb()
        for corner in range(8):
            var point:Vector3=t*local.get_endpoint(corner)
            if not found:
                result=AABB(point,Vector3.ZERO)
                found=true
            else:result=result.expand(point)
    for child in node.get_children():
        if child is Node3D:
            var sub:=_bounds(child,t)
            if sub.size.length_squared()>0.0:
                if not found:
                    result=sub
                    found=true
                else:result=result.merge(sub)
    return result

static func _length_for(family_name:String)->float:
    match family_name:
        "one_handed_thrust","one_handed_slash","one_handed_blunt":return 0.85
        "two_handed_slash","two_handed_blunt":return 1.35
        "polearm_thrust","polearm_sweep":return 1.9
        "bow","crossbow_two":return 1.15
        "crossbow_one":return 0.6
        "flexible":return 1.0
        _:return 0.42

static func default_hand(item_id:String)->String:
    var selected_family:=family(item_id)
    return "Two Handed" if selected_family in ["two_handed_slash","two_handed_blunt","polearm_thrust","polearm_sweep","bow","crossbow_two"] else "Main Hand"

static func attach_visual(model:Node3D,item_id:String,index:int=0,hand_name:String="Auto",enhancement:int=0)->bool:
    if hand_name=="Auto":hand_name=default_hand(item_id)
    var old:=model.find_child(ATTACHMENT_NAME,true,false)
    if old!=null:
        old.get_parent().remove_child(old)
        old.queue_free()
    # Clear the previous grip even when the next item has no weapon source.
    # An unequipped hand must return to its original authored finger poses.
    var rig:=SHARED.find_skeleton(model)
    if rig!=null:
        var previous_grip:=rig.get_node_or_null(GRIP.NODE_NAME) as SkeletonModifier3D
        if previous_grip!=null:previous_grip.set_grip({})
    var info:=variant(item_id,index)
    if info.is_empty():return true
    var skeleton:=SHARED.find_skeleton(model)
    if skeleton==null:return false
    var bone_name:="mixamorig_LeftHand" if hand_name=="Off Hand" else "mixamorig_RightHand"
    var hand:=skeleton.find_bone(bone_name)
    if hand<0:return false
    var path:String=str(info.get("path",""))
    if not ResourceLoader.exists(path):return false
    var scene:=load(path) as PackedScene
    if scene==null:return false
    var attachment:=BoneAttachment3D.new()
    attachment.name=ATTACHMENT_NAME
    attachment.bone_idx=hand
    skeleton.add_child(attachment)
    # BoneAttachment3D follows the user-authored hand bone; never edit its
    # own transform. Fit offsets belong to a stable child Node3D pivot.
    var fitting:=Node3D.new()
    fitting.name=FIT_OFFSET_NAME
    attachment.add_child(fitting)
    var weapon:Node3D=scene.instantiate()
    weapon.name="SourceWeapon"
    fitting.add_child(weapon)
    var raw:=_bounds(weapon,Transform3D.IDENTITY)
    var size:=raw.size
    var max_dimension:=maxf(size.x,maxf(size.y,size.z))
    if max_dimension<=0.00001:
        attachment.queue_free()
        return false
    # Normalize only the runtime transform; source bytes, topology and every
    # original texture channel remain untouched and available in the registry.
    var rotation:=Basis.IDENTITY
    if size.x>size.y and size.x>size.z:rotation=Basis(Vector3.FORWARD,PI*0.5)
    elif size.z>size.y and size.z>size.x:rotation=Basis(Vector3.RIGHT,-PI*0.5)
    var low:=Vector3(INF,INF,INF)
    var high:=Vector3(-INF,-INF,-INF)
    for i in range(8):
        var p:Vector3=rotation*raw.get_endpoint(i)
        low=low.min(p)
        high=high.max(p)
    var scale_factor:=_length_for(str(info.family))/max_dimension
    weapon.transform.basis=rotation.scaled(Vector3.ONE*scale_factor)
    var center:Vector3=(low+high)*0.5
    weapon.position=Vector3(-center.x,-low.y,-center.z)*scale_factor
    # The normalized GLB is deliberately offset within the original hand
    # attachment. Preserve its visual anchor when the mount rolls/pitches/yaws:
    # without this, the offset itself orbits around the hand and looks like
    # changing rotation also changes XYZ position.
    weapon.set_meta("foh_unrotated_visual_origin",weapon.position)
    attachment.set_meta("weapon_hand",hand_name)
    attachment.set_meta("weapon_item_id",item_id)
    attachment.set_meta("weapon_variant",index)
    attachment.set_meta("weapon_enhancement",clampi(enhancement,0,3))
    _apply_enhancement(weapon,enhancement)
    attachment.set_meta("source_sha256",str(info.get("sha256","")))
    apply_fit(model)
    return true


static func _apply_enhancement(weapon:Node3D,enhancement:int)->void:
    if enhancement<=0:return
    var color:Color=STATS.color_for(enhancement)
    var aura:=ShaderMaterial.new()
    var shader:=Shader.new()
    shader.code="""
shader_type spatial;
render_mode unshaded, cull_disabled, blend_add, depth_draw_never;
uniform vec4 glow_color : source_color = vec4(0.0, 1.0, 0.0, 0.65);
void fragment() {
    float rim=pow(1.0 - clamp(abs(dot(normalize(NORMAL), normalize(VIEW))), 0.0, 1.0), 2.0);
    ALBEDO=glow_color.rgb;
    EMISSION=glow_color.rgb * (0.8 + rim * 2.0);
    ALPHA=glow_color.a * (0.12 + rim * 0.88);
}
"""
    aura.shader=shader
    aura.set_shader_parameter("glow_color",Color(color.r,color.g,color.b,0.66))
    _apply_aura_to_meshes(weapon,aura)

static func _apply_aura_to_meshes(node:Node,material:Material)->void:
    if node is MeshInstance3D:
        # Per-instance overlay, preserving the original GLB surfaces and textures.
        (node as MeshInstance3D).material_overlay=material
    for child in node.get_children():
        _apply_aura_to_meshes(child,material)

static func apply_fit(model:Node3D,clip:String="")->void:
    var attachment:=model.find_child(ATTACHMENT_NAME,true,false) as BoneAttachment3D
    if attachment==null:return
    var item:String=str(attachment.get_meta("weapon_item_id",""))
    var index:int=int(attachment.get_meta("weapon_variant",0))
    var hand:String=str(attachment.get_meta("weapon_hand","Main Hand"))
    var p:Dictionary=FIT.effective(item,index,hand,clip)
    var fitting:=attachment.get_node_or_null(FIT_OFFSET_NAME) as Node3D
    if fitting==null:return
    fitting.position=p.get("position",Vector3.ZERO)
    fitting.rotation_degrees=p.get("rotation",Vector3.ZERO)
    fitting.scale=Vector3.ONE*clampf(float(p.get("scale",1.0)),0.05,5.0)
    stabilize_visual_origin(attachment)
    var skeleton:=attachment.get_parent() as Skeleton3D
    if skeleton!=null:
        var modifier:=skeleton.get_node_or_null(GRIP.NODE_NAME) as SkeletonModifier3D
        if modifier==null:
            modifier=GRIP.new()
            modifier.name=GRIP.NODE_NAME
            skeleton.add_child(modifier)
        modifier.load_profile(item,index,hand,clip)

static func stabilize_visual_origin(attachment:BoneAttachment3D)->void:
    if attachment==null:return
    var fitting:=attachment.get_node_or_null(FIT_OFFSET_NAME) as Node3D
    if fitting==null:return
    var weapon:=fitting.get_node_or_null("SourceWeapon") as Node3D
    if weapon==null or not weapon.has_meta("foh_unrotated_visual_origin"):return
    var baseline:Vector3=weapon.get_meta("foh_unrotated_visual_origin")
    # Keep the original GLB anchor fixed as the independent fitting pivot
    # rotates; this prevents the visible axe from orbiting around the hand.
    weapon.position=fitting.quaternion.inverse()*baseline

static func animation_rate(model:Node3D,item:String,clip:String)->float:
    var attachment:=model.find_child(ATTACHMENT_NAME,true,false) as BoneAttachment3D
    var index:=int(attachment.get_meta("weapon_variant",0)) if attachment!=null else 0
    var hand:=str(attachment.get_meta("weapon_hand","Main Hand")) if attachment!=null else "Main Hand"
    return FIT.speed(item,index,hand,clip)
