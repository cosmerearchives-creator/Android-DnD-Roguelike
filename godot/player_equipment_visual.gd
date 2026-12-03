extends RefCounted
const PLACEHOLDER=preload("res://placeholder_leather_armor.gd")
const OUTFITS=preload("res://placeholder_outfits.gd")
const MODELS = ["female_leather_trial"]
const NAMES = ["Female Human"]
static func asset(model: String) -> String:
	match model:
		"female_goblin": return "res://assets/femalegobsimpleskel.glb"
		"human_adventurer", "female_leather_trial": return "res://assets/female_topology_quad.glb"
		"male_no_race": return "res://assets/male_topology_quad.glb"
		"male_human": return "res://assets/male_human_leather_armored.glb"
	return "res://assets/%s.glb" % model
static func apply(model: Node, equipped: bool) -> void:
	apply_item(model,"leather_armor" if equipped else "")

static func apply_item(model:Node,item_id:String)->void:
	var equipped:bool=item_id=="leather_armor"
	var garment := model.find_child("WearableLeather",true,false) as MeshInstance3D
	if garment == null:
		garment = model.find_child("Leather Armor - Male Fitted",true,false) as MeshInstance3D
	if garment != null:
		garment.visible = equipped
	# The active 28-bone rig uses original bone-attached rigid pieces.
	# Never remap the unrelated older skinned leather model to that rig.
	if not PLACEHOLDER.apply(model as Node3D,"leather_armor" if equipped and garment==null else ""):
		push_error("STOP: supplied skeleton cannot accept Leather placeholder")
	if not OUTFITS.apply(model as Node3D,item_id):
		push_error("STOP: supplied skeleton cannot accept selected outfit "+item_id)
	var feet := model.find_child("BootCoverage",true,false) as MeshInstance3D
	if feet != null: feet.visible = not equipped
