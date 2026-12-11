@tool
extends Node3D
## The kobold. Pick which animation it plays in the Inspector.
const MODEL:="res://assets/kobold/kobold.glb"
const CLIPS:=preload("res://kobold_animations.gd")
@export_enum("Idle","Walk","Run","Attack") var animation:="Idle":
	set(v):
		animation=v
		_play()
var player:AnimationPlayer

func _ready()->void:
	var model:Node3D=(load(MODEL) as PackedScene).instantiate()
	model.name="Model"
	add_child(model,false,Node.INTERNAL_MODE_FRONT)
	player=CLIPS.install(model)
	_play()

func _play()->void:
	if player==null:return
	player.play(animation)
	if Engine.is_editor_hint():
		# Hold one pose while editing; it animates in the game.
		player.seek(player.current_animation_length*(0.4 if animation=="Attack" else 0.0),true)
		player.pause()
	elif animation=="Attack":
		player.get_animation("Attack").loop_mode=Animation.LOOP_LINEAR
