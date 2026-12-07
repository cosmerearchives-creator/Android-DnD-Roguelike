extends CharacterBody3D
## Persistent practice target driven by the supplied eight-bone rig.
const MODEL=preload("res://assets/hub_v1/straw_training_dummy.glb")
var reaction:SkeletonModifier3D
var hit_count:=0
var last_damage:=0

func _ready()->void:
    collision_layer=2
    collision_mask=1
    var visual:=MODEL.instantiate() as Node3D
    visual.name="CharacterVisual"
    add_child(visual)
    var rig:Skeleton3D=null
    if rig==null:
        var rigs:=visual.find_children("*","Skeleton3D",true,false)
        if not rigs.is_empty():rig=rigs[0]
    if rig==null or rig.get_bone_count()!=8:
        push_error("Training dummy supplied rig is incomplete")
        return
    reaction=preload("res://training_dummy_reaction.gd").new()
    rig.add_child(reaction)
    var collider:=CollisionShape3D.new()
    var capsule:=CapsuleShape3D.new()
    capsule.radius=0.47
    capsule.height=1.85
    collider.shape=capsule
    collider.position.y=0.925
    add_child(collider)

func react_to_hit(from:Vector3,damage:int)->void:
    hit_count+=1
    last_damage=damage
    if reaction:reaction.strike(global_position-from,damage)
