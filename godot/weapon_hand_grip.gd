extends SkeletonModifier3D
## Non-destructive finger posing on both original 66- and verified 82-bone Mixamo rigs.
## Never creates bones or modifies original GLB weights, tracks, or rest transforms.
const FIT=preload("res://weapon_fit_profiles.gd")
const FINGERS=["Thumb","Index","Middle","Ring","Pinky"]
const NODE_NAME="WeaponHandGrip"
var hand_side:String="Right"
var grip:Dictionary={"enabled":false,"curl":[0.0,0.0,0.0,0.0,0.0],"spread":0.0,"thumb_opposition":0.0}
var _joint_ids:Array=[]
var _hand_bone:int=-1
var _valid:bool=false

func _ready()->void:
	_build_joint_map()

func _build_joint_map()->void:
	_joint_ids.clear()
	_hand_bone=-1
	var skeleton:=get_parent() as Skeleton3D
	_valid=false
	if skeleton==null or skeleton.get_bone_count() not in [66,82]:return
	if skeleton.get_bone_count()==82:
		# Validate the entire original 40-finger source bone map, not just a count.
		for side in ["Left","Right"]:
			for finger in FINGERS:
				for segment in range(1,5):
					if skeleton.find_bone("mixamorig_%sHand%s%d" % [side,finger,segment])<0:return
	_hand_bone=skeleton.find_bone("mixamorig_%sHand" % hand_side)
	if _hand_bone<0:return
	for digit in FINGERS:
		var indices:Array=[]
		for segment in range(1,4):
			var idx:=skeleton.find_bone("mixamorig_%sHand%s%d" % [hand_side,digit,segment])
			if idx<0:return
			indices.append(idx)
		_joint_ids.append(indices)
	_valid=_joint_ids.size()==5

func load_profile(item:String,variant:int,hand:String,clip:String="")->void:
	hand_side="Left" if hand=="Off Hand" else "Right"
	_build_joint_map()
	set_grip(FIT.effective_grip(item,variant,hand,clip))

func set_grip(value:Dictionary)->void:
	var normalized:=FIT.normalize_grip(value)
	grip=normalized
	active=(bool(normalized.get("enabled",false)) or bool(normalized.get("wrist_enabled",false))) and _valid

func _process_modification()->void:
	if not active or not _valid:return
	var skeleton:=get_skeleton()
	if skeleton==null:return
	if bool(grip.get("wrist_enabled",false)):
		var angles:Array=grip.get("wrist_rotation",[0.0,0.0,0.0])
		if angles.size()==3:
			# Per-frame local correction on the original animated wrist bone.
			# Parent/hand space follows the authored swing; no track is rewritten.
			var rotation:=Quaternion(Vector3.RIGHT,deg_to_rad(float(angles[0])))
			rotation=rotation*Quaternion(Vector3.UP,deg_to_rad(float(angles[1])))
			rotation=rotation*Quaternion(Vector3.FORWARD,deg_to_rad(float(angles[2])))
			skeleton.set_bone_pose_rotation(_hand_bone,skeleton.get_bone_pose_rotation(_hand_bone)*rotation)
	if not bool(grip.get("enabled",false)):return
	var curls:Array=grip.get("curl",[])
	if curls.size()!=5:return
	for digit in range(5):
		var strength:float=clampf(float(curls[digit]),0.0,1.0)
		# Four authored joints per digit; the fourth is a zero-weight end bone.
		# Curl the three skin-weighted joints, retaining the animated base pose.
		for segment in range(3):
			var index:int=_joint_ids[digit][segment]
			var degrees:float=(34.0 if segment==0 else 42.0 if segment==1 else 34.0)*strength
			var axis:=Vector3(0.0,0.0,1.0)
			var correction:=Quaternion(axis,deg_to_rad(degrees))
			if segment==0 and digit==0:
				correction=correction*Quaternion(Vector3.UP,deg_to_rad(float(grip.get("thumb_opposition",0.0))*30.0))
			if segment==0 and digit>0:
				var spread_factor:float=[0.0,-1.0,-0.35,0.35,1.0][digit]
				correction=correction*Quaternion(Vector3.UP,deg_to_rad(float(grip.get("spread",0.0))*spread_factor*15.0))
			var source_pose:=skeleton.get_bone_pose_rotation(index)
			skeleton.set_bone_pose_rotation(index,source_pose*correction)
