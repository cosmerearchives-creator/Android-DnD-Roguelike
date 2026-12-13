extends SceneTree
## Builds a playable .scn for each random-encounter person by moving the shared humanoid clips
## onto their own rigs. The supplied .glb files are only read.
##   godot --headless --path . -s tools/bake_wilds_people.gd
const RETARGET:=preload("res://mixamo_retarget.gd")
const SET_1:="res://assets/animation_set_1/animation_set_1.glb"
const FOLDER:="res://assets/wilds_people/"
## Clip name -> whether it loops.
const CLIPS:={"Idle_4":true,"Walking":true,"Groan_Holding_Stomach_in_Sleep":true,"Stand_Up3":false,"Talk_with_Left_Hand_on_Hip":true}

## Body part -> supplied bone number. The character's right is -X. Every unnamed rig differs.
const SHARED:={"Hips":0,"Spine":3,"Spine1":2,"Spine2":1,"Neck":21,"Head":20,
	"RightShoulder":15,"RightArm":14,"RightForeArm":13,"RightHand":12,"LeftShoulder":19,"LeftArm":18,"LeftForeArm":17,"LeftHand":16,
	"RightUpLeg":7,"RightLeg":6,"RightFoot":5,"RightToeBase":4,"LeftUpLeg":11,"LeftLeg":10,"LeftFoot":9,"LeftToeBase":8}
## An empty map means the rig already has Mixamo names.
const PEOPLE:={
	"clergyman":SHARED,"male_peasant_01":SHARED,"male_peasant_02":SHARED,
	"male_peasant_03":{},"recurring_gob":{},
	"female_archer":{"Hips":0,"Spine":1,"Spine1":5,"Spine2":4,"Neck":14,"Head":22,
		"RightShoulder":19,"RightArm":18,"RightForeArm":17,"RightHand":16,"LeftShoulder":21,"LeftArm":20,"LeftForeArm":31,"LeftHand":30,
		"RightUpLeg":9,"RightLeg":8,"RightFoot":7,"RightToeBase":6,"LeftUpLeg":13,"LeftLeg":12,"LeftFoot":11,"LeftToeBase":10},
	"battle_wizard":{"Hips":0,"Spine":1,"Spine1":2,"Spine2":9,"Head":22,
		"RightShoulder":17,"RightArm":16,"RightForeArm":15,"RightHand":14,"LeftShoulder":21,"LeftArm":20,"LeftForeArm":19,"LeftHand":18,
		"RightUpLeg":8,"RightLeg":7,"RightFoot":6,"LeftUpLeg":5,"LeftLeg":4,"LeftFoot":3},
	"female_peasant_01":{"Hips":0,"Spine":3,"Spine1":2,"Spine2":1,"Neck":27,"Head":26,
		"RightShoulder":18,"RightArm":17,"RightForeArm":16,"RightHand":15,"LeftShoulder":25,"LeftArm":24,"LeftForeArm":23,"LeftHand":22,
		"RightUpLeg":11,"RightLeg":10,"RightFoot":9,"RightToeBase":8,"LeftUpLeg":7,"LeftLeg":6,"LeftFoot":5,"LeftToeBase":4},
	"peasant_girl_2":{"Hips":0,"Spine":5,"Spine1":3,"Spine2":1,"Neck":48,"Head":47,
		"RightShoulder":45,"RightArm":44,"RightForeArm":43,"RightHand":42,"LeftShoulder":41,"LeftArm":40,"LeftForeArm":39,"LeftHand":38,
		"RightUpLeg":9,"RightLeg":8,"RightFoot":7,"RightToeBase":6,"LeftUpLeg":13,"LeftLeg":12,"LeftFoot":11,"LeftToeBase":10},
	"short_adventurer":{"Hips":0,"Spine":15,"Spine1":14,"Head":31,
		"RightShoulder":30,"RightArm":29,"RightForeArm":28,"RightHand":27,"LeftShoulder":26,"LeftArm":25,"LeftForeArm":24,"LeftHand":32,
		"RightUpLeg":23,"RightLeg":22,"RightFoot":21,"RightToeBase":20,"LeftUpLeg":19,"LeftLeg":18,"LeftFoot":17,"LeftToeBase":16}}

func _init()->void:_run.call_deferred()

func _run()->void:
	var source:Node3D=(load(SET_1) as PackedScene).instantiate()
	var from:=source.find_child("Skeleton3D",true,false) as Skeleton3D
	var player:=source.find_child("AnimationPlayer",true,false) as AnimationPlayer
	var failed:=0
	for who:String in PEOPLE:
		if not _bake(who,PEOPLE[who],source,from,player):failed+=1
	source.free()
	quit(failed)

func _bake(who:String,numbers:Dictionary,source:Node3D,from:Skeleton3D,clips:AnimationPlayer)->bool:
	var packed_model:=load(FOLDER+who+".glb") as PackedScene
	if packed_model==null:
		push_error("missing model "+who)
		return false
	var model:Node3D=packed_model.instantiate()
	var rig:=model.find_child("Skeleton3D",true,false) as Skeleton3D
	var rig_path:=str(model.get_path_to(rig))
	var map:={}
	for part:String in numbers:
		map[part]="Bone_%03d" % int(numbers[part])
		if rig.find_bone(map[part])<0:push_error("%s has no %s" % [who,map[part]])
	if map.is_empty():
		for bone in rig.get_bone_count():
			var found:=rig.get_bone_name(bone)
			if found.begins_with("mixamorig_"):map[found.trim_prefix("mixamorig_")]=found
	var library:=AnimationLibrary.new()
	for clip:String in CLIPS:
		library.add_animation(clip,RETARGET.convert(rig,RETARGET.offset(rig,model),rig_path,from,RETARGET.offset(from,source),
			clips.get_animation(clip),map,CLIPS[clip],true))
	# Give every rig the same bone names, so the game can find a foot on any of them.
	var names:={}
	for part:String in map:names[str(map[part])]="mixamorig_"+part
	for clip_name in library.get_animation_list():
		var clip:Animation=library.get_animation(clip_name)
		for track in clip.get_track_count():
			var bone:=str(clip.track_get_path(track).get_subname(0))
			if names.has(bone):clip.track_set_path(track,NodePath(rig_path+":"+str(names[bone])))
	for bone in rig.get_bone_count():
		var old_name:=rig.get_bone_name(bone)
		if names.has(old_name) and names[old_name]!=old_name:rig.set_bone_name(bone,names[old_name])
	for part in model.find_children("*","MeshInstance3D",true,false):
		var mesh:=part as MeshInstance3D
		if mesh.skin==null:continue
		var skin:Skin=mesh.skin.duplicate()
		for i in skin.get_bind_count():
			var bound:=str(skin.get_bind_name(i))
			if names.has(bound):skin.set_bind_name(i,names[bound])
		mesh.skin=skin
	for old in model.find_children("*","AnimationPlayer",true,false):
		old.get_parent().remove_child(old)
		old.free()
	var animator:=AnimationPlayer.new()
	animator.name="AnimationPlayer"
	model.add_child(animator)
	animator.add_animation_library("",library)
	model.name="Person"
	model.scene_file_path=""
	_own(model,model)
	var packed:=PackedScene.new()
	packed.pack(model)
	var saved:=ResourceSaver.save(packed,FOLDER+who+"_playable.scn",ResourceSaver.FLAG_COMPRESS)
	print("BAKE ",who," ",saved)
	model.free()
	return saved==OK

func _own(node:Node,top:Node)->void:
	for child in node.get_children():
		child.owner=top
		child.scene_file_path=""
		_own(child,top)
