extends RefCounted
## Runtime animation blending controller (no new skeleton or source clip).
## Filtered Blend2 controls original upper-body attack tracks; locomotion
## supplies hips and legs continuously, even during an active strike.
const NODE_NAME: String = "LayeredHumanoidAttack"
const LOCOMOTION: String = "locomotion"
const MOVE_RATE: String = "move_rate"
const MOVE_SEEK: String = "move_seek"
const STRIKE_CLIP: String = "strike_clip"
const STRIKE_RATE: String = "strike_rate"
const STRIKE_SEEK: String = "strike_seek"
const STRIKE: String = "strike"

static func _upper_descendant(skeleton:Skeleton3D, index:int, spine:int) -> bool:
    var current:int=index
    while current>=0:
        if current==spine:return true
        current=skeleton.get_bone_parent(current)
    return false

static func attach(model:Node3D, animator:AnimationPlayer, walk:String, strike:String) -> AnimationTree:
    var prior:=model.get_node_or_null(NODE_NAME) as AnimationTree
    if prior!=null:return prior
    if not is_instance_valid(animator) or not animator.has_animation(walk) or not animator.has_animation(strike):
        push_error("Layered attack rejected: missing verified source clips")
        return null
    var skeleton:=_find_skeleton(model)
    if skeleton==null:
        push_error("Layered attack rejected: missing provided Skeleton3D")
        return null
    var spine:int=-1
    var hips:int=-1
    for i in range(skeleton.get_bone_count()):
        var bone:String=skeleton.get_bone_name(i)
        if bone=="mixamorig_Spine" or bone=="Spine":spine=i
        if bone=="mixamorig_Hips" or bone=="Hips":hips=i
    if spine<0 or hips<0 or skeleton.get_bone_parent(spine)!=hips:
        push_error("Layered attack rejected: incompatible supplied hips/spine hierarchy")
        return null
    var walk_clip:Animation=animator.get_animation(walk)
    var strike_source:Animation=animator.get_animation(strike)
    var walk_lower:int=0
    var strike_upper:int=0
    var tracked_upper:Dictionary={}
    for clip_info in [[walk_clip,false],[strike_source,true]]:
        var clip:Animation=clip_info[0]
        for i in range(clip.get_track_count()):
            var path:NodePath=clip.track_get_path(i)
            if path.get_subname_count()==0:continue
            var bone:String=String(path.get_subname(0))
            var index:int=skeleton.find_bone(bone)
            if index<0:continue # Preserve source tracks; only mask valid skeleton bone targets.
            if bool(clip_info[1]):
                if _upper_descendant(skeleton,index,spine):
                    tracked_upper[path]=true
                    strike_upper+=1
            elif not _upper_descendant(skeleton,index,spine):
                walk_lower+=1
    # Source rig/animation must have intact lower-body movement and upper attack.
    if walk_lower<6 or strike_upper<8 or tracked_upper.is_empty():
        push_error("Layered attack rejected: incomplete compatible animation bone maps")
        return null
    var graph:=AnimationNodeBlendTree.new()
    var walking:=AnimationNodeAnimation.new()
    walking.animation=walk
    var walk_rate:=AnimationNodeTimeScale.new()
    var walk_seek:=AnimationNodeTimeSeek.new()
    var attacking:=AnimationNodeAnimation.new()
    attacking.animation=strike
    var strike_rate:=AnimationNodeTimeScale.new()
    # Filtered Blend2 has directly verified bone-pose output on all real rigs.
    # The OneShot prototype reported active without affecting imported bones.
    var upper:=AnimationNodeBlend2.new()
    upper.filter_enabled=true
    var strike_seek:=AnimationNodeTimeSeek.new()
    for path in tracked_upper.keys():
        upper.set_filter_path(path,true)
    graph.add_node(LOCOMOTION,walking)
    graph.add_node(MOVE_RATE,walk_rate)
    graph.add_node(MOVE_SEEK,walk_seek)
    graph.add_node(STRIKE_CLIP,attacking)
    graph.add_node(STRIKE_RATE,strike_rate)
    graph.add_node(STRIKE_SEEK,strike_seek)
    graph.add_node(STRIKE,upper)
    graph.connect_node(MOVE_RATE,0,LOCOMOTION)
    graph.connect_node(MOVE_SEEK,0,MOVE_RATE)
    graph.connect_node(STRIKE_RATE,0,STRIKE_CLIP)
    graph.connect_node(STRIKE_SEEK,0,STRIKE_RATE)
    graph.connect_node(STRIKE,0,MOVE_SEEK)
    graph.connect_node(STRIKE,1,STRIKE_SEEK)
    graph.connect_node("output",0,STRIKE)
    var tree:=AnimationTree.new()
    tree.name=NODE_NAME
    model.add_child(tree)
    tree.anim_player=tree.get_path_to(animator)
    tree.tree_root=graph
    tree.set_meta("source_bone_count",skeleton.get_bone_count())
    tree.set_meta("upper_tracks",strike_upper)
    tree.set_meta("lower_tracks",walk_lower)
    animator.stop()
    tree.active=true
    tree.set("parameters/%s/blend_amount" % STRIKE,0.0)
    tree.set_meta("attack_remaining",0.0)
    tree.set_meta("attack_total",0.0)
    tree.set_meta("move_elapsed",0.0)
    tree.set_meta("move_source_length",walk_clip.length)
    tree.set_meta("move_rate",1.0)
    tree.set_meta("move_looped",walk_clip.loop_mode!=Animation.LOOP_NONE)
    return tree

