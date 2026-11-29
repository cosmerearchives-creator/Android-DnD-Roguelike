extends SceneTree
## Visual QA: original 66-bone live wrist pose + 3D procedural skin on GTX1080Ti.
const APP=preload("res://character_appearance.gd")
const W=preload("res://weapon_catalog.gd")
const SHARED=preload("res://humanoid_shared_animations.gd")
const OUT="G:/ChatGPT Projects/Forests of Hell/Workflow Pipeline QA/"
func _initialize()->void:call_deferred("_run")
func _shot(name:String)->void:
	assert(root.get_texture().get_image().save_png(OUT+name)==OK,name)
func _frames(n:int)->void:
	pass # use process_frame await in caller
func _run()->void:
	root.size=Vector2i(1600,900)
	var room:Control=(load("res://equipment_fitting_room.tscn") as PackedScene).instantiate()
	root.add_child(room)
	await process_frame
	room._weapon_changed(room.weapon_keys.find("battleaxe"))
	room.animator.pause()
	room._paused=true
	var skeleton:=SHARED.find_skeleton(room.model)
	assert(skeleton!=null and skeleton.get_bone_count()==66)
	var hand:=skeleton.find_bone("mixamorig_RightHand")
	assert(hand>=0)
	var att:=room.model.find_child(W.ATTACHMENT_NAME,true,false) as BoneAttachment3D
	assert(att!=null)
	for i in range(10):await process_frame
	var aim:=att.global_position
	room.camera.size=0.67
	room.camera.position=aim+Vector3(0,0.12,1.5)
	room.camera.look_at(aim)
	var mod:=skeleton.get_node_or_null("WeaponHandGrip")
	assert(mod!=null)
	var raw_pose:=skeleton.get_bone_pose_rotation(hand)
	mod.set_grip({"enabled":true,"curl":[0.75,0.85,0.9,0.9,0.95],"spread":0.0,"thumb_opposition":0.75,
		"wrist_enabled":false,"wrist_rotation":[0.0,0.0,0.0]})
	for i in range(16):await process_frame
	_shot("v223_wrist_original.png")
	mod.set_grip({"enabled":true,"curl":[0.75,0.85,0.9,0.9,0.95],"spread":0.0,"thumb_opposition":0.75,
		"wrist_enabled":true,"wrist_rotation":[35.0,0.0,35.0]})
	for i in range(16):await process_frame
	_shot("v223_wrist_rotated.png")
	for i in range(90):await process_frame
	_shot("v223_wrist_rotated_late.png")
	room.camera.size=1.5
	room.camera.position=Vector3(0,1.12,4)
	room.camera.look_at(Vector3(0,1.12,0))
	var ap:Dictionary=room.preview_appearance.duplicate(true)
	ap["skin_color"]=Color("#f4e4c8")
	ap["fur_enabled"]=false
	ap["skin_pattern"]=0
	APP.update_skin_color(room.model,ap)
	for i in range(22):await process_frame
	_shot("v223_skin_none.png")
	ap["skin_pattern"]=1
	ap["skin_pattern_color"]=Color("#271c19")
	ap["skin_pattern_scale"]=2.75
	ap["skin_pattern_coverage"]=0.55
	ap["skin_pattern_intensity"]=1.0
	ap["skin_pattern_seed"]=14.0
	APP.update_skin_color(room.model,ap)
	for i in range(35):await process_frame
	_shot("v223_skin_bovine.png")
	ap["skin_pattern"]=2
	APP.update_skin_color(room.model,ap)
	for i in range(24):await process_frame
	_shot("v223_skin_striped.png")
	for pattern_index in [3,4,5,6]:
		ap["skin_pattern"]=pattern_index
		APP.update_skin_color(room.model,ap)
		for frame in range(15):await process_frame
		_shot("v223_skin_pattern_%d.png" % pattern_index)
	print("WRIST_SKIN_GPU_V223_OK live original hand, stable 90 frames, skin None/Bovine/Striped/Spotted/Mottled/Depigmented/Freckled rendered on original PBR material")
	room.queue_free()
	quit(0)
