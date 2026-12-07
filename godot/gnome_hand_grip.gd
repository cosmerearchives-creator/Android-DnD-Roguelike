extends Node
## Applies poses only to the 30 supplied Gnome finger joints. This is a normal
## late-process controller rather than SkeletonModifier3D because the imported
## 58-bone Gnome skeleton does not invoke its modifier callback in the preview.
## Original 28-bone rig, animation tracks, weights and rest transforms stay intact.
var settings:Dictionary={}
var equipped:=true
var skeleton:Skeleton3D
var bones:Array[Dictionary]=[]

func _ready()->void:
    skeleton=get_parent() as Skeleton3D
    if skeleton==null or skeleton.get_bone_count()!=58:
        push_error("GNOME_GRIP_GATE: expected supplied 58-bone Gnome rig")
        set_process(false)
        return
    var data:Dictionary=JSON.parse_string(FileAccess.get_file_as_string("res://gnome_finger_rig.json"))
    for side:String in data["hands"]:
        for digit:String in data["hands"][side]:
            var row:Dictionary=data["hands"][side][digit]
            var values:Array=row["axis"]
            var axis:=Vector3(values[0],values[1],values[2])
            for index in range(3):
                var bone:=skeleton.find_bone(row["bones"][index])
                if bone<0:
                    push_error("Missing supplied grip joint "+str(row["bones"][index]))
                    continue
                var joint_axis:Vector3=axis
                if row.has("axes"):
                    var vector:Array=row["axes"][index]
                    joint_axis=Vector3(vector[0],vector[1],vector[2])
                var rest:=skeleton.get_bone_rest(bone).basis.get_rotation_quaternion()
                bones.append({"id":bone,"side":side,"digit":digit,"axis":joint_axis,
                    "rest":rest,"angle":deg_to_rad(float(row["angles"][index]))})
    if bones.size()!=30:
        push_error("GNOME_GRIP_GATE: incomplete 30-joint supplied finger map: "+str(bones.size()))
        set_process(false)
        return
    # AnimationPlayer updates at the normal priority; this controller runs
    # afterward so slider values visibly override only the added finger bones.
    process_priority=100
    set_process(true)

func configure(value:Dictionary,visible_weapon:bool)->void:
    settings=value.duplicate(true)
    equipped=visible_weapon

func _process(_delta:float)->void:
    if skeleton==null:return
    for bone in bones:
        var hand:Dictionary=settings.get(bone["side"],{})
        var amount:=clampf(float(hand.get(bone["digit"],0.0)),0.0,1.0) if equipped and bool(hand.get("enabled",false)) else 0.0
        var rotation:Quaternion=bone["rest"]*Quaternion(bone["axis"],float(bone["angle"])*amount)
        skeleton.set_bone_pose_rotation(int(bone["id"]),rotation)
