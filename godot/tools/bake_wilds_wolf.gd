extends SceneTree
## The supplied wolf has idles but no walk. Builds wolf_playable.scn with the tiger's walk moved
## onto it: the two rigs share most bone names. Both .glb files are only read.
##   godot --headless --path . -s tools/bake_wilds_wolf.gd
const FOLDER:="res://assets/wilds_wolf/"
const TIGER_WALK:="leopard_walk_forward"
const FPS:=30.0
const HIPS:="spine_01"
## Wolf bone -> tiger bone, where they are not simply the same name. The tiger's hind leg has one
## more joint than the wolf's.
const REAR:={"rearLeg_01":"rearLeg_01","rearLeg_02":"rearLeg_02","rearFoot_01":"rearLeg_03","rearFoot_02":"rearFoot_01"}

func _init()->void:_run.call_deferred()

## "frontLeg.R_01" may come out of an import as "frontLeg_R_01"; compare without the difference.
func _plain(name:String)->String:
	return name.replace(".","_")

func _bones(rig:Skeleton3D)->Dictionary:
	var out:={}
	for bone in rig.get_bone_count():out[_plain(rig.get_bone_name(bone))]=bone
	return out

func _run()->void:
	var path:=OS.get_environment("TIGER")
	if path=="":path=ProjectSettings.globalize_path("res://").path_join("../assets-source/enemy_library/enemies/Tiger.glb")
	var document:=GLTFDocument.new()
	var state:=GLTFState.new()
	if document.append_from_file(path,state)!=OK:
		push_error("cannot read "+path)
		quit(1)
		return
	var tiger:Node3D=document.generate_scene(state)
	var from:=tiger.find_child("Skeleton3D",true,false) as Skeleton3D
	var walk:=(tiger.find_child("AnimationPlayer",true,false) as AnimationPlayer).get_animation(TIGER_WALK)
	var model:Node3D=(load(FOLDER+"wolf.glb") as PackedScene).instantiate()
	var rig:=model.find_child("Skeleton3D",true,false) as Skeleton3D
	var player:=model.find_child("AnimationPlayer",true,false) as AnimationPlayer
	var library:=player.get_animation_library("").duplicate() as AnimationLibrary
	for clip_name in library.get_animation_list():
		var clip:=library.get_animation(clip_name).duplicate(true) as Animation
		clip.loop_mode=Animation.LOOP_NONE if clip_name=="wolf_dead" else Animation.LOOP_LINEAR
		library.remove_animation(clip_name)
		library.add_animation(clip_name,clip)
	library.add_animation("walk",_convert(rig,_offset(rig,model),str(model.get_path_to(rig)),from,_offset(from,tiger),walk))
	player.remove_animation_library("")
	player.add_animation_library("",library)
	_own(model,model)
	model.name="Wolf"
	model.scene_file_path=""
	var packed:=PackedScene.new()
	packed.pack(model)
	var saved:=ResourceSaver.save(packed,FOLDER+"wolf_playable.scn",ResourceSaver.FLAG_COMPRESS)
	print("BAKE wolf ",saved," bones ",_bones(rig).keys().slice(0,6)," clips ",library.get_animation_list())
	tiger.free()
	model.free()
	quit(saved)

func _offset(node:Node,top:Node)->Transform3D:
	var result:=Transform3D.IDENTITY
	while node!=top and node is Node3D:
		result=(node as Node3D).transform*result
		node=node.get_parent()
	return result

