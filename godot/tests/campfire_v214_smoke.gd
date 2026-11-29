extends SceneTree
const CAMP=preload("res://campfire_site.gd")
func _initialize() -> void:call_deferred("_run")
func _run() -> void:
    var instance=CAMP.new()
    root.add_child(instance)
    await process_frame
    assert(instance.name=="TavernCampfire")
    assert(instance.visual!=null and instance.visual.get_child_count()>0)
    assert(is_equal_approx(instance.visual.scale.x,CAMP.SCALE_FACTOR))
    var anim:AnimationPlayer=instance.animator
    assert(anim!=null)
    assert(anim.is_playing())
    var clips:=anim.get_animation_list()
    assert(clips.size()>=1)
    var action:Animation=anim.get_animation(anim.current_animation)
    assert(action!=null and action.loop_mode==Animation.LOOP_LINEAR)
    assert(action.get_track_count()>=29)
    assert(instance.light!=null and instance.light.light_color.r>instance.light.light_color.b)
    assert(instance.get_node("CampfireBaseCollider") is CollisionShape3D)
    assert(instance.collision_layer==1)
    var before:float=float(instance.light.light_energy)
    instance._process(0.11)
    assert(not is_equal_approx(before,instance.light.light_energy))
    var ground:float=float(instance.visual.position.y)
    assert(is_finite(ground))
    var source:PackedScene=load("res://assets/campfire/campfire_animated.glb")
    assert(source!=null)
    var source_root:Node3D=source.instantiate()
    var mesh_count:=_count_meshes(source_root)
    assert(mesh_count==30)
    source_root.free()
    print("CAMPFIRE_V214_SMOKE_OK animation ",anim.current_animation," tracks ",action.get_track_count()," mesh ",mesh_count," ground ",ground," light_flicker ",instance.light.light_energy)
    quit(0)
func _count_meshes(node:Node) -> int:
    var total:=1 if node is MeshInstance3D else 0
    for child in node.get_children():total+=_count_meshes(child)
    return total
