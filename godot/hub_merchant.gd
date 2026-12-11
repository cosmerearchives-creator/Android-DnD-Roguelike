@tool
extends Node3D
## The hub merchant. Move or turn this node in the Godot editor to reposition
## her; the model and idle are added underneath when the scene loads.
const MODEL:="res://assets/hub_v1/hub_merchant.glb"
const IDLE:=preload("res://merchant_idle.gd")

func _ready()->void:
	var model:Node3D=(load(MODEL) as PackedScene).instantiate()
	model.name="Model"
	add_child(model,false,Node.INTERNAL_MODE_FRONT)
	IDLE.install(model)
	if Engine.is_editor_hint():
		# Hold the pose while editing; the game still animates her.
		(model.get_node("IdlePlayer") as AnimationPlayer).pause()
