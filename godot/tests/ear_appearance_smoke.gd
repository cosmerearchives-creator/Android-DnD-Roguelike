extends SceneTree
const AP=preload("res://character_appearance.gd")
func _initialize() -> void:call_deferred("_run")
func _first_mesh(node:Node) -> MeshInstance3D:
	if node is MeshInstance3D and (node as MeshInstance3D).mesh!=null:return node as MeshInstance3D
	for child in node.get_children():
		var candidate:=_first_mesh(child)
		if candidate!=null:return candidate
	return null
func _run() -> void:
	root.size=Vector2i(1673,940)
	var original:Dictionary=AP.settings()
	var ui=(load("res://creator_workshop.tscn") as PackedScene).instantiate()
	root.add_child(ui)
	await process_frame
	await process_frame
	ui._show_category("Ears")
	assert(ui.controls.find_child("EarStyle6",true,false) is Button)
	assert(ui.controls.get_node_or_null("EarSliderear_scale") is HSlider)
	assert(ui.controls.get_node_or_null("EarSliderear_spacing") is HSlider)
	for axis in range(3):assert(ui.controls.get_node_or_null("EarRotation%d" % axis) is Label)
	for index in range(1,AP.EARS.size()):
		var button:=ui.controls.find_child("EarStyle%d" % index,true,false) as Button
		var thumb:=button.get_node_or_null("StylePreview") as TextureRect
		assert(thumb!=null and thumb.texture!=null)
		assert(thumb.position.x>=0 and thumb.position.x+thumb.size.x<=button.size.x)
		assert(thumb.position.y>=0 and thumb.position.y+thumb.size.y<=button.size.y)
	assert(AP.EAR_MESH_NAMES[1]=="Aquatic" and AP.EAR_MESH_NAMES[5]=="Human")
	assert(AP.EAR_ICONS[1].contains("aquatic") and AP.EAR_ICONS[5].contains("human"))
	var skeleton:=AP._skeleton(ui.model)
	assert(skeleton.get_bone_count()==66)
	var names:=PackedStringArray()
	for i in skeleton.get_bone_count():names.append(skeleton.get_bone_name(i))
	for index in range(1,AP.EARS.size()):
		ui.appearance["ears"]=index
		ui._update_appearance()
		var mount:=ui.model.find_child("ModularAppearance",true,false) as BoneAttachment3D
		assert(mount!=null and mount.bone_idx==5)
		var ears:=mount.get_node_or_null("Ears") as Node3D
		assert(ears!=null)
		assert(ears.get_child_count()==2)
		var left:=ears.get_node("Left") as Node3D
		var right:=ears.get_node("Right") as Node3D
		var left_mesh:=_first_mesh(left)
		var right_mesh:=_first_mesh(right)
		assert(left_mesh!=null and right_mesh!=null)
		assert(left_mesh.mesh.get_surface_count()>0 and right_mesh.mesh.get_surface_count()>0)
		var original_material:Material=left_mesh.mesh.surface_get_material(0)
		ui.appearance["ear_offset"]=Vector3(0.02,0.01,-0.01)
		ui.appearance["ear_scale"]=1.35
		ui.appearance["ear_spacing"]=1.45
		AP.update_ear_placement(ui.model,ui.appearance)
		assert(ears.position.distance_to(Vector3(0.02,AP.EAR_HEAD_Y+0.01,AP.EAR_HEAD_Z-0.01))<0.001)
		assert(left.position.x<0 and right.position.x>0)
		assert(ears.scale.x>0)
		# Zero rotation must preserve original source coordinates and spacing.
		var spacing_shift:float=AP.EAR_BASE_WIDTH*1.35/ears.scale.x*(1.0-1.45)*0.5
		assert((left.position+left_mesh.position).distance_to(Vector3(spacing_shift,0,0))<0.001)
		assert((right.position+right_mesh.position).distance_to(Vector3(-spacing_shift,0,0))<0.001)
		var left_pivot:Vector3=left.global_position
		var right_pivot:Vector3=right.global_position
		ui.appearance["ear_rotation"]=Vector3(15,30,-25)
		AP.update_ear_placement(ui.model,ui.appearance)
		assert(left.rotation_degrees.distance_to(Vector3(15,30,-25))<0.001)
		assert(right.rotation_degrees.distance_to(Vector3(15,-30,25))<0.001)
		assert(left.global_position.distance_to(left_pivot)<0.0001)
		assert(right.global_position.distance_to(right_pivot)<0.0001)
		ui.appearance["ear_rotation"]=Vector3.ZERO
		AP.update_ear_placement(ui.model,ui.appearance)
		var initial_left:Vector3=left.global_position
		var skel:=AP._skeleton(ui.model)
		skel.set_bone_pose_rotation(mount.bone_idx,Quaternion(Vector3.UP,0.25))
		await process_frame
		assert(left.global_position.distance_to(initial_left)>0.0001)
		skel.reset_bone_pose(mount.bone_idx)
		await process_frame
		ui.appearance["skin_color"]=Color("#b88468")
		AP.update_skin_color(ui.model,ui.appearance)
		var ear_mat:=left_mesh.get_surface_override_material(0) as BaseMaterial3D
		assert(ear_mat!=null)
		var balance:Color=AP.EAR_SKIN_BALANCE[index]
		var tint:Color=ui.appearance["skin_color"]
		assert(absf(ear_mat.albedo_color.r-tint.r*balance.r)<0.0001)
		assert(absf(ear_mat.albedo_color.g-tint.g*balance.g)<0.0001)
		assert(absf(ear_mat.albedo_color.b-tint.b*balance.b)<0.0001)
		assert(left_mesh.mesh.surface_get_material(0)==original_material)
		var body_mesh:=ui.model.find_child("output_unwrapped",true,false) as MeshInstance3D
		assert(body_mesh!=null)
		assert((body_mesh.get_surface_override_material(0) as BaseMaterial3D).albedo_color==tint)
		print("EAR_MODEL_OK ",AP.EARS[index]," L/R material head follow skin scale spacing")
	ui._show_category("Skin Tone")
	assert(ui.controls.get_node_or_null("SkinTonePicker") is ColorPickerButton)
	AP.save(ui.appearance)
	var saved:=AP.settings()
	assert(saved["ears"]==6)
	assert((saved["ear_offset"] as Vector3).distance_to(Vector3(0.02,0.01,-0.01))<0.0001)
	assert(absf(saved["ear_scale"]-1.35)<0.0001)
	assert(absf(saved["ear_spacing"]-1.45)<0.0001)
	assert((saved["skin_color"] as Color).to_html(false)=="b88468")
	AP.select_ears(ui.appearance,1)
	ui.appearance["ear_offset"]=Vector3(-0.03,0.02,0.01)
	ui.appearance["ear_scale"]=1.65
	ui.appearance["ear_spacing"]=0.80
	ui.appearance["ear_rotation"]=Vector3(-10,35,5)
	AP.select_ears(ui.appearance,3)
	ui.appearance["ear_offset"]=Vector3(0.04,-0.01,0.025)
	ui.appearance["ear_scale"]=1.20
	ui.appearance["ear_spacing"]=1.70
	ui.appearance["ear_rotation"]=Vector3(20,-15,30)
	AP.select_ears(ui.appearance,1)
	assert(ui.appearance["ear_offset"].distance_to(Vector3(-0.03,0.02,0.01))<0.0001)
	assert(absf(ui.appearance["ear_scale"]-1.65)<0.0001)
	assert(absf(ui.appearance["ear_spacing"]-0.80)<0.0001)
	assert(ui.appearance["ear_rotation"]==Vector3(-10,35,5))
	AP.select_ears(ui.appearance,3)
	assert(ui.appearance["ear_offset"].distance_to(Vector3(0.04,-0.01,0.025))<0.0001)
	assert(absf(ui.appearance["ear_scale"]-1.20)<0.0001)
	assert(absf(ui.appearance["ear_spacing"]-1.70)<0.0001)
	AP.save(ui.appearance)
	var reloaded:=AP.settings()
	assert((reloaded["ear_offsets"][1] as Vector3).distance_to(Vector3(-0.03,0.02,0.01))<0.0001)
	assert((reloaded["ear_offsets"][3] as Vector3).distance_to(Vector3(0.04,-0.01,0.025))<0.0001)
	assert(absf(reloaded["ear_scales"][1]-1.65)<0.0001)
	assert(absf(reloaded["ear_spacings"][3]-1.70)<0.0001)
	assert(reloaded["ear_rotations"][1]==Vector3(-10,35,5))
	assert(reloaded["ear_rotations"][3]==Vector3(20,-15,30))
	for i in skeleton.get_bone_count():assert(names[i]==skeleton.get_bone_name(i))
	AP.save(original)
	print("EAR_APPEARANCE_SMOKE_OK all six textured variants, 66 original bones, calibrated material, per-style XYZ scale spacing and persistence")
	quit(0)
