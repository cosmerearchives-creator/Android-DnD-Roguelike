extends SceneTree
const APPEARANCE=preload("res://character_appearance.gd")
const SHARED=preload("res://humanoid_shared_animations.gd")
func _initialize()->void:call_deferred("_run")
func _run()->void:
	root.size=Vector2i(1673,940)
	var ui=(load("res://creator_workshop.tscn") as PackedScene).instantiate() as Control
	root.add_child(ui)
	await process_frame
	ui._show_category("Body")
	var female=ui.controls.get_node_or_null("GenderFemale") as Button
	var male=ui.controls.get_node_or_null("GenderMale") as Button
	assert(male!=null and female!=null)
	var initial_model:Node3D=ui.model
	assert(initial_model!=null)
	male.pressed.emit()
	await process_frame
	assert(ui.gender_selection=="Male" and str(ui.appearance.get("gender",""))=="Male")
	var rig=SHARED.find_skeleton(ui.model)
	assert(rig!=null and rig.get_bone_count()==28)
	assert(ui.model.scene_file_path=="res://assets/male_topology_quad.glb")
	assert(is_instance_valid(ui.model.find_child("Mesh0",true,false)))
	ui._show_category("Hair")
	ui._show_category("Ears")
	ui._show_category("Body")
	female=ui.controls.get_node("GenderFemale") as Button
	female.pressed.emit()
	await process_frame
	assert(ui.gender_selection=="Female" and ui.appearance.gender=="Female")
	assert(SHARED.find_skeleton(ui.model).get_bone_count()==28)
	assert(ui.model.scene_file_path=="res://assets/female_topology_quad.glb")
	print("CREATOR_GENDER_V225_OK original PSD Male/Female buttons load the supplied 28-joint bodies, appearance control state stays active")
	ui.queue_free()
	quit(0)
