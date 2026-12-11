@tool
extends Node3D
## The playable gnome, to drop into a scene. Pick which animation she plays
## in the Inspector.
const MODEL:="res://assets/gnome_staff/gnome_playable.scn"
@export_enum("Idle_03","Walking","Running","Attack","spear_stab","Left_Hand_Staff_Casting") var animation:="Attack":
	set(v):
		animation=v
		_play()
var player:AnimationPlayer

func _ready()->void:
	var model:Node3D=(load(MODEL) as PackedScene).instantiate()
	model.name="Model"
	add_child(model,false,Node.INTERNAL_MODE_FRONT)
	player=model.find_child("AnimationPlayer",true,false) as AnimationPlayer
	if player!=null:
		player.animation_finished.connect(func(_name):if not Engine.is_editor_hint():_play())
	_play()

func _play()->void:
	if player==null:return
	player.play(animation)
	if Engine.is_editor_hint():
		# Hold one pose while editing; she animates in the game.
		player.seek(0.0,true)
		player.pause()
