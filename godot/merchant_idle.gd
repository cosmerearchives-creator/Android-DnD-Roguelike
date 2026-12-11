@tool
extends RefCounted
## Relaxed standing idle for the hub merchant, generated on her supplied
## 42-bone rig: arms down from the T-pose, breathing, a slow weight shift with
## planted feet, softly curled fingers and the occasional glance. The skeleton,
## skin and rest pose are not modified. The model faces +Z.
const HELPERS:=preload("res://vae_idle.gd")
const LENGTH:=12.0
const FPS:=15
## Supplied bone name -> body part. +X is her left.
const PARTS:={
	"Bone_000":"Hips","Bone_003":"Spine","Bone_002":"Spine1","Bone_001":"Chest",
	"Bone_021":"Neck","Bone_020":"Head",
	"Bone_015":"LeftShoulder","Bone_014":"LeftArm","Bone_013":"LeftForeArm","Bone_012":"LeftHand",
	"Bone_019":"RightShoulder","Bone_018":"RightArm","Bone_017":"RightForeArm","Bone_016":"RightHand",
	"Bone_007":"LeftUpLeg","Bone_006":"LeftLeg","Bone_005":"LeftFoot",
	"Bone_011":"RightUpLeg","Bone_010":"RightLeg","Bone_009":"RightFoot"}

static func install(figure:Node3D)->bool:
	var rig:=figure.find_child("Skeleton3D",true,false) as Skeleton3D
	if rig==null or rig.find_bone("Bone_000")<0:return false
	var player:=AnimationPlayer.new()
	player.name="IdlePlayer"
	figure.add_child(player)
	var library:=AnimationLibrary.new()
	library.add_animation("Idle",_build(rig,str(figure.get_path_to(rig))))
	player.add_animation_library("merchant",library)
	player.root_node=player.get_path_to(figure)
	player.play("merchant/Idle")
	player.advance(0.0)
	return true

static func _build(rig:Skeleton3D,rig_path:String)->Animation:
	var clip:=Animation.new()
	clip.length=LENGTH
	clip.loop_mode=Animation.LOOP_LINEAR
	var tracks:Array[int]=[]
	for bone in rig.get_bone_count():
		var track:=clip.add_track(Animation.TYPE_ROTATION_3D)
		clip.track_set_path(track,NodePath(rig_path+":"+rig.get_bone_name(bone)))
		tracks.append(track)
	var hips:=rig.find_bone("Bone_000")
	var hips_track:=clip.add_track(Animation.TYPE_POSITION_3D)
	clip.track_set_path(hips_track,NodePath(rig_path+":Bone_000"))
	var rest:Array[Transform3D]=[]
	for bone in rig.get_bone_count():rest.append(rig.get_bone_global_rest(bone))
	var frames:=int(LENGTH*FPS)
	for frame in frames+1:
		var time:=float(frame)/float(FPS)
		var pose:=_pose(rig,rest,time)
		var turn:Array=pose.turn
		for bone in rig.get_bone_count():
			var parent:=rig.get_bone_parent(bone)
			var own:Quaternion=turn[bone]*rest[bone].basis.get_rotation_quaternion()
			if parent>=0:
				own=(turn[parent]*rest[parent].basis.get_rotation_quaternion()).inverse()*own
			clip.rotation_track_insert_key(tracks[bone],time,own.normalized())
		clip.position_track_insert_key(hips_track,time,rig.get_bone_rest(hips).origin+pose.shift)
	return clip

static func _pose(rig:Skeleton3D,rest:Array[Transform3D],time:float)->Dictionary:
	var cycle:=TAU*time/LENGTH
	var breath:=sin(cycle*3.0)
	var sway:=sin(cycle)
	var drift:=sin(cycle*2.0+0.7)
	var shift:=Vector3(0.018+sway*0.012,-0.010+breath*0.0015,drift*0.004)
	var turn:Array=[]
	turn.resize(rig.get_bone_count())
	var at:Array=[]
	at.resize(rig.get_bone_count())
	var index:={}
	for bone in rig.get_bone_count():
		index[PARTS.get(rig.get_bone_name(bone),"")]=bone
	# Bones are stored parent-first, so each parent is posed before its child.
	for bone in rig.get_bone_count():
		var parent:=rig.get_bone_parent(bone)
		var base:Quaternion=turn[parent] if parent>=0 else Quaternion.IDENTITY
		at[bone]=rest[bone].origin+shift if parent<0 else at[parent]+base*(rest[bone].origin-rest[parent].origin)
		var q:=base
		var part:String=PARTS.get(rig.get_bone_name(bone),"")
		match part:
			"Hips":q=HELPERS._rot(Vector3.BACK,1.6+sway*0.8)*HELPERS._rot(Vector3.UP,2.0+drift)
			"Spine":q=HELPERS._rot(Vector3.BACK,-1.1-sway*0.5)*base
			"Spine1":q=HELPERS._rot(Vector3.RIGHT,-0.7*breath)*base
			"Chest":q=HELPERS._rot(Vector3.RIGHT,-0.9*breath)*HELPERS._rot(Vector3.UP,-1.5-drift*0.8)*base
			"Neck":q=HELPERS._rot(Vector3.UP,HELPERS._glance(time)*0.35)*base
			"Head":q=HELPERS._rot(Vector3.UP,HELPERS._glance(time)*0.65)*HELPERS._rot(Vector3.BACK,-3.0+sin(cycle*2.0)*1.5)*base
			"LeftShoulder":q=HELPERS._rot(Vector3.BACK,-3.0+breath)*base
			"RightShoulder":q=HELPERS._rot(Vector3.BACK,3.0-breath)*base
			"LeftArm":q=HELPERS._aim(rig,rest,bone,base,Vector3(0.28+breath*0.008,-0.96,-0.02))
			"RightArm":q=HELPERS._aim(rig,rest,bone,base,Vector3(-0.28-breath*0.008,-0.96,-0.02))
			# Hands drift a little forward of her hips.
			"LeftForeArm":q=HELPERS._aim(rig,rest,bone,base,Vector3(0.10,-0.95,0.28+drift*0.03))
			"RightForeArm":q=HELPERS._aim(rig,rest,bone,base,Vector3(-0.08,-0.93,0.34-drift*0.025))
			"LeftHand":q=HELPERS._aim(rig,rest,bone,base,Vector3(0.03,-0.96,0.27))
			"RightHand":q=HELPERS._aim(rig,rest,bone,base,Vector3(-0.01,-0.95,0.31))
		for side in ["Left","Right"]:
			var leg:=[index[side+"UpLeg"],index[side+"Leg"],index[side+"Foot"]]
			var mirror:float=1.0 if side=="Left" else -1.0
			# Rest feet are wide apart: bring them in, right foot slightly ahead.
			var foot:=Vector3(rest[leg[2]].origin.x-mirror*0.06,rest[leg[2]].origin.y,
				rest[leg[2]].origin.z+(0.06 if side=="Right" else -0.01))
			if bone==leg[0]:
				var knee:Vector3=HELPERS._knee(at[bone],foot,rest[leg[1]].origin.distance_to(rest[leg[0]].origin),
					rest[leg[2]].origin.distance_to(rest[leg[1]].origin),Vector3(mirror*0.05,0,1.0))
				q=HELPERS._aim(rig,rest,bone,base,knee-at[bone])
			elif bone==leg[1]:
				q=HELPERS._aim(rig,rest,bone,base,foot-at[bone])
			elif bone==leg[2]:
				q=HELPERS._rot(Vector3.UP,mirror*5.0)
		turn[bone]=q.normalized()
	return {"turn":turn,"shift":shift}
