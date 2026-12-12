@tool
extends RefCounted
## Moves the current gnome's own animations onto the rigged-staff gnome. Her
## staff is part of that skeleton, so it follows her right hand exactly.
## Neither supplied model, skeleton or animation file is modified.
const SOURCE:="res://assets/origin_preview_local/unknown_gnome_grip.glb"
## Her standing idle: the supplied animation set every character shares.
const IDLE_SOURCE:="res://assets/animation_set_1/animation_set_1.glb"
const CLIPS:=["Walking","Running","Attack","spear_stab","Left_Hand_Staff_Casting"]
const LOOPING:=["Walking","Running","Idle"]
const FPS:=30
const STAFF_BONE:="Bone_023"
const STAFF_BOTTOM_BONE:="Bone_054"
const FLOOR_GAP:=0.01
## Carved pieces of the staff head that arrive linked to her hand.
const STAFF_HEAD:=["Bone_026","Bone_029","Bone_032","Bone_035","Bone_038"]
## New bone -> [current gnome bone, next bone along the limb (for pose matching)].
const MAP:={
	"Bone_000":["Hips",""],"Bone_003":["Spine","Bone_002"],"Bone_002":["Spine1","Bone_001"],
	"Bone_001":["Spine2","Bone_021"],"Bone_021":["Neck","Bone_020"],"Bone_020":["Head",""],
	"Bone_015":["RightShoulder","Bone_014"],"Bone_014":["RightArm","Bone_013"],
	"Bone_013":["RightForeArm","Bone_012"],"Bone_012":["RightHand",""],
	"Bone_019":["LeftShoulder","Bone_018"],"Bone_018":["LeftArm","Bone_017"],
	"Bone_017":["LeftForeArm","Bone_016"],"Bone_016":["LeftHand","Bone_041"],
	"Bone_007":["RightUpLeg","Bone_006"],"Bone_006":["RightLeg","Bone_005"],
	"Bone_005":["RightFoot","Bone_004"],"Bone_004":["RightToeBase",""],
	"Bone_011":["LeftUpLeg","Bone_010"],"Bone_010":["LeftLeg","Bone_009"],
	"Bone_009":["LeftFoot","Bone_008"],"Bone_008":["LeftToeBase",""]}
## Where each limb of the current gnome points, for the same pose matching.
const NEXT:={
	"Spine":"Spine1","Spine1":"Spine2","Spine2":"Neck","Neck":"Head",
	"RightShoulder":"RightArm","RightArm":"RightForeArm","RightForeArm":"RightHand",
	"LeftShoulder":"LeftArm","LeftArm":"LeftForeArm","LeftForeArm":"LeftHand","LeftHand":"LeftHandMiddle4",
	"RightUpLeg":"RightLeg","RightLeg":"RightFoot","RightFoot":"RightToeBase",
	"LeftUpLeg":"LeftLeg","LeftLeg":"LeftFoot","LeftFoot":"LeftToeBase"}
static var _cache:AnimationLibrary

## Adds an AnimationPlayer called "GnomeStaffAnimations".
static func install(figure:Node3D)->AnimationPlayer:
	var rig:=figure.find_child("Skeleton3D",true,false) as Skeleton3D
	if rig==null or rig.find_bone("Bone_000")<0:return null
	prepare(rig)
	if _cache==null:_cache=_build_all(figure,rig)
	if _cache==null:return null
	var player:=AnimationPlayer.new()
	player.name="GnomeStaffAnimations"
	figure.add_child(player)
	player.root_node=player.get_path_to(figure)
	player.add_animation_library("",_cache)
	return player

## Links the whole staff head to the staff bone, without moving anything.
static func prepare(rig:Skeleton3D)->void:
	var staff:=rig.find_bone(STAFF_BONE)
	for name in STAFF_HEAD:
		var bone:=rig.find_bone(name)
		if bone<0 or rig.get_bone_parent(bone)==staff:continue
		var held:=rig.get_bone_global_rest(bone)
		rig.set_bone_parent(bone,staff)
		rig.set_bone_rest(bone,rig.get_bone_global_rest(staff).affine_inverse()*held)
		rig.reset_bone_pose(bone)

## Bone indices with every parent ahead of its children.
static func _parents_first(rig:Skeleton3D)->PackedInt32Array:
	var order:=PackedInt32Array(rig.get_parentless_bones())
	var next:=0
	while next<order.size():
		order.append_array(rig.get_bone_children(order[next]))
		next+=1
	return order

## Transform of a skeleton relative to the top of its model.
static func _offset(rig:Node3D,top:Node)->Transform3D:
	var result:=Transform3D.IDENTITY
	var node:Node=rig
	while node!=top and node is Node3D:
		result=(node as Node3D).transform*result
		node=node.get_parent()
	return result

