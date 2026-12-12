extends SceneTree
## Builds assets/aasimar_paladin/aasimar_paladin_playable.scn: the supplied custom Aasimar
## Paladin (sword already in her hand) with the previous Aasimar's own clips moved onto her
## skeleton, plus an idle. The supplied .glb is only read.
##   godot --headless --path . -s tools/bake_aasimar_paladin.gd
const RETARGET:=preload("res://mixamo_retarget.gd")
## The second supplied model (52 bones); the first one stays on disk, unused.
const SUPPLIED:="res://assets/aasimar_paladin/aasimar_paladin_v2.glb"
const OUT:="res://assets/aasimar_paladin/aasimar_paladin_playable.scn"
const OLD_AASIMAR:="res://assets/origin_preview_local/unknown_aasimar_source.glb"
const SHIFTER:="res://assets/origin_preview_local/unknown_shifter_source.glb"
## Mixamo bone -> her bone (her right hand holds the sword; the character's left is +X).
const MAP:={"Hips":"Bone_000","Spine":"Bone_003","Spine1":"Bone_002","Spine2":"Bone_001","Neck":"Bone_021","Head":"Bone_020",
	"RightShoulder":"Bone_019","RightArm":"Bone_018","RightForeArm":"Bone_017","RightHand":"Bone_016",
	"LeftShoulder":"Bone_015","LeftArm":"Bone_014","LeftForeArm":"Bone_013","LeftHand":"Bone_012",
	"LeftUpLeg":"Bone_011","LeftLeg":"Bone_010","LeftFoot":"Bone_009","LeftToeBase":"Bone_008",
	"RightUpLeg":"Bone_007","RightLeg":"Bone_006","RightFoot":"Bone_005","RightToeBase":"Bone_004"}
## clip -> [source file, source clip, looping]
const CLIPS:={"Idle":[SHIFTER,"Idle_03",true],"Walking":[OLD_AASIMAR,"Walking",true],"Running":[OLD_AASIMAR,"Running",true],
	"Right_Hand_Sword_Slash":[OLD_AASIMAR,"Right_Hand_Sword_Slash",false],"Axe_Spin_Attack":[OLD_AASIMAR,"Axe_Spin_Attack",false],
	"Double_Combo_Attack":[OLD_AASIMAR,"Double_Combo_Attack",false]}

## Bench clips for the character-select stage (the gnome's sitting source, Mixamo-named).
const SEATING:="res://assets/origin_preview_local/unknown_gnome_sitting_source.glb"
const SEAT_CLIPS:=["Sit_and_Doze_Off","Stand_to_Sit_Transition_M","Sit_to_standTransition_Female_2"]

func _init()->void:_run.call_deferred()

func _own(node:Node,top:Node)->void:
	for child in node.get_children():
		child.owner=top
		child.scene_file_path=""
		_own(child,top)

func _run()->void:
	var model:Node3D=(load(SUPPLIED) as PackedScene).instantiate()
	var rig:=model.find_child("Skeleton3D",true,false) as Skeleton3D
	var rig_path:=str(model.get_path_to(rig))
	var main:=AnimationLibrary.new()
	var idles:=AnimationLibrary.new()
	var sources:={}
	for name in CLIPS:
		var spec:Array=CLIPS[name]
		if not sources.has(spec[0]):
			var figure:Node3D=(load(spec[0]) as PackedScene).instantiate()
			sources[spec[0]]=[figure,figure.find_child("Skeleton3D",true,false),figure.find_child("AnimationPlayer",true,false)]
		var src:Array=sources[spec[0]]
		var clip:Animation=(src[2] as AnimationPlayer).get_animation(spec[1])
		if clip==null:push_error("missing "+spec[1]);continue
		var made:=RETARGET.convert(rig,RETARGET.offset(rig,model),rig_path,src[1],RETARGET.offset(src[1],src[0]),clip,MAP,spec[2],true)
		main.add_animation(name,made)
		print("CLIP ",name," <- ",spec[1])
		if name=="Idle":
			for idle in ["Idle_03","Idle_10","Idle_4"]:idles.add_animation(idle,made)
	idles.set_meta("authored",true)
	var seats:=AnimationLibrary.new()
	var sitter:Node3D=(load(SEATING) as PackedScene).instantiate()
	var sit_rig:=sitter.find_child("Skeleton3D",true,false) as Skeleton3D
	var sit_player:=sitter.find_child("AnimationPlayer",true,false) as AnimationPlayer
	for clip in SEAT_CLIPS:
		var seated:=RETARGET.convert(rig,RETARGET.offset(rig,model),rig_path,sit_rig,RETARGET.offset(sit_rig,sitter),sit_player.get_animation(clip),MAP,clip=="Sit_and_Doze_Off",false)
		seats.add_animation(clip,seated)
	seats.set_meta("authored",true)
	sitter.free()
	# Name her bones the way the other playable characters are named (mixamorig_Hips and so
	# on), so the stage, bench and idle code find them. Clip tracks follow the new names.
	var names:={}
	for mixamo in MAP:names[MAP[mixamo]]="mixamorig_"+str(mixamo)
	for library in [main,idles,seats]:
		for clip_name in library.get_animation_list():
			var clip:Animation=library.get_animation(clip_name)
			for track in clip.get_track_count():
				var bone:=str(clip.track_get_path(track).get_subname(0))
				if names.has(bone):clip.track_set_path(track,NodePath(rig_path+":"+str(names[bone])))
	for bone in rig.get_bone_count():
		var old_name:=rig.get_bone_name(bone)
		if names.has(old_name):rig.set_bone_name(bone,names[old_name])
	for part in model.find_children("*","MeshInstance3D",true,false):
		var mesh:=part as MeshInstance3D
		if mesh.skin!=null:
			var skin:Skin=mesh.skin.duplicate()
			for i in skin.get_bind_count():
				var bound:=str(skin.get_bind_name(i))
				if names.has(bound):skin.set_bind_name(i,names[bound])
			mesh.skin=skin
	for old in model.find_children("*","AnimationPlayer",true,false):
		old.get_parent().remove_child(old)
		old.free()
	var player:=AnimationPlayer.new()
	player.name="AnimationPlayer"
	model.add_child(player)
	player.add_animation_library("",main)
	player.add_animation_library("origin_retarget",idles)
	player.add_animation_library("origin_seating",seats)
	# Her sword is part of her model, so no separate weapon is mounted.
	model.set_meta("holds_sword",true)
	model.name="AasimarPaladinPlayable"
	model.scene_file_path=""
	_own(model,model)
	var packed:=PackedScene.new()
	packed.pack(model)
	print("BAKE ",ResourceSaver.save(packed,OUT,ResourceSaver.FLAG_COMPRESS))
	model.free()
	quit()
