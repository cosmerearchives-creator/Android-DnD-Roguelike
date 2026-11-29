extends SceneTree
const WEARABLE=preload("res://player_equipment_visual.gd")
const APPEARANCE=preload("res://character_appearance.gd")
const SHARED=preload("res://humanoid_shared_animations.gd")
const WEAPONS=preload("res://weapon_catalog.gd")
const BRIDGE=preload("res://weapon_animation_retarget.gd")
const GRIP=preload("res://weapon_hand_grip.gd")
func _initialize()->void:call_deferred("_run")
func _run()->void:
	var male_scene=load(WEARABLE.asset("male_no_race")) as PackedScene
	assert(male_scene!=null)
	var male=male_scene.instantiate() as Node3D
	root.add_child(male)
	await process_frame
	var bones=SHARED.find_skeleton(male)
	assert(bones!=null and bones.get_bone_count()==82)
	assert(BRIDGE.male_compatible(bones))
	var embedded=SHARED.find_animator(male)
	assert(embedded!=null and embedded.has_animation("Walking") and embedded.has_animation("Running"))
	var player=SHARED.attach(male,true,true)
	assert(player!=null)
	assert(int(player.get_meta("mapped_bones"))==66)
	for c in ["Walking","Running","Attack_MeleeOneHanded_01_Standard","Cast_RangedWeakOneHanded_01_Standard"]:
		assert(player.has_animation(c))
	assert(WEAPONS.attach_animations(male,player),"All 19 original weapon clips must retarget without dropped bones")
	var original=(load(WEAPONS.ANIMATION_SOURCE) as PackedScene).instantiate() as Node3D
	root.add_child(original)
	var author=SHARED.find_animator(original)
	assert(author!=null)
	assert(not WEAPONS._rig_compatible(SHARED.find_skeleton(original),bones))
	assert(player.has_animation_library("Weapon"))
	var total_tracks:=0
	for clip in author.get_animation_list():
		var a=author.get_animation(clip)
		var retargeted=player.get_animation("Weapon/"+clip)
		assert(retargeted!=null)
		assert(retargeted.get_track_count()==a.get_track_count(),"No authored track may be dropped")
		total_tracks+=retargeted.get_track_count()
		for track in retargeted.get_track_count():
			assert(retargeted.track_get_key_count(track)==a.track_get_key_count(track))
		for progress in [0.0,0.5,0.95]:
			player.play("Weapon/"+clip)
			player.seek(retargeted.length*progress,true)
			for idx in bones.get_bone_count():
				assert(bones.get_bone_global_pose(idx).is_finite())
	assert(total_tracks==1273)
	for side in ["Left","Right"]:
		for label in ["Thumb","Index","Middle","Ring","Pinky"]:
			for idx in range(1,5):
				assert(bones.find_bone("mixamorig_%sHand%s%d" % [side,label,idx])>=0)
	var grip=GRIP.new()
	grip.name=GRIP.NODE_NAME
	bones.add_child(grip)
	grip._build_joint_map()
	assert(grip._valid and grip._joint_ids.size()==5)
	grip.set_grip({"enabled":true,"curl":[0.2,0.4,0.5,0.6,0.5],"wrist_enabled":true,"wrist_rotation":[10.0,-5.0,2.0]})
	assert(grip.active)
	var data=APPEARANCE.settings()
	APPEARANCE.switch_gender(data,"Male")
	var original_male:Vector3=data.hair_offset
	APPEARANCE.switch_gender(data,"Female")
	data["hair_offset"]=Vector3(0.011,0.022,0.033)
	APPEARANCE.remember_gender_profile(data)
	APPEARANCE.switch_gender(data,"Male")
	assert(data.hair_offset==original_male)
	data["hair_offset"]=Vector3(-0.06,0.011,0.019)
	APPEARANCE.remember_gender_profile(data)
	APPEARANCE.switch_gender(data,"Female")
	assert(data.hair_offset==Vector3(0.011,0.022,0.033))
	APPEARANCE.switch_gender(data,"Male")
	assert(data.hair_offset==Vector3(-0.06,0.011,0.019))
	print("MALE_FULLMAP_V225_OK 82 original bones, 66 source maps, 40 fingers, 16 weighted auxiliaries, 19 clips/1273 original tracks, all keyframes, finger/wrist grip, independent male/female positions")
	male.queue_free()
	original.queue_free()
	quit(0)
