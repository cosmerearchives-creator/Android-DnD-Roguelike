extends SceneTree
## v0.3.223 combined original-rig wrist, pattern, creator and studio input gate.
const APPEARANCE=preload("res://character_appearance.gd")
const W=preload("res://weapon_catalog.gd")
const FIT=preload("res://weapon_fit_profiles.gd")
const SHARED=preload("res://humanoid_shared_animations.gd")

func _initialize()->void:call_deferred("_run")

func _mouse(button:int, pressed:bool)->InputEventMouseButton:
	var event:=InputEventMouseButton.new()
	event.button_index=button
	event.pressed=pressed
	return event

func _motion(x:float,y:float)->InputEventMouseMotion:
	var event:=InputEventMouseMotion.new()
	event.relative=Vector2(x,y)
	return event

func _run()->void:
	var model:Node3D=(load("res://assets/female_no_race_base.glb") as PackedScene).instantiate()
	root.add_child(model)
	var skeleton:=SHARED.find_skeleton(model)
	assert(skeleton!=null and skeleton.get_bone_count()==66,"Missing supplied original 66-bone skeleton")
	for side in ["Right","Left"]:
		assert(skeleton.find_bone("mixamorig_"+side+"Hand")>=0)
		for digit in ["Thumb","Index","Middle","Ring","Pinky"]:
			for joint in range(1,5):
				assert(skeleton.find_bone("mixamorig_%sHand%s%d" % [side,digit,joint])>=0)
	assert(W.attach_visual(model,"greataxe",0,"Two Handed"))
	var modifier:=skeleton.get_node_or_null("WeaponHandGrip")
	assert(modifier!=null)
	var older:Dictionary=FIT.normalize_grip({"enabled":true,"curl":[0.8,0.9,0.9,0.9,0.9]})
	assert(not bool(older.get("wrist_enabled",false)))
	assert(not modifier.active,"Historical grip must default off")
	var configured:=FIT.normalize_grip({"enabled":false,"wrist_enabled":true,"wrist_rotation":[120.0,-22.0,-135.0]})
	assert(configured["wrist_rotation"]==[90.0,-22.0,-90.0])
	assert(configured["wrist_enabled"])
	modifier.set_grip(configured)
	assert(modifier.active and modifier._hand_bone==skeleton.find_bone("mixamorig_RightHand"))
	var hand_id:int=modifier._hand_bone
	var rotation_before:Quaternion=skeleton.get_bone_pose_rotation(hand_id)
	modifier._process_modification()
	var rotation_after:Quaternion=skeleton.get_bone_pose_rotation(hand_id)
	assert(rotation_before.angle_to(rotation_after)>0.1,"Animated wrist rotation must affect original hand joint")
	assert(FIT.store_grip("__wrist_v223_test__",0,"Main Hand",configured,"Weapon/Heavy_Hammer_Swing"))
	var loaded:Dictionary=FIT.effective_grip("__wrist_v223_test__",0,"Main Hand","Weapon/Heavy_Hammer_Swing")
	assert(loaded["wrist_rotation"]==[90.0,-22.0,-90.0])
	assert(not FIT.effective_grip("__wrist_v223_test__",0,"Main Hand","Idle")["wrist_enabled"],"Clip override leaked")
	assert(W.attach_visual(model,"",0,"Main Hand"))
	assert(not modifier.active,"Unequipping failed to release wrist pose")
	var skin:Dictionary=APPEARANCE.settings()
	skin["hair"]=0
	skin["beard"]=0
	skin["ears"]=0
	skin["fur_enabled"]=false
	skin["skin_pattern"]=1
	skin["skin_pattern_color"]=Color("#24201e")
	skin["skin_pattern_seed"]=16.0
	skin["skin_pattern_coverage"]=0.60
	APPEARANCE.apply(model,skin)
	var mesh:=model.find_child("output_unwrapped",true,false) as MeshInstance3D
	assert(mesh!=null)
	var material:=mesh.get_surface_override_material(0) as BaseMaterial3D
	var source:=mesh.mesh.surface_get_material(0) as BaseMaterial3D
	assert(source!=null and source.albedo_texture!=null and source.normal_texture!=null)
	assert(material!=null and material.albedo_texture==source.albedo_texture and material.normal_texture==source.normal_texture)
	var pattern:=material.next_pass as ShaderMaterial
	assert(pattern!=null and pattern.get_meta("foh_skin_pattern",false))
	assert(pattern.get_shader_parameter("pattern_type")==1)
	assert(is_equal_approx(float(pattern.get_shader_parameter("pattern_seed")),16.0))
	skin["fur_enabled"]=true
	APPEARANCE.update_skin_color(model,skin)
	pattern=material.next_pass as ShaderMaterial
	assert(pattern!=null and pattern.get_meta("foh_skin_pattern",false))
	var fur:=pattern.next_pass as ShaderMaterial
	assert(fur!=null and fur.get_meta("foh_fur_overlay",false),"Pattern must coexist with original fur pass")
	skin["skin_pattern"]=0
	APPEARANCE.update_skin_color(model,skin)
	assert((material.next_pass as ShaderMaterial).get_meta("foh_fur_overlay",false),"Disabling pattern must retain fur")
	skin["fur_enabled"]=false
	APPEARANCE.update_skin_color(model,skin)
	assert(material.next_pass==null,"No-pattern no-fur must retain original PBR material only")
	# Studio pan moves the camera without rotating the model, preserving zoom.
	for scene_path in ["res://humanoid_animation_lab.tscn","res://quadruped_animation_lab.tscn"]:
		var lab:Control=(load(scene_path) as PackedScene).instantiate()
		root.add_child(lab)
		await process_frame
		var old_pos:Vector3=lab.camera.position
		var old_yaw:float=lab.model_root.rotation.y
		lab._preview_input(_mouse(MOUSE_BUTTON_RIGHT,true))
		lab._preview_input(_motion(48.0,26.0))
		lab._preview_input(_mouse(MOUSE_BUTTON_RIGHT,false))
		assert(lab.camera.position.x<old_pos.x and lab.camera.position.y>old_pos.y,"Right drag must pan freely")
		assert(is_equal_approx(lab.camera.position.z,old_pos.z),"Panning may not zoom")
		assert(is_equal_approx(lab.model_root.rotation.y,old_yaw),"Panning may not rotate")
		lab._preview_input(_mouse(MOUSE_BUTTON_LEFT,true))
		lab._preview_input(_motion(45.0,0.0))
		lab._preview_input(_mouse(MOUSE_BUTTON_LEFT,false))
		assert(lab.model_root.rotation.y>old_yaw,"Original left-drag rotation must survive")
		lab.pan_mode.button_pressed=true
		var before_pan:Vector3=lab.camera.position
		var before_yaw:float=lab.model_root.rotation.y
		lab._preview_input(_mouse(MOUSE_BUTTON_LEFT,true))
		lab._preview_input(_motion(32.0,-21.0))
		lab._preview_input(_mouse(MOUSE_BUTTON_LEFT,false))
		assert(lab.camera.position.x<before_pan.x and lab.camera.position.y<before_pan.y,"Optional left-drag must pan")
		assert(is_equal_approx(lab.model_root.rotation.y,before_yaw),"Left-drag pan rotated model")
		lab.queue_free()
	var fit_room:Control=(load("res://equipment_fitting_room.tscn") as PackedScene).instantiate()
	root.add_child(fit_room)
	await process_frame
	assert(fit_room.wrist_controls.size()==3 and fit_room.wrist_enabled!=null)
	assert(fit_room.wrist_controls["Pitch"].min_value==-90.0 and fit_room.wrist_controls["Roll"].max_value==90.0)
	var pre_camera:Vector3=fit_room.camera.position
	var pre_rotation:float=fit_room.turntable.rotation.y
	fit_room._camera_input(_mouse(MOUSE_BUTTON_RIGHT,true))
	fit_room._camera_input(_motion(32.0,25.0))
	fit_room._camera_input(_mouse(MOUSE_BUTTON_RIGHT,false))
	assert(fit_room.camera.position.x<pre_camera.x and fit_room.camera.position.y>pre_camera.y)
	assert(is_equal_approx(fit_room.turntable.rotation.y,pre_rotation))
	assert(is_equal_approx(fit_room.camera.size,2.65),"Fitting pan must not zoom")
	fit_room.pan_mode.button_pressed=true
	var before_fit_pan:Vector3=fit_room.camera.position
	fit_room._camera_input(_mouse(MOUSE_BUTTON_LEFT,true))
	fit_room._camera_input(_motion(30.0,25.0))
	fit_room._camera_input(_mouse(MOUSE_BUTTON_LEFT,false))
	assert(fit_room.camera.position.x<before_fit_pan.x and fit_room.camera.position.y>before_fit_pan.y)
	assert(is_equal_approx(fit_room.turntable.rotation.y,pre_rotation))
	fit_room.wrist_enabled.button_pressed=true
	(fit_room.wrist_controls["Pitch"] as SpinBox).value=27.0
	assert(fit_room._current_grip()["wrist_enabled"])
	assert(is_equal_approx(float(fit_room._current_grip()["wrist_rotation"][0]),27.0))
	fit_room.queue_free()
	var creator:Control=(load("res://creator_workshop.tscn") as PackedScene).instantiate()
	root.add_child(creator)
	await process_frame
	creator._show_category("Skin Tone")
	assert(creator.controls.get_node_or_null("SkinPatternPicker")!=null)
	assert(creator.controls.get_node_or_null("SkinPatternColorPicker")!=null)
	assert(creator.controls.get_node_or_null("SkinSkinPatternScaleSlider")!=null)
	assert(creator.controls.get_node_or_null("SkinSkinPatternSeedSlider")!=null)
	assert(creator.controls.custom_minimum_size.y>=2535)
	print("WRIST_PAN_SKIN_V223_OK original 66 bones/40 finger names, wrist pose, clip override, unequip, source PBR, pattern+fur pass, both labs, fitting room and creator")
	creator.queue_free()
	model.queue_free()
	quit(0)
