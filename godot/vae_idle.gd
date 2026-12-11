@tool
extends RefCounted
## Vae's relaxed standing idle, generated on her own 28-bone rig: breathing,
## a slow weight shift with both feet planted, soft arms and occasional glances.
## The supplied skeleton, rest pose, skin and source clips are not modified.
## The clip faces the rig's rest-pose forward (+Z).
const CLIP:="vae/Idle"
const LENGTH:=12.0
const FPS:=15
const P:="mixamorig_"

static func install(figure:Node3D)->bool:
	var rig:=figure.find_child("Skeleton3D",true,false) as Skeleton3D
	var player:=figure.find_child("AnimationPlayer",true,false) as AnimationPlayer
	if rig==null or player==null or rig.find_bone(P+"Hips")<0:return false
	var root:=player.get_node_or_null(player.root_node)
	if root==null:return false
	var library:=AnimationLibrary.new()
	library.add_animation("Idle",_build(rig,str(root.get_path_to(rig))))
	if player.has_animation_library("vae"):player.remove_animation_library("vae")
	if player.add_animation_library("vae",library)!=OK:return false
	player.play(CLIP)
	player.advance(0.0) # pose her now, even if the game is paused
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
	var hips:=rig.find_bone(P+"Hips")
	var hips_track:=clip.add_track(Animation.TYPE_POSITION_3D)
	clip.track_set_path(hips_track,NodePath(rig_path+":"+P+"Hips"))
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

## One frame. `turn[bone]` is how far that bone is rotated from its rest
## orientation, in skeleton space. +X is Vae's left, +Z is forward.
static func _pose(rig:Skeleton3D,rest:Array[Transform3D],time:float)->Dictionary:
	var cycle:=TAU*time/LENGTH
	var breath:=sin(cycle*3.0)          # one breath every four seconds
	var sway:=sin(cycle)                # weight moves once per loop
	var drift:=sin(cycle*2.0+0.7)
	var lean:=-0.022+sway*0.014         # mostly on her right leg
	var shift:=Vector3(lean,-0.012+absf(sway)*0.002+breath*0.0015,drift*0.004)
	var turn:Array=[]
	turn.resize(rig.get_bone_count())
	var at:Array=[]
	at.resize(rig.get_bone_count())
	var legs:={}
	for side in ["Left","Right"]:
		legs[side]=[rig.find_bone(P+side+"UpLeg"),rig.find_bone(P+side+"Leg"),rig.find_bone(P+side+"Foot")]
	# Bones are stored parent-first, so each parent is posed before its child.
	for bone in rig.get_bone_count():
		var parent:=rig.get_bone_parent(bone)
		var base:Quaternion=turn[parent] if parent>=0 else Quaternion.IDENTITY
		at[bone]=rest[bone].origin+shift if parent<0 else at[parent]+base*(rest[bone].origin-rest[parent].origin)
		var q:=base
		var bone_name:=rig.get_bone_name(bone).trim_prefix(P)
		match bone_name:
			"Hips":q=_rot(Vector3.BACK,-1.8-sway*0.9)*_rot(Vector3.UP,-3.0+drift*1.2)
			"Spine":q=_rot(Vector3.BACK,1.2+sway*0.6)*base
			"Spine1":q=_rot(Vector3.RIGHT,-0.7*breath)*_rot(Vector3.BACK,0.7)*base
			"Spine2":q=_rot(Vector3.RIGHT,-1.0*breath)*_rot(Vector3.UP,2.0-drift*0.8)*base
			"Neck":q=_rot(Vector3.RIGHT,1.1*breath)*_rot(Vector3.UP,_glance(time)*0.35)*base
			"Head":
				q=_rot(Vector3.UP,_glance(time)*0.65)*_rot(Vector3.BACK,2.5+sin(cycle*2.0)*1.6) \
					*_rot(Vector3.RIGHT,1.5+sin(cycle*3.0+1.9)*1.0)*base
			"LeftShoulder":q=_rot(Vector3.BACK,-2.0+breath*1.1)*base
			"RightShoulder":q=_rot(Vector3.BACK,2.0-breath*1.1)*base
			"LeftArm":q=_aim(rig,rest,bone,base,Vector3(0.23+breath*0.008,-0.97,-0.02+drift*0.015))
			"RightArm":q=_aim(rig,rest,bone,base,Vector3(-0.21-breath*0.008,-0.975,-0.03-drift*0.012))
			"LeftForeArm":q=_aim(rig,rest,bone,base,Vector3(0.09,-0.97,0.21+drift*0.03))
			# Her right hand rests a little further forward than the left.
			"RightForeArm":q=_aim(rig,rest,bone,base,Vector3(-0.02,-0.93,0.36-drift*0.025))
			"LeftHand":q=_aim(rig,rest,bone,base,Vector3(0.01,-0.98,0.20+breath*0.025))
			"RightHand":q=_aim(rig,rest,bone,base,Vector3(0.07,-0.95,0.30-breath*0.025))
		for side in ["Left","Right"]:
			var leg:Array=legs[side]
			var mirror:float=1.0 if side=="Left" else -1.0
			# Rest feet are wide apart: bring them in, left foot slightly ahead.
			var foot:=Vector3(rest[leg[2]].origin.x-mirror*0.13,rest[leg[2]].origin.y,
				rest[leg[2]].origin.z+(0.075 if side=="Left" else -0.015))
			if bone==leg[0]:
				var knee:=_knee(at[bone],foot,rest[leg[1]].origin.distance_to(rest[leg[0]].origin),
					rest[leg[2]].origin.distance_to(rest[leg[1]].origin),Vector3(mirror*0.05,0,1.0))
				q=_aim(rig,rest,bone,base,knee-at[bone])
			elif bone==leg[1]:
				q=_aim(rig,rest,bone,base,foot-at[bone])
			elif bone==leg[2]:
				q=_rot(Vector3.UP,mirror*(1.0 if side=="Left" else 4.0))
		turn[bone]=q.normalized()
	return {"turn":turn,"shift":shift}

