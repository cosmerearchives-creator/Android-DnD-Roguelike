extends SkeletonModifier3D
const UPPER_BONES=["Bone_002","Bone_004","Bone_006"]
var joints:Array[Dictionary]=[]
var elapsed:=2.0
var amplitude:=0.0
var axis:=Vector3.RIGHT

func _ready()->void:
    var rig:=get_skeleton()
    for name in UPPER_BONES:
        var index:=rig.find_bone(name)
        if index<0:
            push_error("Missing training dummy upper joint "+name)
            continue
        joints.append({"index":index,"rest":rig.get_bone_rest(index)})
    active=false
    set_process(false)

func strike(direction:Vector3,damage:int)->void:
    var rig:=get_skeleton()
    var root:=rig.find_bone("Bone_000")
    var frame:=rig.global_transform.basis*rig.get_bone_global_rest(root).basis
    direction.y=0
    if direction.length_squared()<0.0001:direction=Vector3.FORWARD
    axis=(frame.inverse()*Vector3.UP.cross(direction.normalized())).normalized()
    amplitude=clampf(0.09+float(damage)*0.006+amplitude*0.25,0.09,0.22)
    elapsed=0
    active=true
    set_process(true)

func _process(delta:float)->void:
    elapsed+=delta
    if elapsed>=1.4:
        active=false
        set_process(false)
        amplitude=0

func _process_modification()->void:
    var rig:=get_skeleton()
    var rotation:=Quaternion(axis,amplitude*sin(elapsed*19.0)*exp(-elapsed*4.5))
    for joint in joints:
        var rest:Transform3D=joint["rest"]
        rig.set_bone_pose_position(joint["index"],rotation*rest.origin)
        rig.set_bone_pose_rotation(joint["index"],rotation*rest.basis.get_rotation_quaternion())