## Each wolf bone points the way the matching tiger bone points, frame by frame.
func _convert(rig:Skeleton3D,rig_at:Transform3D,rig_path:String,from:Skeleton3D,from_at:Transform3D,source:Animation)->Animation:
	var mine:=_bones(rig)
	var theirs:=_bones(from)
	var match_of:={}
	for name:String in mine:
		if name.begins_with("tail"):continue
		var other:=name
		if name.begins_with("rear"):
			var side:="_L_" if "_L_" in name else "_R_"
			var plain:=name.replace(side,"_")
			other=str(REAR[plain]).replace("_0",side+"0")
		if theirs.has(other):match_of[mine[name]]=theirs[other]
	var to_model:=rig_at.basis.orthonormalized().get_rotation_quaternion()
	var from_model:=from_at.basis.orthonormalized().get_rotation_quaternion()
	# Lines the two resting poses up, limb by limb.
	var align:={}
	for bone:int in match_of:
		align[bone]=Quaternion.IDENTITY
		for child in rig.get_bone_children(bone):
			if not match_of.has(child):continue
			var a:Vector3=to_model*(rig.get_bone_global_rest(child).origin-rig.get_bone_global_rest(bone).origin)
			var b:Vector3=from_model*(from.get_bone_global_rest(match_of[child]).origin-from.get_bone_global_rest(match_of[bone]).origin)
			if a.length()>0.001 and b.length()>0.001:align[bone]=Quaternion(a.normalized(),b.normalized())
			break
	var rotations:={}
	var positions:={}
	for track in source.get_track_count():
		if source.track_get_path(track).get_subname_count()==0:continue
		var bone:=from.find_bone(str(source.track_get_path(track).get_subname(0)))
		if bone<0:continue
		if source.track_get_type(track)==Animation.TYPE_ROTATION_3D:rotations[bone]=track
		elif source.track_get_type(track)==Animation.TYPE_POSITION_3D:positions[bone]=track
	var clip:=Animation.new()
	clip.length=source.length
	clip.loop_mode=Animation.LOOP_LINEAR
	var tracks:={}
	for bone:int in match_of:
		tracks[bone]=clip.add_track(Animation.TYPE_ROTATION_3D)
		clip.track_set_path(tracks[bone],NodePath(rig_path+":"+rig.get_bone_name(bone)))
	var hips:int=mine[HIPS]
	var their_hips:int=theirs[HIPS]
	var moves:=clip.add_track(Animation.TYPE_POSITION_3D)
	clip.track_set_path(moves,NodePath(rig_path+":"+rig.get_bone_name(hips)))
	var order:=Array(rig.get_parentless_bones())
	var next:=0
	while next<order.size():
		order.append_array(rig.get_bone_children(order[next]))
		next+=1
	for frame in int(ceil(source.length*FPS))+1:
		var time:=minf(source.length,frame/FPS)
		var posed:Array[Transform3D]=[]
		posed.resize(from.get_bone_count())
		var waiting:=Array(from.get_parentless_bones())
		while not waiting.is_empty():
			var bone:int=waiting.pop_front()
			var local:=from.get_bone_rest(bone)
			var turn:=local.basis.get_rotation_quaternion()
			var origin:=local.origin
			if rotations.has(bone):turn=source.rotation_track_interpolate(rotations[bone],time)
			if positions.has(bone):origin=source.position_track_interpolate(positions[bone],time)
			var full:=Transform3D(Basis(turn).scaled(local.basis.get_scale()),origin)
			var parent:=from.get_bone_parent(bone)
			posed[bone]=posed[parent]*full if parent>=0 else full
			waiting.append_array(from.get_bone_children(bone))
		var world:={}
		for bone:int in order:
			var parent:=rig.get_bone_parent(bone)
			var above:Quaternion=world[parent] if parent>=0 else to_model
			var turn:Quaternion=above*rig.get_bone_rest(bone).basis.get_rotation_quaternion()
			if match_of.has(bone):
				var other:int=match_of[bone]
				var now:Quaternion=from_model*posed[other].basis.orthonormalized().get_rotation_quaternion()
				var before:Quaternion=from_model*from.get_bone_global_rest(other).basis.orthonormalized().get_rotation_quaternion()
				turn=now*before.inverse()*align[bone]*(to_model*rig.get_bone_global_rest(bone).basis.get_rotation_quaternion())
				clip.rotation_track_insert_key(tracks[bone],time,(above.inverse()*turn).normalized())
			world[bone]=turn.normalized()
		# Only the rise and fall of the hips; the game carries the wolf forwards.
		var bob:float=(from_at*posed[their_hips].origin).y-(from_at*from.get_bone_global_rest(their_hips).origin).y
		clip.position_track_insert_key(moves,time,rig.get_bone_rest(hips).origin+rig_at.basis.inverse()*Vector3(0,bob,0))
	return clip

func _own(node:Node,top:Node)->void:
	for child in node.get_children():
		child.owner=top
		child.scene_file_path=""
		_own(child,top)
