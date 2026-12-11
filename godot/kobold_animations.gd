@tool
extends RefCounted
## Idle, Walk, Run and Attack for the kobold, generated on its supplied 35-bone
## rig, tail included. The skeleton, skin and rest pose are not modified.
## The model faces +Z; -X is the kobold's right.
const HELPERS:=preload("res://vae_idle.gd")
const FPS:=30
const LENGTHS:={"Idle":4.0,"Walk":0.64,"Run":0.46,"Attack":1.2}
## Supplied bone name -> body part.
const PARTS:={
	"Bone_000":"Hips","Bone_001":"Spine","Bone_006":"Chest","Bone_005":"Neck","Bone_028":"Head",
	"Bone_023":"RightShoulder","Bone_022":"RightArm","Bone_021":"RightForeArm","Bone_020":"RightHand",
	"Bone_027":"LeftShoulder","Bone_026":"LeftArm","Bone_025":"LeftForeArm","Bone_024":"LeftHand",
	"Bone_010":"RightUpLeg","Bone_009":"RightLeg","Bone_008":"RightFoot","Bone_007":"RightToe",
	"Bone_014":"LeftUpLeg","Bone_013":"LeftLeg","Bone_012":"LeftFoot","Bone_011":"LeftToe",
	"Bone_019":"Tail0","Bone_018":"Tail1","Bone_017":"Tail2","Bone_016":"Tail3","Bone_015":"Tail4"}

## Adds an AnimationPlayer called "KoboldAnimations" holding the four clips.
static func install(figure:Node3D)->AnimationPlayer:
	var rig:=figure.find_child("Skeleton3D",true,false) as Skeleton3D
	if rig==null or rig.find_bone("Bone_000")<0:return null
	var player:=AnimationPlayer.new()
	player.name="KoboldAnimations"
	figure.add_child(player)
	player.root_node=player.get_path_to(figure)
	var library:=AnimationLibrary.new()
	for clip in LENGTHS:library.add_animation(clip,_build(rig,str(figure.get_path_to(rig)),clip))
	player.add_animation_library("",library)
	return player

static func _build(rig:Skeleton3D,rig_path:String,kind:String)->Animation:
	var clip:=Animation.new()
	clip.length=LENGTHS[kind]
	clip.loop_mode=Animation.LOOP_NONE if kind=="Attack" else Animation.LOOP_LINEAR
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
	var frames:=int(round(clip.length*FPS))
	for frame in frames+1:
		var time:=clip.length*frame/frames
		var pose:=_pose(rig,rest,kind,time/clip.length)
		var turn:Array=pose.turn
		for bone in rig.get_bone_count():
			var parent:=rig.get_bone_parent(bone)
			var own:Quaternion=turn[bone]*rest[bone].basis.get_rotation_quaternion()
			if parent>=0:own=(turn[parent]*rest[parent].basis.get_rotation_quaternion()).inverse()*own
			clip.rotation_track_insert_key(tracks[bone],time,own.normalized())
		clip.position_track_insert_key(hips_track,time,rig.get_bone_rest(hips).origin+pose.shift)
	return clip

## Smoothly moves between [moment, value] keys; moments run 0 to 1.
static func _keys(t:float,keys:Array)->Variant:
	for i in range(1,keys.size()):
		if t<=keys[i][0]:
			return lerp(keys[i-1][1],keys[i][1],smoothstep(keys[i-1][0],keys[i][0],t))
	return keys.back()[1]

## One foot of a walking cycle: x = forward offset, y = height, z = toe pitch.
static func _step(phase:float,stride:float,lift:float,ground:float)->Vector3:
	var p:=fposmod(phase,1.0)
	if p<ground:return Vector3(lerpf(stride*0.5,-stride*0.5,p/ground),0,0)
	var s:=(p-ground)/(1.0-ground)
	return Vector3(lerpf(-stride*0.5,stride*0.5,smoothstep(0.0,1.0,s)),sin(s*PI)*lift,sin(s*PI)*28.0)

