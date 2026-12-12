@tool
extends RefCounted
## Build preview-only idle animations from an existing user-supplied Shifter rig.
## The source and target Skeleton3D hierarchies, names, rest poses and skins remain intact.
const SHIFTER_PATH="res://assets/origin_preview_local/unknown_shifter_source.glb"
## Every character stands in the supplied Idle 4.
const IDLE_NAMES=["Idle_4"]
static func _find_rig(figure:Node3D)->Skeleton3D:
    return figure.find_child("Skeleton3D",true,false) as Skeleton3D
static func _find_player(figure:Node3D)->AnimationPlayer:
    return figure.find_child("AnimationPlayer",true,false) as AnimationPlayer
static func audit(source:Skeleton3D,target:Skeleton3D,animation:Animation)->Dictionary:
    var seen:Dictionary={}
    var shared:=0
    var unmapped:Array[String]=[]
    var names:Array[String]=[]
    var tracks:=0
    for track in animation.get_track_count():
        if animation.track_get_type(track)!=Animation.TYPE_ROTATION_3D and animation.track_get_type(track)!=Animation.TYPE_POSITION_3D:
            continue
        var bone:=String(animation.track_get_path(track).get_subname(0))
        if not seen.has(bone):
            seen[bone]=true
            names.append(bone)
            if target.find_bone(bone)<0 or source.find_bone(bone)<0:
                unmapped.append(bone)
            else:
                shared+=1
        tracks+=1
    var target_names:Dictionary={}
    for i in target.get_bone_count():
        target_names[target.get_bone_name(i)]=true
    var source_names:Dictionary={}
    for i in source.get_bone_count():
        source_names[source.get_bone_name(i)]=true
    var target_only:=[]
    for n in target_names.keys():
        if not source_names.has(n):
            target_only.append(n)
    return {"source_bones":source.get_bone_count(),"target_bones":target.get_bone_count(),"track_bones":names.size(),"mapped_bones":shared,"unmapped_track_bones":unmapped,"target_only_preserved":target_only,"tracks":tracks}
static func player_relative_bone_path(target:Skeleton3D,bone:String)->NodePath:
    var player:=target.owner.find_child("AnimationPlayer",true,false) as AnimationPlayer if target.owner else null
    var root:=player.get_node_or_null(player.root_node) if player else null
    if root==null:
        return NodePath("")
    return NodePath(str(root.get_path_to(target))+":"+bone)
static func build(source:Skeleton3D,target:Skeleton3D,source_animation:Animation)->Animation:
    var result:=Animation.new()
    result.length=source_animation.length
    result.loop_mode=Animation.LOOP_LINEAR
    result.step=source_animation.step
    for track in source_animation.get_track_count():
        var type:=source_animation.track_get_type(track)
        if type!=Animation.TYPE_ROTATION_3D and type!=Animation.TYPE_POSITION_3D:
            continue
        var path:NodePath=source_animation.track_get_path(track)
        var bone:=String(path.get_subname(0))
        var source_idx:=source.find_bone(bone)
        var target_idx:=target.find_bone(bone)
        if source_idx<0 or target_idx<0:
            continue
        var src_rest:=source.get_bone_rest(source_idx)
        var dst_rest:=target.get_bone_rest(target_idx)
        var idx:=result.add_track(type)
        var target_path:NodePath=player_relative_bone_path(target,bone)
        result.track_set_path(idx,target_path)
        result.track_set_interpolation_type(idx,source_animation.track_get_interpolation_type(track))
        result.track_set_enabled(idx,source_animation.track_is_enabled(track))
        for k in source_animation.track_get_key_count(track):
            var t:float=source_animation.track_get_key_time(track,k)
            var v=source_animation.track_get_key_value(track,k)
            if type==Animation.TYPE_ROTATION_3D:
                # Godot imported tracks are local pose transforms relative to the rest pose.
                # Map the posed rest-space orientation to the destination rest space.
                var src_pose:Quaternion=(src_rest.basis.get_rotation_quaternion()*v).normalized()
                var dst_pose:Quaternion=(dst_rest.basis.get_rotation_quaternion().inverse()*src_pose).normalized()
                result.rotation_track_insert_key(idx,t,dst_pose)
            elif type==Animation.TYPE_POSITION_3D:
                # Preserve target joint lengths. Only transfer small delta motion relative to
                # source rest; root movement scales with hips height, not world-scale translation.
                var relative:Vector3=v-src_rest.origin
                var scale:=1.0
                if source.get_bone_parent(source_idx)<0:
                    scale=clampf(dst_rest.origin.length()/maxf(src_rest.origin.length(),0.01),0.25,3.0)
                result.position_track_insert_key(idx,t,dst_rest.origin+relative*scale)
    return result
static func install(figure:Node3D,source_figure:Node3D)->Dictionary:
    var target:=_find_rig(figure)
    var source:=_find_rig(source_figure)
    var player:=_find_player(figure)
    var source_player:=_find_player(source_figure)
    if not target or not source or not player or not source_player:
        return {"ok":false,"reason":"missing user-supplied skeleton or AnimationPlayer"}
    # A model that already carries these idles needs nothing transferred.
    if player.has_animation_library("origin_retarget") and player.get_animation_library("origin_retarget").has_meta("authored"):
        return {"ok":true,"reports":[],"clips":IDLE_NAMES}
    var animations:=AnimationLibrary.new()
    var reports:=[]
    for clip in IDLE_NAMES:
        if not source_player.has_animation(clip):
            return {"ok":false,"reason":"missing supplied clip "+clip}
        var original:=source_player.get_animation(clip)
        var report:=audit(source,target,original)
        if not report["unmapped_track_bones"].is_empty() or report["mapped_bones"]<20:
            return {"ok":false,"reason":"track map incomplete: "+str(report)}
        animations.add_animation(clip,build(source,target,original))
        reports.append(report)
    if player.has_animation_library("origin_retarget"):
        player.remove_animation_library("origin_retarget")
    var err:=player.add_animation_library("origin_retarget",animations)
    return {"ok":err==OK,"error":err,"reports":reports,"clips":IDLE_NAMES}
