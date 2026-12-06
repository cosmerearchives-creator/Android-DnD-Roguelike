extends SceneTree
const BASE="res://assets/origin_preview_local/unknown_gnome_source.glb"
const NEW="res://assets/origin_preview_local/unknown_gnome_sitting_source.glb"
const CLIPS=["Sit_and_Doze_Off","Stand_to_Sit_Transition_M","Sit_to_standTransition_Female_2"]
func _initialize()->void: call_deferred("_run")
func fail(reason:String)->void:
    printerr("SIT_COMPAT_FAIL ",reason)
    quit(1)
func _run()->void:
    var old:Node3D=load(BASE).instantiate()
    var fresh:Node3D=load(NEW).instantiate()
    root.add_child(old)
    root.add_child(fresh)
    var a:Skeleton3D=old.find_child("Skeleton3D",true,false) as Skeleton3D
    var b:Skeleton3D=fresh.find_child("Skeleton3D",true,false) as Skeleton3D
    var ap:AnimationPlayer=fresh.find_child("AnimationPlayer",true,false) as AnimationPlayer
    if a==null or b==null or a.get_bone_count()!=28 or b.get_bone_count()!=28:
        fail("28-bone skeleton mismatch")
        return
    for i in 28:
        if a.get_bone_name(i)!=b.get_bone_name(i) or a.get_bone_parent(i)!=b.get_bone_parent(i):
            fail("bone map/hierarchy changed at "+str(i))
            return
        if not a.get_bone_rest(i).is_equal_approx(b.get_bone_rest(i)):
            fail("rest pose changed at "+str(i))
            return
    for clip in CLIPS:
        if not ap.has_animation(clip):
            fail("missing clip "+clip)
            return
        var anim:Animation=ap.get_animation(clip)
        var tracked:Dictionary={}
        for t in anim.get_track_count():
            var bone:=String(anim.track_get_path(t).get_subname(0))
            if bone!="" and a.find_bone(bone)<0:
                fail("unmapped animation bone "+bone)
                return
            tracked[bone]=true
        print("SIT_COMPAT_CLIP_OK ",clip," tracks=",anim.get_track_count()," duration=",anim.length," mapped=",tracked.size())
    print("SIT_COMPAT_FULL_RIG_OK count=28 names/hierarchy/rest match")
    quit(0)
