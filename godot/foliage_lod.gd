extends Node3D
## Placeable trees and bushes: PC keeps the full "Model" mesh. Phones swap in a
## lighter mesh up close and a very simple one in the distance.
const QUALITY:=preload("res://phone_quality.gd")
@export var phone_mesh:Mesh
@export var far_mesh:Mesh
@export var far_distance:float=45.0
const MARGIN:=3.0

func _ready()->void:
	if not QUALITY.is_phone():return
	var near:=get_node("Model") as MeshInstance3D
	near.mesh=phone_mesh
	near.visibility_range_end=far_distance
	near.visibility_range_end_margin=MARGIN
	var far:=MeshInstance3D.new()
	far.name="ModelFar"
	far.mesh=far_mesh
	far.transform=near.transform
	far.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	far.visibility_range_begin=far_distance
	far.visibility_range_begin_margin=MARGIN
	add_child(far)
