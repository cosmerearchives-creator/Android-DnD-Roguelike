extends RefCounted
## Builds idle, walk, attack and death clips for the supplied Giant Spider rig
## (assets-source/enemy_library/enemies/Giant Spider.glb). The model has no clips
## of its own and matches no other skeleton in the game. The GLB is only read.
##
## Eight legs of five bones hang from Bone_000, plus a three-bone abdomen.
## The spider faces +Z. Legs are listed front to back.

const BODY := "Bone_000"
const ABDOMEN := ["Bone_043", "Bone_042", "Bone_041"]
const RIGHT := [
	["Bone_020", "Bone_019", "Bone_018", "Bone_017", "Bone_016"],
	["Bone_035", "Bone_034", "Bone_033", "Bone_032", "Bone_031"],
	["Bone_005", "Bone_004", "Bone_003", "Bone_002", "Bone_001"],
	["Bone_030", "Bone_029", "Bone_028", "Bone_027", "Bone_026"]]
const LEFT := [
	["Bone_015", "Bone_014", "Bone_013", "Bone_012", "Bone_011"],
	["Bone_025", "Bone_024", "Bone_023", "Bone_022", "Bone_021"],
	["Bone_040", "Bone_039", "Bone_038", "Bone_037", "Bone_036"],
	["Bone_010", "Bone_009", "Bone_008", "Bone_007", "Bone_006"]]
const LENGTHS := {"idle": 3.0, "walk": 0.8, "attack": 1.0, "death": 1.4}
const LOOPING := ["idle", "walk"]
const FPS := 30.0

## Tracks are relative to the model root that holds the skeleton.
static func build(model: Node3D, skeleton: Skeleton3D) -> AnimationLibrary:
	var library := AnimationLibrary.new()
	for clip in LENGTHS:
		library.add_animation(clip, _clip(clip, model, skeleton))
	return library

static func _clip(clip: String, model: Node3D, skeleton: Skeleton3D) -> Animation:
	var anim := Animation.new()
	anim.length = LENGTHS[clip]
	anim.loop_mode = Animation.LOOP_LINEAR if clip in LOOPING else Animation.LOOP_NONE
	var path := str(model.get_path_to(skeleton))
	var turns := {}
	var moves := anim.add_track(Animation.TYPE_POSITION_3D)
	anim.track_set_path(moves, NodePath(path + ":" + BODY))
	var body := skeleton.find_bone(BODY)
	var frames := int(round(anim.length * FPS))
	for frame in frames + 1:
		var time := minf(frame / FPS, anim.length)
		var pose := _pose(clip, time / anim.length)
		_ground(skeleton, pose)
		anim.position_track_insert_key(moves, time, skeleton.get_bone_rest(body).origin + pose.offset)
		for bone_name: String in pose.turns:
			if not turns.has(bone_name):
				var track := anim.add_track(Animation.TYPE_ROTATION_3D)
				anim.track_set_path(track, NodePath(path + ":" + bone_name))
				turns[bone_name] = track
			anim.rotation_track_insert_key(turns[bone_name], time, _local(skeleton, bone_name, pose.turns[bone_name]))
	skeleton.reset_bone_poses()
	return anim

## Poses the skeleton, then raises or lowers each leg until its foot meets the
## ground: planted feet stay on it, and no other foot goes through it.
static func _ground(skeleton: Skeleton3D, pose: Dictionary) -> void:
	skeleton.reset_bone_poses()
	var body := skeleton.find_bone(BODY)
	skeleton.set_bone_pose_position(body, skeleton.get_bone_rest(body).origin + pose.offset)
	for bone_name: String in pose.turns:
		skeleton.set_bone_pose_rotation(skeleton.find_bone(bone_name), _local(skeleton, bone_name, pose.turns[bone_name]))
	for foot: Dictionary in pose.feet:
		var hip: String = foot.leg[0]
		var bone := skeleton.find_bone(hip)
		var tip := skeleton.find_bone(foot.leg[4])
		var ground: float = skeleton.get_bone_global_rest(tip).origin.y
		var base: Quaternion = pose.turns[hip]
		for step in 8:
			var height: float = skeleton.get_bone_global_pose(tip).origin.y
			if not foot.planted and height >= ground:
				break
			var reach: Vector3 = skeleton.get_bone_global_pose(tip).origin - skeleton.get_bone_global_pose(bone).origin
			var span := maxf(Vector2(reach.x, reach.z).length(), 0.2)
			base = Quaternion(foot.hinge, clampf((ground - height) / span, -0.5, 0.5)) * base
			skeleton.set_bone_pose_rotation(bone, _local(skeleton, hip, base))
		pose.turns[hip] = base

