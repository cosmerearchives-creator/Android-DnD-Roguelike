extends SceneTree
## Builds the playable .scn for the three replacement origin models (Sea Elf Rogue, Sea Elf
## Artificer, Shifter), the Graveyard's Skeleton Archer and the sewer's wounded archer by moving the original characters' own clips onto the supplied rigs.
## The supplied .glb files are only read.
##   godot --headless --path . -s tools/bake_origin_v2.gd -- rogue|artificer|shifter|skeleton_archer|wounded_archer
const RETARGET:=preload("res://mixamo_retarget.gd")
const OLD_ARCHER:="res://assets/origin_preview_local/unknown_sea_elf_male_archer_source.glb"
const OLD_ARTIFICER:="res://assets/origin_preview_local/unknown_sea_elf_source.glb"
const OLD_SHIFTER:="res://assets/origin_preview_local/unknown_shifter_source.glb"
const OLD_AASIMAR:="res://assets/origin_preview_local/unknown_aasimar_source.glb"
## Supplied 12 December 2026: only its animations are used. Every character's idle comes from here.
const SET_1:="res://assets/animation_set_1/animation_set_1.glb"
const SEATING:="res://assets/origin_preview_local/unknown_gnome_sitting_source.glb"
const SEAT_CLIPS:=["Sit_and_Doze_Off","Stand_to_Sit_Transition_M","Sit_to_standTransition_Female_2"]
## Character's right is -X. Mixamo bone -> supplied bone.
const CONFIGS:={
	"rogue":{"src":"res://assets/sea_elf_rogue/sea_elf_rogue.glb","out":"res://assets/sea_elf_rogue/sea_elf_rogue_playable.scn","name":"SeaElfRoguePlayable","gear":true,
		"map":{"Hips":"Bone_000","Spine":"Bone_003","Spine1":"Bone_002","Spine2":"Bone_001","Neck":"Bone_020","Head":"Bone_019",
			"RightShoulder":"Bone_013","RightArm":"Bone_012","RightForeArm":"Bone_011","RightHand":"Bone_010",
			"LeftShoulder":"Bone_017","LeftArm":"Bone_016","LeftForeArm":"Bone_015","LeftHand":"Bone_014",
			"LeftUpLeg":"Bone_006","LeftLeg":"Bone_005","LeftFoot":"Bone_004","LeftToeBase":"Bone_023",
			"RightUpLeg":"Bone_009","RightLeg":"Bone_008","RightFoot":"Bone_007","RightToeBase":"Bone_025"},
		"clips":{"Idle_4":[SET_1,"Idle_4",true],"Walking":[OLD_ARCHER,"Walking",true],"Running":[OLD_ARCHER,"Running",true],"Archery_Shot":[OLD_ARCHER,"Archery_Shot",false]},
		"idles":["Idle_4"]},
	"artificer":{"src":"res://assets/sea_elf_artificer/sea_elf_artificer.glb","out":"res://assets/sea_elf_artificer/sea_elf_artificer_playable.scn","name":"SeaElfArtificerPlayable","gear":true,
		"map":{"Hips":"Bone_001","Spine":"Bone_003","Spine1":"Bone_002","Neck":"Bone_013","Head":"Bone_012",
			"RightShoulder":"Bone_021","RightArm":"Bone_020","RightForeArm":"Bone_019","RightHand":"Bone_018",
			"LeftShoulder":"Bone_017","LeftArm":"Bone_016","LeftForeArm":"Bone_015","LeftHand":"Bone_014",
			"LeftUpLeg":"Bone_011","LeftLeg":"Bone_010","LeftFoot":"Bone_009","LeftToeBase":"Bone_008",
			"RightUpLeg":"Bone_007","RightLeg":"Bone_006","RightFoot":"Bone_005","RightToeBase":"Bone_004"},
		"clips":{"Idle_4":[SET_1,"Idle_4",true],"Walking":[OLD_ARTIFICER,"Walking",true],"Running":[OLD_ARTIFICER,"Running",true]},
		"idles":["Idle_4"],
		"signature":{"CannonShot":[OLD_ARCHER,"hand_crossbow"]}},
	"shifter":{"src":"res://assets/shifter_v2/shifter_v2.glb","out":"res://assets/shifter_v2/shifter_v2_playable.scn","name":"ShifterPlayable","gear":false,
		"map":{"Hips":"Bone_000","Spine":"Bone_003","Spine1":"Bone_002","Spine2":"Bone_001","Neck":"Bone_021","Head":"Bone_020",
			"RightShoulder":"Bone_015","RightArm":"Bone_014","RightForeArm":"Bone_013","RightHand":"Bone_012",
			"LeftShoulder":"Bone_019","LeftArm":"Bone_018","LeftForeArm":"Bone_017","LeftHand":"Bone_016",
			"LeftUpLeg":"Bone_011","LeftLeg":"Bone_010","LeftFoot":"Bone_009","LeftToeBase":"Bone_008",
			"RightUpLeg":"Bone_007","RightLeg":"Bone_006","RightFoot":"Bone_005","RightToeBase":"Bone_004"},
		"clips":{"Idle_4":[SET_1,"Idle_4",true],
			"Walking":[OLD_SHIFTER,"Walking",true],"Running":[OLD_SHIFTER,"Running",true],
			"Punch_Combo":[OLD_SHIFTER,"Punch_Combo",false],"Punch_Combo_1":[OLD_SHIFTER,"Punch_Combo_1",false],
			"Punch_Combo_2":[OLD_SHIFTER,"Punch_Combo_2",false],"Punch_Combo_5":[OLD_SHIFTER,"Punch_Combo_5",false],
			"Female_Crouch_Pick_Throw_Forward":[OLD_SHIFTER,"Female_Crouch_Pick_Throw_Forward",false],
			"_360_Power_Spin_Jump":[OLD_SHIFTER,"_360_Power_Spin_Jump",false]},
		"idles":["Idle_4"]},
	# The undead archer: a 30-bone rig that has no clips of its own and no neck bone.
	"skeleton_archer":{"src":"res://assets/skeleton_archer/skeleton_archer.glb","out":"res://assets/skeleton_archer/skeleton_archer_playable.scn","name":"SkeletonArcher","gear":true,"seats":false,"still_idle":true,
		"map":{"Hips":"Bone_000","Spine":"Bone_001","Spine1":"Bone_003","Spine2":"Bone_002","Head":"Bone_020",
			"LeftShoulder":"Bone_015","LeftArm":"Bone_014","LeftForeArm":"Bone_013","LeftHand":"Bone_012",
			"RightShoulder":"Bone_019","RightArm":"Bone_018","RightForeArm":"Bone_017","RightHand":"Bone_016",
			"LeftUpLeg":"Bone_007","LeftLeg":"Bone_006","LeftFoot":"Bone_005","LeftToeBase":"Bone_004",
			"RightUpLeg":"Bone_011","RightLeg":"Bone_010","RightFoot":"Bone_009","RightToeBase":"Bone_008"},
		"clips":{"Idle":[OLD_SHIFTER,"Idle_03",true],"Walk":[OLD_SHIFTER,"Walking",true],"Run":[OLD_SHIFTER,"Running",true],
			"Attack":[OLD_AASIMAR,"Right_Hand_Sword_Slash",false],"Shoot":[OLD_ARCHER,"Archery_Shot",false]},
		"idles":[]},
	# The guard found hurt in the Old Sewers: a 36-bone rig that arrives without clips.
	"wounded_archer":{"src":"res://assets/wounded_archer/wounded_archer_guard.glb","out":"res://assets/wounded_archer/wounded_archer_playable.scn","name":"WoundedArcher","gear":true,"seats":false,
		"map":{"Hips":"Bone_000","Spine":"Bone_001","Spine2":"Bone_008","Neck":"Bone_024","Head":"Bone_023",
			"RightShoulder":"Bone_017","RightArm":"Bone_016","RightForeArm":"Bone_015","RightHand":"Bone_014",
			"LeftShoulder":"Bone_021","LeftArm":"Bone_020","LeftForeArm":"Bone_019","LeftHand":"Bone_018",
			"LeftUpLeg":"Bone_004","LeftLeg":"Bone_003","LeftFoot":"Bone_002","LeftToeBase":"Bone_010",
			"RightUpLeg":"Bone_007","RightLeg":"Bone_006","RightFoot":"Bone_005","RightToeBase":"Bone_012"},
		"clips":{"Idle_4":[SET_1,"Idle_4",true],"Walking":[SET_1,"Walking",true],"Running":[SET_1,"Running",true],
			"Archery_Shot_1":[SET_1,"Archery_Shot_1",false],"Groan_Holding_Stomach_in_Sleep":[SET_1,"Groan_Holding_Stomach_in_Sleep",true],
			"Stand_Up3":[SET_1,"Stand_Up3",false],"Talk_with_Left_Hand_on_Hip":[SET_1,"Talk_with_Left_Hand_on_Hip",true]},
		"idles":[]}
}

