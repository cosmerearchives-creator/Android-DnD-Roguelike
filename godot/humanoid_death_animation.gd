extends RefCounted
## Retarget the supplied falling_down motion, never its attached source mesh.
## Preserve every source joint map and stop on core skeleton mismatch.
const SOURCE=preload("res://assets/animations/death_falling_down_source.glb")
const SHARED=preload("res://humanoid_shared_animations.gd")
const NAME="Death_FallingDown"
const PLAYER_NAME="RetargetedDeathAnimation"

static func attach(model:Node3D)->AnimationPlayer:
    var existing:=model.get_node_or_null(PLAYER_NAME) as AnimationPlayer
    if existing!=null:return existing
    var target:=SHARED.find_skeleton(model)
    if target==null:return null
    var source_instance:=SOURCE.instantiate()
    var origin:=SHARED.find_skeleton(source_instance)
    var source_player:=SHARED.find_animator(source_instance)
    if origin==null or source_player==null:
        push_error("Death animation source missing Mixamo skeleton or animation")
        source_instance.free()
        return null
    var mapping:Dictionary=SHARED._build_mapping(origin,target)
    var check:Dictionary=SHARED.validate_humanoid(origin,target,mapping)
    if not bool(check.valid):
        push_error("Death animation rig rejected: "+str(check.missing))
        source_instance.free()
        return null
    var source_name:String="falling_down"
    if not source_player.has_animation(source_name):
        var names:PackedStringArray=source_player.get_animation_list()
        if names.size()!=1:
            push_error("Death animation source has unexpected clips: "+str(names))
            source_instance.free()
            return null
        source_name=names[0]
    var original:=source_player.get_animation(source_name)
    var clip:=Animation.new()
    clip.length=original.length
    clip.step=original.step
    clip.loop_mode=Animation.LOOP_NONE
    var destination_path:String=String(model.get_path_to(target))
    var ratio:float=clampf(SHARED._rest_height(target)/SHARED._rest_height(origin),0.3,3.0)
    for i in original.get_track_count():
        var kind:Animation.TrackType=original.track_get_type(i)
        if kind!=Animation.TYPE_ROTATION_3D and kind!=Animation.TYPE_POSITION_3D:continue
        var source_path:NodePath=original.track_get_path(i)
        if source_path.get_subname_count()==0:continue
        var source_bone_name:String=String(source_path.get_subname(0))
        if not mapping.has(source_bone_name):continue
        var src:int=mapping[source_bone_name][0]
        var dst:int=mapping[source_bone_name][1]
        var canonical:String=SHARED._source_bone_name(source_bone_name)
        if kind==Animation.TYPE_POSITION_3D and canonical!="Hips":continue
        var index:int=clip.add_track(kind)
        clip.track_set_path(index,NodePath(destination_path+":"+target.get_bone_name(dst)))
        clip.track_set_interpolation_type(index,original.track_get_interpolation_type(i))
        var src_rest:Transform3D=origin.get_bone_rest(src)
        var dst_rest:Transform3D=target.get_bone_rest(dst)
        var src_global:Quaternion=origin.get_bone_global_rest(src).basis.get_rotation_quaternion().normalized()
        var dst_global:Quaternion=target.get_bone_global_rest(dst).basis.get_rotation_quaternion().normalized()
        var src_rotation:Quaternion=src_rest.basis.get_rotation_quaternion().normalized()
        var dst_rotation:Quaternion=dst_rest.basis.get_rotation_quaternion().normalized()
        for key in original.track_get_key_count(i):
            var value:Variant=original.track_get_key_value(i,key)
            if kind==Animation.TYPE_ROTATION_3D:
                var delta:Quaternion=src_rotation.inverse()*(value as Quaternion)
                var world_delta:Quaternion=src_global*delta*src_global.inverse()
                var local_delta:Quaternion=dst_global.inverse()*world_delta*dst_global
                value=(dst_rotation*local_delta).normalized()
            elif kind==Animation.TYPE_POSITION_3D:
                var offset:Vector3=((value as Vector3)-src_rest.origin)*ratio
                # Keep the corpse fixed at the hit position. Preserve falling Y.
                offset.x=0.0
                offset.z=0.0
                value=dst_rest.origin+offset
            clip.track_insert_key(index,original.track_get_key_time(i,key),value,
                original.track_get_key_transition(i,key))
    source_instance.free()
    if clip.get_track_count()==0:
        push_error("Death animation import rejected: no mapped transform tracks")
        return null
    var animation_player:=AnimationPlayer.new()
    animation_player.name=PLAYER_NAME
    model.add_child(animation_player)
    animation_player.root_node=NodePath("..")
    var library:=AnimationLibrary.new()
    library.add_animation(NAME,clip)
    animation_player.add_animation_library("",library)
    animation_player.set_meta("mapped_bones",mapping.size())
    animation_player.set_meta("clip_length",clip.length)
    return animation_player

static func play(model:Node3D)->bool:
    if model==null:return false
    var player:=attach(model)
    if player==null:return false
    player.play(NAME)
    return true
