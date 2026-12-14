extends RefCounted
## An idle that breathes and looks about, for creatures supplied with only a still pose or none.
## Built while the game runs from a pose the creature already has; model files are not changed.
const LENGTH:=4.0
const KEYS:=24
const CACHE:="breathing_idles"
## Standing still, the legs come from the rest pose rather than from mid-stride.
const LEGS:=["Hips","UpLeg","Leg","Foot","Toe"]

## Replaces "Idle" on this player with a breathing one, posed from base_clip at base_time.
static func install(anim:AnimationPlayer,rig:Skeleton3D,base_clip:String,base_time:float=0.0,stand:bool=false)->void:
	if not is_instance_valid(anim) or rig==null or not anim.has_animation(base_clip):return
	var base:Animation=anim.get_animation(base_clip)
	if base.has_meta("breathing"):return
	var cache:Dictionary=Engine.get_meta(CACHE,{})
	var key:="%s|%d|%.2f|%s" % [base.resource_path if not base.resource_path.is_empty() else str(base.get_instance_id()),rig.get_bone_count(),base_time,stand]
	if not cache.has(key):
		cache[key]=_build(base,rig,base_time,stand)
		Engine.set_meta(CACHE,cache)
	# The imported library is shared between instances, so this one gets its own.
	var library:AnimationLibrary=anim.get_animation_library("").duplicate()
	if library.has_animation("Idle"):library.remove_animation("Idle")
	library.add_animation("Idle",cache[key])
	anim.remove_animation_library("")
	anim.add_animation_library("",library)

static func _is_leg(bone:String)->bool:
	for part:String in LEGS:
		if bone.ends_with(part) or bone.ends_with(part+"Base") or bone.ends_with(part+"_End"):
			return not bone.ends_with("ForeArm")
	return false

static func _build(base:Animation,rig:Skeleton3D,time:float,stand:bool)->Animation:
	var rig_path:=""
	var turns:={}
	var places:={}
	for track in base.get_track_count():
		var path:NodePath=base.track_get_path(track)
		if path.get_subname_count()==0:continue
		var bone:=str(path.get_concatenated_subnames())
		rig_path=str(path.get_concatenated_names())
		if base.track_get_type(track)==Animation.TYPE_ROTATION_3D:turns[bone]=base.rotation_track_interpolate(track,time)
		elif base.track_get_type(track)==Animation.TYPE_POSITION_3D:places[bone]=base.position_track_interpolate(track,time)
	var clip:=Animation.new()
	clip.length=LENGTH
	clip.loop_mode=Animation.LOOP_LINEAR
	clip.set_meta("breathing",true)
	var world:Array[Quaternion]=[]
	for index in rig.get_bone_count():
		var bone:=rig.get_bone_name(index)
		var resting:=stand and _is_leg(bone)
		var own:Quaternion=rig.get_bone_rest(index).basis.get_rotation_quaternion()
		if not resting:own=turns.get(bone,own)
		var parent:=rig.get_bone_parent(index)
		var whole:Quaternion=own if parent<0 else world[parent]*own
		world.append(whole)
		# [axis in the model's space, degrees, breaths per loop]
		var sway:Array=[]
		if bone.ends_with("Spine1") or bone.ends_with("Spine2"):sway=[Vector3.RIGHT,2.0,2.0]
		elif bone.ends_with("Head") :sway=[Vector3.UP,9.0,1.0]
		elif bone.ends_with("LeftArm"):sway=[Vector3.BACK,3.0,2.0]
		elif bone.ends_with("RightArm"):sway=[Vector3.BACK,-3.0,2.0]
		var track:=clip.add_track(Animation.TYPE_ROTATION_3D)
		clip.track_set_path(track,NodePath(rig_path+":"+bone))
		for frame in KEYS+1:
			var at:=float(frame)/KEYS
			var q:=own
			if not sway.is_empty():
				var axis:Vector3=(whole.inverse()*(sway[0] as Vector3)).normalized()
				q=own*Quaternion(axis,deg_to_rad(float(sway[1])*sin(TAU*float(sway[2])*at)))
			clip.rotation_track_insert_key(track,LENGTH*at,q.normalized())
		if places.has(bone) or (resting and parent<0):
			var spot:Vector3=rig.get_bone_rest(index).origin if resting else places[bone]
			var moved:=clip.add_track(Animation.TYPE_POSITION_3D)
			clip.track_set_path(moved,NodePath(rig_path+":"+bone))
			clip.position_track_insert_key(moved,0.0,spot)
	return clip
