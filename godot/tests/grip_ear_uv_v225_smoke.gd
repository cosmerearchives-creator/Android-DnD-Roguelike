extends SceneTree
const SHARED=preload("res://humanoid_shared_animations.gd")
const APPEARANCE=preload("res://character_appearance.gd")
const ANCHORS=preload("res://weapon_grip_anchors.gd")
func _initialize()->void:call_deferred("_run")
func _run()->void:
	var room=(load("res://equipment_fitting_room.tscn") as PackedScene).instantiate()
	root.add_child(room)
	await process_frame
	assert(room.body_picker!=null and room.body_picker.item_count==2)
	assert(room.find_child("EditGripOnCanvas",true,false) is Button)
	assert(room.find_child("AttachGripOnCanvas",true,false) is Button)
	assert(room.hand_grip_marker!=null and room.weapon_grip_marker!=null)
	assert(room.hand_grip_marker.get_parent() is BoneAttachment3D)
	assert(room.weapon_grip_marker.get_parent().name=="SourceWeapon")
	room._toggle_grip_points()
	assert(room.hand_grip_marker.visible and room.weapon_grip_marker.visible)
	room.hand_grip_marker.position=Vector3(0.03,0.025,-0.015)
	room.weapon_grip_marker.position=Vector3(0.02,0.01,0.015)
	room._attach_grip_points()
	var aligned:float=room.hand_grip_marker.global_position.distance_to(room.weapon_grip_marker.global_position)
	print("GRIP_ATTACH_WORLD_POINT_DELTA=",aligned)
	assert(aligned<0.015,"On-canvas Attach Grip must join actual hand and hilt markers")
	var saved_position=room._capture_preview_snapshot()
	assert(saved_position.size()==3 and saved_position.has("position") and saved_position.has("rotation"))
	var weapon_before:String=room.edited_weapon
	var clip_before:String=room.edited_clip
	var hand_before:String=room.edited_hand
	var camera_before:Vector3=room.camera.position
	var rate_before:float=room.speed.value
	var grip_before:float=room.grip_controls["Thumb"].value
	(room.controls["X"] as HSlider).value+=0.2
	assert(room._apply_preview_snapshot(saved_position))
	assert(room.edited_weapon==weapon_before and room.edited_clip==clip_before and room.edited_hand==hand_before)
	assert(room.camera.position==camera_before and room.speed.value==rate_before)
	assert(room.grip_controls["Thumb"].value==grip_before)
	room.body_picker.select(1)
	room._change_body_preview(1)
	assert(SHARED.find_skeleton(room.model).get_bone_count()==82)
	assert(room.animator.has_animation("Weapon/Dagger_Stab"))
	assert(room.hand_grip_marker!=null and room.weapon_grip_marker!=null)
	room._toggle_grip_points()
	# Male surface UVs must remain stable through animation (no VERTEX projection).
	var shader=APPEARANCE.SKIN_PATTERN_SHADER
	assert(shader.code.find("bind_position = VERTEX")<0)
	assert(shader.code.find("surface_point")>=0 and shader.code.find("UV.x")>=0)
	var data=APPEARANCE.settings()
	# Exercise standalone original ear meshes, not a saved race head.
	# Racial heads intentionally suppress duplicate detachable ears.
	data["race"]=""
	data["subrace"]=""
	data["head_family"]=""
	data["head"]=0
	APPEARANCE.switch_gender(data,"Male")
	data["ears"]=1
	data["skin_pattern"]=1
	data["fur_enabled"]=true
	data["fur_under_density"]=0.65
	data["fur_guard_density"]=0.5
	APPEARANCE.apply(room.model,data)
	var ears=APPEARANCE._ear_meshes(room.model)
	assert(ears.size()==2,"Both original ear meshes must be present")
	for ear in ears:
		var material=ear.get_surface_override_material(0) as BaseMaterial3D
		assert(material!=null and material.albedo_texture!=null)
		var pattern_pass=material.next_pass as ShaderMaterial
		assert(pattern_pass!=null and bool(pattern_pass.get_meta("foh_skin_pattern",false)))
		assert(pattern_pass.get_shader_parameter("ear_surface"))
		var fur=pattern_pass.next_pass as ShaderMaterial
		assert(fur!=null and bool(fur.get_meta("foh_fur_overlay",false)))
		assert(fur.get_shader_parameter("ear_surface"))
		assert(is_equal_approx(float(fur.get_shader_parameter("inner_ear_fur_multiplier")),0.2))
		var layers=ear.get_node_or_null("FurShellLayers")
		assert(layers!=null and layers.get_child_count()==8,"Keep undercoat and guard hair on both ears")
		for child in layers.get_children():
			var shell=child as MeshInstance3D
			assert(shell!=null and shell.skin==null)
			assert((shell.material_override as ShaderMaterial).get_shader_parameter("ear_surface"))
	data["skin_pattern"]=0
	data["fur_enabled"]=false
	APPEARANCE.update_skin_pattern(room.model,data)
	APPEARANCE.update_fur(room.model,data)
	for ear in ears:
		var material=ear.get_surface_override_material(0) as BaseMaterial3D
		assert(material.next_pass==null)
		assert(ear.get_node_or_null("FurShellLayers")==null)
	print("V225_GRIP_EAR_UV_OK canvas markers, attached alignment, reusable position-only presets, male 82 bone preview, UV-locked skin, two original ear meshes, 80% inner-ear coat reduction, original fur shells")
	room.queue_free()
	quit(0)