static func _pose(rig:Skeleton3D,rest:Array[Transform3D],kind:String,t:float)->Dictionary:
	var cycle:=TAU*t
	var moving:=kind=="Walk" or kind=="Run"
	var running:=kind=="Run"
	var shift:=Vector3.ZERO
	var lean:=0.0       # forward tip of the torso, degrees
	var twist:=0.0      # torso turn, positive toward its left
	var look:=0.0       # head turn
	var arm:={}         # side -> [upper arm direction, forearm direction]
	var feet:={}        # side -> Vector3(forward, up, toe pitch)
	for side in ["Left","Right"]:
		var m:float=1.0 if side=="Left" else -1.0
		feet[side]=Vector3.ZERO
		arm[side]=[Vector3(m*0.55,-0.82,0.08),Vector3(m*0.12,-0.62,0.77)]
	match kind:
		"Idle":
			var breath:=sin(cycle*2.0)
			shift=Vector3(sin(cycle)*0.008,-0.022+breath*0.004,0)
			lean=5.0+breath*1.2
			look=_keys(t,[[0.0,0.0],[0.2,0.0],[0.28,26.0],[0.45,26.0],[0.53,0.0],[0.68,0.0],[0.75,-22.0],[0.88,-22.0],[0.96,0.0],[1.0,0.0]])
			for side in ["Left","Right"]:
				var m:float=1.0 if side=="Left" else -1.0
				arm[side][1]=Vector3(m*0.06,-0.56+sin(cycle*3.0+m)*0.06,0.82)
		"Walk","Run":
			var stride:=0.30 if running else 0.22
			var ground:=0.42 if running else 0.6
			feet.Left=_step(t,stride,0.11 if running else 0.06,ground)
			feet.Right=_step(t+0.5,stride,0.11 if running else 0.06,ground)
			shift=Vector3(0 if running else sin(cycle)*0.012,
				(-0.058 if running else -0.040)+absf(sin(cycle+0.5))*(0.025 if running else 0.012),0.02 if running else 0.0)
			lean=24.0 if running else 11.0
			twist=sin(cycle)*(9.0 if running else 5.0)
			for side in ["Left","Right"]:
				var m:float=1.0 if side=="Left" else -1.0
				# Each arm swings opposite its own leg.
				var swing:float=-m*cos(cycle)
				arm[side]=[Vector3(m*0.42,-0.82,swing*(0.75 if running else 0.4)),
					Vector3(m*0.15,-0.45 if running else -0.75,0.75+swing*0.35 if running else 0.4+swing*0.4)]
		"Attack":
			# Rear back, rake the right claw across, settle.
			shift=_keys(t,[[0.0,Vector3(0,-0.022,0)],[0.28,Vector3(0,-0.045,-0.035)],[0.46,Vector3(0,-0.065,0.085)],[0.62,Vector3(0,-0.06,0.075)],[1.0,Vector3(0,-0.022,0)]])
			lean=_keys(t,[[0.0,5.0],[0.28,-8.0],[0.46,28.0],[0.62,24.0],[1.0,5.0]])
			twist=_keys(t,[[0.0,0.0],[0.28,-32.0],[0.46,34.0],[0.62,30.0],[1.0,0.0]])
			arm.Right=[_keys(t,[[0.0,Vector3(-0.55,-0.82,0.08)],[0.28,Vector3(-0.78,0.5,-0.38)],[0.38,Vector3(-0.75,0.35,0.55)],[0.46,Vector3(-0.1,-0.2,0.97)],[0.62,Vector3(0.12,-0.5,0.86)],[1.0,Vector3(-0.55,-0.82,0.08)]]),
				_keys(t,[[0.0,Vector3(-0.12,-0.62,0.77)],[0.28,Vector3(-0.3,0.93,0.2)],[0.38,Vector3(-0.2,0.35,0.9)],[0.46,Vector3(0.35,-0.15,0.92)],[0.62,Vector3(0.75,-0.4,0.52)],[1.0,Vector3(-0.12,-0.62,0.77)]])]
			arm.Left=[_keys(t,[[0.0,Vector3(0.55,-0.82,0.08)],[0.28,Vector3(0.45,-0.45,0.75)],[0.46,Vector3(0.75,-0.45,-0.5)],[0.62,Vector3(0.72,-0.5,-0.45)],[1.0,Vector3(0.55,-0.82,0.08)]]),
				_keys(t,[[0.0,Vector3(0.12,-0.62,0.77)],[0.28,Vector3(-0.1,0.1,0.99)],[0.46,Vector3(0.3,-0.6,0.2)],[1.0,Vector3(0.12,-0.62,0.77)]])]
	var turn:Array=[]
	turn.resize(rig.get_bone_count())
	var at:Array=[]
	at.resize(rig.get_bone_count())
	var index:={}
	for bone in rig.get_bone_count():index[PARTS.get(rig.get_bone_name(bone),"")]=bone
	# Parents come before children, so each parent is posed first.
	for bone in rig.get_bone_count():
		var parent:=rig.get_bone_parent(bone)
		var base:Quaternion=turn[parent] if parent>=0 else Quaternion.IDENTITY
		at[bone]=rest[bone].origin+shift if parent<0 else at[parent]+base*(rest[bone].origin-rest[parent].origin)
		var q:=base
		var part:String=PARTS.get(rig.get_bone_name(bone),"")
		match part:
			"Hips":q=HELPERS._rot(Vector3.UP,twist*0.25)
			"Spine":q=HELPERS._rot(Vector3.UP,twist*0.55)*HELPERS._rot(Vector3.RIGHT,lean*0.6)
			"Chest":q=HELPERS._rot(Vector3.UP,twist)*HELPERS._rot(Vector3.RIGHT,lean)
			# The head stays level and keeps watching ahead.
			"Neck":q=HELPERS._rot(Vector3.UP,twist*0.45+look*0.4)*HELPERS._rot(Vector3.RIGHT,lean*0.45)
			"Head":q=HELPERS._rot(Vector3.UP,twist*0.2+look)*HELPERS._rot(Vector3.RIGHT,lean*0.15)
			"LeftArm":q=HELPERS._aim(rig,rest,bone,base,arm.Left[0])
			"RightArm":q=HELPERS._aim(rig,rest,bone,base,arm.Right[0])
			"LeftForeArm":q=HELPERS._aim(rig,rest,bone,base,arm.Left[1])
			"RightForeArm":q=HELPERS._aim(rig,rest,bone,base,arm.Right[1])
		if part.begins_with("Tail"):
			var i:=int(part.substr(4))
			var side_to_side:=0.0
			var up_down:=0.0
			match kind:
				"Idle":
					side_to_side=sin(cycle*2.0-i*0.8)*(5.0+i*1.5)
					up_down=sin(cycle-i*0.5)*2.0
				"Walk":
					side_to_side=sin(cycle-i*0.7)*(7.0+i*2.0)
					up_down=sin(cycle*2.0-i*0.6)*2.5
				"Run":
					side_to_side=sin(cycle-i*0.7)*(4.0+i)
					up_down=(6.0 if i<2 else 3.0)+sin(cycle*2.0-i*0.8)*4.0
				"Attack":
					side_to_side=_keys(clampf(t-i*0.04,0.0,1.0),[[0.0,0.0],[0.28,14.0],[0.5,-20.0],[0.75,6.0],[1.0,0.0]])
			# Each segment bends a little further than the one before it.
			if i==0:q=HELPERS._rot(Vector3.UP,-twist*0.5+side_to_side)*HELPERS._rot(Vector3.RIGHT,up_down+(10.0 if running else 0.0))
			else:q=HELPERS._rot(Vector3.UP,side_to_side)*HELPERS._rot(Vector3.RIGHT,up_down)*base
		for side in ["Left","Right"]:
			if not index.has(side+"UpLeg"):continue
			var leg:=[index[side+"UpLeg"],index[side+"Leg"],index[side+"Foot"]]
			var m:float=1.0 if side=="Left" else -1.0
			var step:Vector3=feet[side]
			var foot:Vector3=rest[leg[2]].origin+Vector3(-m*0.025,step.y,step.x)
			if kind=="Attack" and side=="Left":
				foot+=_keys(t,[[0.0,Vector3.ZERO],[0.28,Vector3.ZERO],[0.46,Vector3(0,0,0.09)],[0.7,Vector3(0,0,0.09)],[1.0,Vector3.ZERO]])
			if bone==leg[0]:
				# The knee points forward and slightly out.
				var knee:Vector3=HELPERS._knee(at[bone],foot,rest[leg[1]].origin.distance_to(rest[leg[0]].origin),
					rest[leg[2]].origin.distance_to(rest[leg[1]].origin),Vector3(m*0.25,0,1.0))
				q=HELPERS._aim(rig,rest,bone,base,knee-at[bone])
			elif bone==leg[1]:
				q=HELPERS._aim(rig,rest,bone,base,foot-at[bone])
			elif bone==leg[2]:
				q=HELPERS._rot(Vector3.RIGHT,step.z)
		turn[bone]=q.normalized()
	return {"turn":turn,"shift":shift}
