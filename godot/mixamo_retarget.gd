@tool
extends RefCounted
## Moves a Mixamo-named animation onto a rig with other bone names and a
## different resting pose (the Meshy rigs). Works in world rotations: each
## mapped bone turns by the same amount the source bone turned from its own
## rest pose. Neither the source nor the target file is modified.
const FPS:=30
## Mixamo bone -> the bone further along the same limb, to line the rest poses up.
const NEXT:={
	"Spine":"Spine1","Spine1":"Spine2","Spine2":"Neck","Neck":"Head",
	"LeftShoulder":"LeftArm","LeftArm":"LeftForeArm","LeftForeArm":"LeftHand","LeftHand":"LeftHandMiddle4",
	"RightShoulder":"RightArm","RightArm":"RightForeArm","RightForeArm":"RightHand","RightHand":"RightHandMiddle4",
	"LeftUpLeg":"LeftLeg","LeftLeg":"LeftFoot","LeftFoot":"LeftToeBase",
	"RightUpLeg":"RightLeg","RightLeg":"RightFoot","RightFoot":"RightToeBase"}

static func parents_first(rig:Skeleton3D)->PackedInt32Array:
	var order:=PackedInt32Array(rig.get_parentless_bones())
	var next:=0
	while next<order.size():
		order.append_array(rig.get_bone_children(order[next]))
		next+=1
	return order

## Transform of a skeleton relative to the top of its model.
static func offset(rig:Node3D,top:Node)->Transform3D:
	var result:=Transform3D.IDENTITY
	var node:Node=rig
	while node!=top and node is Node3D:
		result=(node as Node3D).transform*result
		node=node.get_parent()
	return result

static func find_bone(rig:Skeleton3D,part:String)->int:
	for prefix in ["mixamorig_","mixamorig:",""]:
		var found:=rig.find_bone(prefix+part)
		if found>=0:return found
	return -1

## map: Mixamo bone name -> bone name in `rig`. `in_place` keeps the hips from
## travelling (the game moves the creature). `source` may be null for a still pose.
## `copy`: bone name -> another bone of `rig` whose motion it repeats (a second
## hand on the same two-handed weapon).
static func convert(rig:Skeleton3D,rig_at:Transform3D,rig_path:String,from:Skeleton3D,from_at:Transform3D,
		source:Animation,map:Dictionary,loop:bool,in_place:bool,length:float=0.0,copy:Dictionary={})->Animation:
	var clip:=Animation.new()
	clip.length=source.length if source!=null else length
	clip.loop_mode=Animation.LOOP_LINEAR if loop else Animation.LOOP_NONE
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
	var drive:={}
	var align:={}
	for mixamo in map:
		var bone:=rig.find_bone(str(map[mixamo]))
		var other:=find_bone(from,str(mixamo))
		if bone<0 or other<0:continue
		drive[bone]=other
		align[bone]=Quaternion.IDENTITY
		var next_name:String=NEXT.get(mixamo,"")
		if next_name=="" or not map.has(next_name):continue
		var mine:=rig.find_bone(str(map[next_name]))
		var theirs:=find_bone(from,next_name)
		if mine<0 or theirs<0:continue
		var a:Vector3=to_model*(rig.get_bone_global_rest(mine).origin-rig.get_bone_global_rest(bone).origin)
		var b:Vector3=from_model*(from.get_bone_global_rest(theirs).origin-from.get_bone_global_rest(other).origin)
		if a.length()>0.001 and b.length()>0.001:align[bone]=Quaternion(a.normalized(),b.normalized())
	var twin:={}
	for name in copy:
		var mine:=rig.find_bone(str(name))
		var lead:=rig.find_bone(str(copy[name]))
		if mine>=0 and lead>=0:twin[mine]=lead
	var tracks:Array[int]=[]
	for bone in rig.get_bone_count():
		var track:=-1
		if drive.has(bone) or twin.has(bone):
			track=clip.add_track(Animation.TYPE_ROTATION_3D)
			clip.track_set_path(track,NodePath(rig_path+":"+rig.get_bone_name(bone)))
		tracks.append(track)
	var hips:=rig.find_bone(str(map["Hips"]))
	var their_hips:=find_bone(from,"Hips")
	var hips_track:=clip.add_track(Animation.TYPE_POSITION_3D)
	clip.track_set_path(hips_track,NodePath(rig_path+":"+rig.get_bone_name(hips)))
	var their_rest_hips:Vector3=from_at*from.get_bone_global_rest(their_hips).origin
	var scale:float=(rig_at*rig.get_bone_global_rest(hips).origin).y/maxf(their_rest_hips.y,0.01)
	var order:=parents_first(rig)
	var frames:=int(ceil(clip.length*FPS))
	for frame in frames+1:
		var time:=minf(clip.length,float(frame)/FPS)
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
		var done:=PackedByteArray()
		done.resize(rig.get_bone_count())
		var remaining:=order.size()
		var guard:=0
		while remaining>0 and guard<8:
			guard+=1
			for bone in order:
				if done[bone]==1:continue
				var parent:=rig.get_bone_parent(bone)
				if parent>=0 and done[parent]==0:continue
				if twin.has(bone) and done[twin[bone]]==0:continue
				var local_rest:=rig.get_bone_rest(bone).basis.get_rotation_quaternion()
				var q:Quaternion
				if twin.has(bone):
					var lead:int=twin[bone]
					q=(world[lead]*rest[lead].inverse())*rest[bone]
				elif drive.has(bone):
					var other:int=drive[bone]
					var now:Quaternion=from_model*posed[other].basis.orthonormalized().get_rotation_quaternion()
					var before:Quaternion=from_model*from.get_bone_global_rest(other).basis.orthonormalized().get_rotation_quaternion()
					q=now*before.inverse()*align[bone]*rest[bone]
				else:
					q=(world[parent] if parent>=0 else to_model)*local_rest
				world[bone]=q.normalized()
				if tracks[bone]>=0:
					var own:Quaternion=(world[parent] if parent>=0 else to_model).inverse()*world[bone]
					clip.rotation_track_insert_key(tracks[bone],time,own.normalized())
				done[bone]=1
				remaining-=1
		var move:Vector3=(from_at*posed[their_hips].origin-their_rest_hips)*scale if source!=null else Vector3.ZERO
		if in_place:
			move.x=0.0
			move.z=0.0
		var rest_origin:=rig.get_bone_rest(hips).origin
		clip.position_track_insert_key(hips_track,time,rest_origin+rig_at.basis.inverse()*move)
	return clip