## Turns a rotation given in skeleton space into the bone's own pose rotation.
static func _local(skeleton: Skeleton3D, bone_name: String, turn: Quaternion) -> Quaternion:
	var bone := skeleton.find_bone(bone_name)
	var parent := skeleton.get_bone_parent(bone)
	var above := Quaternion.IDENTITY
	if parent >= 0:
		above = skeleton.get_bone_global_rest(parent).basis.get_rotation_quaternion()
	return (above.inverse() * turn * above * skeleton.get_bone_rest(bone).basis.get_rotation_quaternion()).normalized()

## One leg: swing is forwards(+)/back, lift raises it, fold bends the outer half down.
## Returns the axis the leg lifts around.
static func _leg(turns: Dictionary, leg: Array, side: float, index: int, swing: float, lift: float, fold: float) -> Vector3:
	var outward := Vector3(side, 0.0, [0.75, 0.1, -0.3, -0.75][index]).normalized()
	var hinge := outward.cross(Vector3.UP).normalized()
	turns[leg[0]] = Quaternion(Vector3.UP, -side * swing) * Quaternion(hinge, lift)
	turns[leg[2]] = Quaternion(hinge, -fold)
	return Quaternion(Vector3.UP, -side * swing) * hinge

static func _pose(clip: String, t: float) -> Dictionary:
	var turns := {}
	var offset := Vector3.ZERO
	var pitch := 0.0
	var abdomen := 0.0
	var feet: Array[Dictionary] = []
	match clip:
		"idle":
			offset.y = sin(t * TAU) * 0.018
			abdomen = sin(t * TAU) * 0.04
		"walk":
			offset.y = absf(sin(t * TAU * 2.0)) * 0.015
			abdomen = sin(t * TAU * 2.0) * 0.03
		"attack":
			var rear := _ease(t, 0.0, 0.4) - _ease(t, 0.5, 0.65)
			var bite := _ease(t, 0.5, 0.65) - _ease(t, 0.75, 1.0)
			pitch = -0.45 * rear + 0.15 * bite
			offset = Vector3(0.0, 0.12 * rear - 0.06 * bite, -0.1 * rear + 0.3 * bite)
		"death":
			var fall := _ease(t, 0.0, 0.55)
			var curl := _ease(t, 0.25, 1.0)
			offset.y = -0.38 * fall
			abdomen = 0.15 * fall
	for side_index in 2:
		var side := 1.0 if side_index == 0 else -1.0
		var legs: Array = RIGHT if side_index == 0 else LEFT
		for index in 4:
			var swing := 0.0
			var lift := 0.0
			var fold := 0.0
			match clip:
				"idle":
					# A slow twitch of one front leg.
					if side > 0.0 and index == 0:
						lift = 0.22 * (_ease(t, 0.55, 0.65) - _ease(t, 0.7, 0.85))
				"walk":
					# Alternating sets of four: the planted set pushes back while the other steps.
					var phase := fposmod(t + 0.5 * ((index + side_index) % 2), 1.0)
					if phase < 0.5:
						swing = lerpf(0.2, -0.2, phase * 2.0)
					else:
						var step := (phase - 0.5) * 2.0
						swing = lerpf(-0.2, 0.2, smoothstep(0.0, 1.0, step))
						lift = sin(step * PI) * 0.28
						fold = sin(step * PI) * 0.15
				"attack":
					var rear := _ease(t, 0.0, 0.4) - _ease(t, 0.5, 0.65)
					var bite := _ease(t, 0.5, 0.65) - _ease(t, 0.75, 1.0)
					if index == 0:
						lift = 0.85 * rear + 0.1 * bite
						swing = 0.25 * rear + 0.3 * bite
						fold = 0.3 * rear
				"death":
					var curl := _ease(t, 0.25, 1.0)
					lift = 0.55 * curl
					fold = 1.5 * curl
					swing = [-0.2, -0.05, 0.05, 0.2][index] * curl
			var hinge := _leg(turns, legs[index], side, index, swing, lift, fold)
			feet.append({"leg": legs[index], "hinge": hinge, "planted": lift < 0.01 and clip != "death"})
			# Planted legs undo the body's tilt so their feet stay down.
			if not (clip == "attack" and index == 0):
				turns[legs[index][0]] = Quaternion(Vector3.RIGHT, -pitch) * turns[legs[index][0]]
	turns[BODY] = Quaternion(Vector3.RIGHT, pitch)
	turns[ABDOMEN[0]] = Quaternion(Vector3.RIGHT, abdomen)
	return {"offset": offset, "turns": turns, "feet": feet}

static func _ease(t: float, from: float, to: float) -> float:
	return smoothstep(from, to, t)