static func _rot(axis:Vector3,degrees:float)->Quaternion:
	return Quaternion(axis,deg_to_rad(degrees))

## Swing a bone so the line to its first child points along `direction`.
static func _aim(rig:Skeleton3D,rest:Array[Transform3D],bone:int,base:Quaternion,direction:Vector3)->Quaternion:
	var child:int=rig.get_bone_children(bone)[0]
	var current:=(base*(rest[child].origin-rest[bone].origin)).normalized()
	return Quaternion(current,direction.normalized())*base

## Two-bone leg solve: where the knee goes so the foot stays planted.
static func _knee(hip:Vector3,foot:Vector3,upper:float,lower:float,forward:Vector3)->Vector3:
	var line:=foot-hip
	var reach:=clampf(line.length(),absf(upper-lower)+0.001,upper+lower-0.001)
	var along:=(upper*upper-lower*lower+reach*reach)/(2.0*reach)
	var out:=sqrt(maxf(upper*upper-along*along,0.0))
	var axis:=line.normalized()
	var bend:=(forward-axis*forward.dot(axis)).normalized()
	return hip+axis*along+bend*out

## Head yaw in degrees: ahead, a look to one side, back, then the other side.
static func _glance(time:float)->float:
	var keys:=[[0.0,0.0],[2.4,0.0],[3.5,11.0],[5.2,11.0],[6.4,0.0],[8.2,0.0],[9.2,-8.0],[10.4,-8.0],[11.4,0.0],[LENGTH,0.0]]
	for i in range(1,keys.size()):
		if time<=keys[i][0]:
			return lerpf(keys[i-1][1],keys[i][1],smoothstep(keys[i-1][0],keys[i][0],time))
	return 0.0