static func _find(rig:Skeleton3D,part:String)->int:
	for prefix in ["mixamorig_","mixamorig:",""]:
		var found:=rig.find_bone(prefix+part)
		if found>=0:return found
	return -1

static func _build_all(figure:Node3D,rig:Skeleton3D)->AnimationLibrary:
	var model:Node3D=(load(SOURCE) as PackedScene).instantiate()
	var from:=model.find_child("Skeleton3D",true,false) as Skeleton3D
	var animator:=model.find_child("AnimationPlayer",true,false) as AnimationPlayer
	if from==null or animator==null:
		model.free()
		return null
	var library:=AnimationLibrary.new()
	var path:=str(figure.get_path_to(rig))
	for clip in CLIPS:
		if animator.has_animation(clip):
			library.add_animation(clip,_convert(rig,_offset(rig,figure),path,from,_offset(from,model),animator.get_animation(clip),clip))
	var calm:Node3D=(load(IDLE_SOURCE) as PackedScene).instantiate()
	var calm_rig:=calm.find_child("Skeleton3D",true,false) as Skeleton3D
	library.add_animation("Idle",_convert(rig,_offset(rig,figure),path,calm_rig,_offset(calm_rig,calm),(calm.find_child("AnimationPlayer",true,false) as AnimationPlayer).get_animation("Idle_4"),"Idle"))
	calm.free()
	model.free()
	return library