func _init()->void:_run.call_deferred()

func _own(node:Node,top:Node)->void:
	for child in node.get_children():
		child.owner=top
		child.scene_file_path=""
		_own(child,top)

func _run()->void:
	var which:String=OS.get_cmdline_user_args()[0]
	var cfg:Dictionary=CONFIGS[which]
	var MAP:Dictionary=cfg.map
	var model:Node3D=(load(cfg.src) as PackedScene).instantiate()
	var rig:=model.find_child("Skeleton3D",true,false) as Skeleton3D
	var rig_path:=str(model.get_path_to(rig))
	var main:=AnimationLibrary.new()
	var idles:=AnimationLibrary.new()
	var signature:=AnimationLibrary.new()
	var sources:={}
	var specs:Array=[]
	for name in cfg.clips:specs.append([name,cfg.clips[name],"main"])
	for name in cfg.get("signature",{}):specs.append([name,cfg.signature[name],"sig"])
	for item in specs:
		var name:String=item[0]
		var spec:Array=item[1]
		if not sources.has(spec[0]):
			var figure:Node3D=(load(spec[0]) as PackedScene).instantiate()
			sources[spec[0]]=[figure,figure.find_child("Skeleton3D",true,false),figure.find_child("AnimationPlayer",true,false)]
		var src:Array=sources[spec[0]]
		var clip:Animation=(src[2] as AnimationPlayer).get_animation(spec[1])
		if clip==null:push_error("missing "+spec[1]);continue
		var looping:bool=bool(spec[2]) if item[2]=="main" else false
		var made:=RETARGET.convert(rig,RETARGET.offset(rig,model),rig_path,src[1],RETARGET.offset(src[1],src[0]),clip,MAP,looping,true)
		if name=="Idle" and bool(cfg.get("still_idle",false)):
			# Hold the first frame of the idle (arms by its sides) instead of its stretch.
			for track in made.get_track_count():
				for key in range(made.track_get_key_count(track)-1,0,-1):made.track_remove_key(track,key)
			made.length=1.0
			made.loop_mode=Animation.LOOP_LINEAR
		if item[2]=="sig":signature.add_animation(name,made)
		else:main.add_animation(name,made)
		print("CLIP ",name," <- ",spec[1])
		if name=="Idle_4":
			for idle in cfg.idles:idles.add_animation(idle,made)
	idles.set_meta("authored",true)
	var seats:=AnimationLibrary.new()
	if bool(cfg.get("seats",true)):
		var sitter:Node3D=(load(SEATING) as PackedScene).instantiate()
		var sit_rig:=sitter.find_child("Skeleton3D",true,false) as Skeleton3D
		var sit_player:=sitter.find_child("AnimationPlayer",true,false) as AnimationPlayer
		for clip in SEAT_CLIPS:
			var seated:=RETARGET.convert(rig,RETARGET.offset(rig,model),rig_path,sit_rig,RETARGET.offset(sit_rig,sitter),sit_player.get_animation(clip),MAP,clip=="Sit_and_Doze_Off",false)
			seats.add_animation(clip,seated)
		seats.set_meta("authored",true)
		sitter.free()
	var names:={}
	for mixamo in MAP:names[MAP[mixamo]]="mixamorig_"+str(mixamo)
	for library in [main,idles,seats,signature]:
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
	if idles.get_animation_list().size()>0:player.add_animation_library("origin_retarget",idles)
	if seats.get_animation_list().size()>0:player.add_animation_library("origin_seating",seats)
	if signature.get_animation_list().size()>0:player.add_animation_library("signature_attack",signature)
	if bool(cfg.gear):model.set_meta("holds_gear",true)
	model.name=str(cfg.name)
	model.scene_file_path=""
	_own(model,model)
	var packed:=PackedScene.new()
	packed.pack(model)
	print("BAKE ",which," ",ResourceSaver.save(packed,cfg.out,ResourceSaver.FLAG_COMPRESS))
	model.free()
	quit()