static func _find_skeleton(node:Node) -> Skeleton3D:
    if node is Skeleton3D:return node as Skeleton3D
    for child in node.get_children():
        var sk:=_find_skeleton(child)
        if sk!=null:return sk
    return null

static func locomote(tree:AnimationTree, clip:String, rate:float=1.0) -> void:
    if not is_instance_valid(tree) or not tree.active:return
    var graph:=tree.tree_root as AnimationNodeBlendTree
    var animation:=graph.get_node(LOCOMOTION) as AnimationNodeAnimation
    if animation.animation!=clip:
        animation.animation=clip
        tree.set_meta("move_elapsed",0.0)
        tree.set("parameters/%s/seek_request" % MOVE_SEEK,0.0)
        var ap:AnimationPlayer=tree.get_node(tree.anim_player) as AnimationPlayer
        if is_instance_valid(ap) and ap.has_animation(clip):
            var source:Animation=ap.get_animation(clip)
            tree.set_meta("move_source_length",source.length)
            tree.set_meta("move_looped",source.loop_mode!=Animation.LOOP_NONE)
    # Keep the original full-body attack when standing; apply the upper-body
    # mask only during actual locomotion so both legs remain animated.
    var blend:=graph.get_node(STRIKE) as AnimationNodeBlend2
    var move_mask:bool=clip!="Idle" and not clip.ends_with("/Idle_5") and not clip.ends_with("/Idle_8") and not clip.ends_with("/Idle_10")
    if blend.filter_enabled!=move_mask:blend.filter_enabled=move_mask
    var move_rate:float=maxf(0.05,rate)
    tree.set_meta("move_rate",move_rate)
    tree.set("parameters/%s/scale" % MOVE_RATE,move_rate)

static func attack(tree:AnimationTree, clip:String, rate:float=1.0) -> void:
    if not is_instance_valid(tree) or not tree.active:return
    var graph:=tree.tree_root as AnimationNodeBlendTree
    var animation:=graph.get_node(STRIKE_CLIP) as AnimationNodeAnimation
    if animation.animation!=clip:animation.animation=clip
    var animator:AnimationPlayer=tree.get_node(tree.anim_player) as AnimationPlayer
    if not is_instance_valid(animator) or not animator.has_animation(clip):
        push_error("Layered attack rejected: missing original authored clip")
        return
    var actual_rate:float=maxf(0.05,rate)
    var seconds:float=animator.get_animation(clip).length/actual_rate
    tree.set("parameters/%s/scale" % STRIKE_RATE,actual_rate)
    tree.set("parameters/%s/seek_request" % STRIKE_SEEK,0.0)
    tree.set_meta("attack_remaining",seconds)
    tree.set_meta("attack_total",seconds)
    tree.set_meta("attack_elapsed",0.0)
    tree.set("parameters/%s/blend_amount" % STRIKE,1.0)

static func step(tree:AnimationTree,delta:float) -> void:
    if not is_instance_valid(tree) or not tree.active:return
    # Some original imported Warrior walk clips are explicitly non-looping.
    # Cycle them via TimeSeek at the authored duration; never modify the
    # animation asset, its keyframes, loop metadata or cached bone maps.
    if not bool(tree.get_meta("move_looped",true)):
        var source_length:float=float(tree.get_meta("move_source_length",0.0))
        if source_length>0.0:
            var move_time:float=float(tree.get_meta("move_elapsed",0.0)) + maxf(0.0,delta)*float(tree.get_meta("move_rate",1.0))
            if move_time>=source_length:
                tree.set("parameters/%s/seek_request" % MOVE_SEEK,0.0)
                move_time=fposmod(move_time,source_length)
            tree.set_meta("move_elapsed",move_time)
    var remaining:float=float(tree.get_meta("attack_remaining",0.0))
    if remaining<=0.0:return
    var total:float=float(tree.get_meta("attack_total",0.0))
    var elapsed:float=float(tree.get_meta("attack_elapsed",0.0))+maxf(0.0,delta)
    remaining=maxf(0.0,total-elapsed)
    tree.set_meta("attack_remaining",remaining)
    tree.set_meta("attack_elapsed",elapsed)
    # Brief entry/exit crossfade keeps the authored attack recognizable,
    # while only the upper-body tracks receive it and legs never stop.
    var weight:float=minf(minf(1.0,elapsed/0.045),remaining/0.075)
    tree.set("parameters/%s/blend_amount" % STRIKE,clampf(weight,0.0,1.0))

static func is_attacking(tree:AnimationTree) -> bool:
    return is_instance_valid(tree) and tree.active and float(tree.get_meta("attack_remaining",0.0))>0.0

static func cancel_attack(tree:AnimationTree) -> void:
    if is_instance_valid(tree) and tree.active:
        tree.set_meta("attack_remaining",0.0)
        tree.set("parameters/%s/blend_amount" % STRIKE,0.0)