static func _convert(rig:Skeleton3D,rig_at:Transform3D,rig_path:String,from:Skeleton3D,from_at:Transform3D,source:Animation,clip_name:String)->Animation:
	var clip:=Animation.new()
	clip.length=source.length if source!=null else 4.0
	clip.loop_mode=Animation.LOOP_LINEAR if clip_name in LOOPING else Animation.LOOP_NONE
	var rot_tracks:={}
	var pos_tracks:={}
	if source!=null:
		for track in source.get_track_count():
			var track_path:=source.track_get_path(track)
			if track_path.get_subname_count()==0:continue
			var bone:=from.find_bone(str(track_path.get_subname(0)))
			if bone<0:continue
			if source.track_get_type(track)==Animation.TYPE_ROTATION_3D:rot_tracks[bone]=track
			elif source.track_get_type(track)==Animation.TYPE_POSITION_3D:pos_tracks[bone]=track
	var to_model:=rig_at.basis.orthonormalized().get_rotation_quaternion()
	var from_model:=from_at.basis.orthonormalized().get_rotation_quaternion()
	var rest:Array[Quaternion]=[]
	for bone in rig.get_bone_count():
		rest.append(to_model*rig.get_bone_global_rest(bone).basis.get_rotation_quaternion())
	# Which current-gnome bone drives each new bone, and the turn that makes
	# the T-pose limb line up with that gnome's lowered arms.
	var drive:={}
	var align:={}
	for bone in rig.get_bone_count():
		var entry:Array=MAP.get(rig.get_bone_name(bone),[])
		if entry.is_empty():continue
		var other:=_find(from,entry[0])
		if other<0:continue
		drive[bone]=other
		align[bone]=Quaternion.IDENTITY
		# The right hand is left unaligned so the fist and staff stay as built.
		if entry[1]=="" or entry[0]=="RightHand":continue
		var mine:=rig.find_bone(entry[1])
		var theirs:=_find(from,NEXT.get(entry[0],""))
		if mine<0 or theirs<0:continue
		var a:Vector3=to_model*(rig.get_bone_global_rest(mine).origin-rig.get_bone_global_rest(bone).origin)
		var b:Vector3=from_model*(from.get_bone_global_rest(theirs).origin-from.get_bone_global_rest(other).origin)
		align[bone]=Quaternion(a.normalized(),b.normalized())
	var tracks:Array[int]=[]
	for bone in rig.get_bone_count():
		var track:=clip.add_track(Animation.TYPE_ROTATION_3D)
		clip.track_set_path(track,NodePath(rig_path+":"+rig.get_bone_name(bone)))
		tracks.append(track)
	var hips:=rig.find_bone("Bone_000")
	var their_hips:=_find(from,"Hips")
	var hips_track:=clip.add_track(Animation.TYPE_POSITION_3D)
	clip.track_set_path(hips_track,NodePath(rig_path+":Bone_000"))
	var their_rest_hips:Vector3=from_at*from.get_bone_global_rest(their_hips).origin
	var scale:float=(rig_at*rig.get_bone_global_rest(hips).origin).y/maxf(their_rest_hips.y,0.01)
	var staff:=rig.find_bone(STAFF_BONE)
	var hand:=rig.get_bone_parent(staff)
	var tip_bone:=rig.find_bone(STAFF_BOTTOM_BONE)
	var origins:Array[Vector3]=[]
	for bone in rig.get_bone_count():origins.append(rig_at*rig.get_bone_global_rest(bone).origin)
	# The bottom point of the staff sits at floor height in the rest pose.
	var tip_rest:=Vector3(origins[tip_bone].x,0.0,origins[tip_bone].z)
	var lifts:Array=[] # [time, offset along the staff, hand rotation]
	var order:=_parents_first(rig)
	var frames:=int(ceil(clip.length*FPS))
	for frame in frames+1:
		var time:=minf(clip.length,float(frame)/FPS)
		# Pose the current gnome at this moment.
		var posed:Array[Transform3D]=[]
		for bone in from.get_bone_count():
			var local:=from.get_bone_rest(bone)
			var q:=local.basis.get_rotation_quaternion()
			var origin:=local.origin
			if source!=null and rot_tracks.has(bone):q=source.rotation_track_interpolate(rot_tracks[bone],time)
			if source!=null and pos_tracks.has(bone):origin=source.position_track_interpolate(pos_tracks[bone],time)
			var full:=Transform3D(Basis(q).scaled(local.basis.get_scale()),origin)
			var parent:=from.get_bone_parent(bone)
			posed.append(posed[parent]*full if parent>=0 else full)
		var world:Array[Quaternion]=[]
		world.resize(rig.get_bone_count())
		var breath:=sin(TAU*time/clip.length*2.0) if source==null else 0.0
		for bone in order:
			var parent:=rig.get_bone_parent(bone)
			var local_rest:=rig.get_bone_rest(bone).basis.get_rotation_quaternion()
			var q:Quaternion
			if drive.has(bone):
				var other:int=drive[bone]
				var now:Quaternion=from_model*posed[other].basis.orthonormalized().get_rotation_quaternion()
				var before:Quaternion=from_model*from.get_bone_global_rest(other).basis.orthonormalized().get_rotation_quaternion()
				q=now*before.inverse()*align[bone]*rest[bone]
				if rig.get_bone_name(bone) in ["Bone_002","Bone_001"]:q=Quaternion(Vector3.RIGHT,deg_to_rad(-0.8*breath))*q
			else:
				q=(world[parent] if parent>=0 else to_model)*local_rest
			world[bone]=q.normalized()
			var own:Quaternion=(world[parent] if parent>=0 else to_model).inverse()*world[bone]
			clip.rotation_track_insert_key(tracks[bone],time,own.normalized())
		var move:Vector3=(from_at*posed[their_hips].origin-their_rest_hips)*scale
		# Walking and running stay on the spot; the game moves the character.
		if clip_name in LOOPING:
			move.x=0.0
			move.z=0.0
		if source==null:move.y=breath*0.003
		var rest_origin:=rig.get_bone_rest(hips).origin
		clip.position_track_insert_key(hips_track,time,rest_origin+rig_at.basis.inverse()*move)
		# Where the bottom of the staff ends up this frame.
		var at:Array[Vector3]=[]
		at.resize(rig.get_bone_count())
		for bone in order:
			var parent:=rig.get_bone_parent(bone)
			at[bone]=origins[bone]+move if parent<0 else at[parent]+(world[parent]*rest[parent].inverse())*(origins[bone]-origins[parent])
		var turn:Quaternion=world[staff]*rest[staff].inverse()
		var along:Vector3=turn*Vector3.UP
		var bottom:Vector3=at[staff]+turn*(tip_rest-origins[staff])
		var lift:=Vector3.ZERO
		if bottom.y<FLOOR_GAP and along.y>0.5:lift=along*((FLOOR_GAP-bottom.y)/along.y)
		lifts.append([time,lift.length(),world[hand]])
	# Loops hold one grip height so the staff does not slide in her hand.
	var steady:=0.0
	if clip_name in LOOPING:
		for entry in lifts:steady=maxf(steady,entry[1])
	var staff_track:=clip.add_track(Animation.TYPE_POSITION_3D)
	clip.track_set_path(staff_track,NodePath(rig_path+":"+STAFF_BONE))
	var staff_rest:=rig.get_bone_rest(staff).origin
	for entry in lifts:
		var amount:float=steady if clip_name in LOOPING else entry[1]
		var held:Quaternion=entry[2]
		var along:Vector3=(held*rest[hand].inverse())*Vector3.UP
		clip.position_track_insert_key(staff_track,entry[0],staff_rest+held.inverse()*(along*amount))
	return clip
