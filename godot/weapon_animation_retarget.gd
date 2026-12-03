extends RefCounted
## Validated, NON-DESTRUCTIVE 66 -> 82 original Mixamo bone-map bridge.
## The original 82 male skeleton, 16 auxiliary bones, imported skin and all
## 19 original authored clips remain complete, unmodified resources.
const SHARED=preload("res://humanoid_shared_animations.gd")
const MALE_SOURCE := "res://assets/male_no_race_base.glb"
const EXPECTED_MALE_BONES=82
const EXPECTED_SOURCE_BONES=66
const EXPECTED_EXTRA_BONES=16
const QUAD_BODY_PATHS := [
	"res://assets/female_topology_quad.glb",
	"res://assets/male_topology_quad.glb",
]

static func male_compatible(target:Skeleton3D)->bool:
	if target==null or target.get_bone_count()!=EXPECTED_MALE_BONES:return false
	var source := load(MALE_SOURCE) as PackedScene
	if source == null: return false
	var instance:Node3D=source.instantiate()
	var reference:=SHARED.find_skeleton(instance)
	if reference==null or reference.get_bone_count()!=target.get_bone_count():
		instance.free()
		return false
	for index in range(reference.get_bone_count()):
		if reference.get_bone_name(index)!=target.get_bone_name(index):
			instance.free()
			return false
		if reference.get_bone_parent(index)!=target.get_bone_parent(index):
			instance.free()
			return false
		if not reference.get_bone_rest(index).is_equal_approx(target.get_bone_rest(index)):
			instance.free()
			return false
	instance.free()
	return true

static func _missing_finger(bone_name: String) -> bool:
	var canonical := SHARED._source_bone_name(bone_name)
	for side in ["Left", "Right"]:
		for finger in ["Thumb", "Index", "Middle", "Ring", "Pinky"]:
			if canonical.begins_with(side + "Hand" + finger):
				return canonical.right(1) in ["1", "2", "3", "4"]
	return false

static func retarget_all(source:Skeleton3D,target:Skeleton3D,authored:AnimationPlayer,model:Node3D)->AnimationLibrary:
	if source==null or target==null or authored==null:return null
	var quad_body := model.scene_file_path in QUAD_BODY_PATHS and target.get_bone_count() == 28
	if not quad_body and not male_compatible(target):return null
	if source.get_bone_count()!=EXPECTED_SOURCE_BONES:return null
	var map:Dictionary=SHARED._build_mapping(source,target)
	var validation:Dictionary=SHARED.validate_humanoid(source,target,map)
	if not validation.valid:return null
	if not quad_body and (map.size()!=EXPECTED_SOURCE_BONES or int(validation.fingers)!=40):return null
	var destination_path:String=str(model.get_path_to(target))
	var output:=AnimationLibrary.new()
	for clip_name in authored.get_animation_list():
		var original:Animation=authored.get_animation(clip_name)
		var copied:=Animation.new()
		copied.length=original.length
		copied.step=original.step
		copied.loop_mode=original.loop_mode
		var omitted_fingers := 0
		for track_id in range(original.get_track_count()):
			var original_path:NodePath=original.track_get_path(track_id)
			if original_path.get_subname_count()!=1:return null
			var bone_name:=String(original_path.get_subname(0))
			if not map.has(bone_name):
				if not quad_body or not _missing_finger(bone_name):return null
				omitted_fingers += 1
				continue
			var kind:Animation.TrackType=original.track_get_type(track_id)
			# Do not silently discard or reinterpret any authored animation track.
			if kind not in [Animation.TYPE_ROTATION_3D,Animation.TYPE_POSITION_3D,Animation.TYPE_SCALE_3D]:return null
			var src_idx:int=map[bone_name][0]
			var dst_idx:int=map[bone_name][1]
			var source_rest:Transform3D=source.get_bone_rest(src_idx)
			var target_rest:Transform3D=target.get_bone_rest(dst_idx)
			var src_global:Quaternion=source.get_bone_global_rest(src_idx).basis.get_rotation_quaternion().normalized()
			var dst_global:Quaternion=target.get_bone_global_rest(dst_idx).basis.get_rotation_quaternion().normalized()
			var src_local:Quaternion=source_rest.basis.get_rotation_quaternion().normalized()
			var dst_local:Quaternion=target_rest.basis.get_rotation_quaternion().normalized()
			var id:int=copied.add_track(kind)
			copied.track_set_path(id,NodePath(destination_path+":"+target.get_bone_name(dst_idx)))
			copied.track_set_interpolation_type(id,original.track_get_interpolation_type(track_id))
			copied.track_set_enabled(id,original.track_is_enabled(track_id))
			for k in range(original.track_get_key_count(track_id)):
				var value:Variant=original.track_get_key_value(track_id,k)
				match kind:
					Animation.TYPE_ROTATION_3D:
						var relative:Quaternion=src_local.inverse()*(value as Quaternion)
						var relative_world:Quaternion=src_global*relative*src_global.inverse()
						value=(dst_local*(dst_global.inverse()*relative_world*dst_global)).normalized()
					Animation.TYPE_POSITION_3D:
						var delta:Vector3=(value as Vector3)-source_rest.origin
						# Original movement controller drives world-space locomotion;
						# retain all authored position tracks, but zero pelvis travel.
						if bone_name.ends_with("Hips"):
							delta.x=0.0
							delta.z=0.0
						value=target_rest.origin+delta
					Animation.TYPE_SCALE_3D:
						var source_scale:Vector3=source_rest.basis.get_scale()
						var target_scale:Vector3=target_rest.basis.get_scale()
						var authored_scale:Vector3=value as Vector3
						value=Vector3(
							target_scale.x*authored_scale.x/maxf(source_scale.x,0.0001),
							target_scale.y*authored_scale.y/maxf(source_scale.y,0.0001),
							target_scale.z*authored_scale.z/maxf(source_scale.z,0.0001))
				copied.track_insert_key(id,original.track_get_key_time(track_id,k),value,original.track_get_key_transition(track_id,k))
		if copied.get_track_count()+omitted_fingers!=original.get_track_count():return null
		output.add_animation(clip_name,copied)
	if output.get_animation_list().size()!=authored.get_animation_list().size():return null
	return output
