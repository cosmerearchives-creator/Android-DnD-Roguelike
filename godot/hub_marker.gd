@tool
extends Node3D
## A movable spot for one hub object. The preview model is shown in the editor
## only; the game builds the real object at this position and rotation.
@export_file var preview:String=""
const VAE_IDLE:=preload("res://vae_idle.gd")
const RETARGET:=preload("res://origin_idle_retarget.gd")

func _ready()->void:
	if not Engine.is_editor_hint() or preview=="":return
	var model:=_show(preview)
	if name=="Vae":
		VAE_IDLE.install(model)
	elif str(name).begins_with("Hero"):
		_idle(model)
	elif name=="Workshop":
		# The blacksmith stays with the anvil, so he moves with the workshop.
		var smith:=_show("res://assets/hub_v1/minotaur_replacement_20261207.glb")
		smith.transform=Transform3D(Basis(Vector3.UP,PI).scaled(Vector3.ONE/1.5),Vector3(-0.6691,0,0.9025))
	_hold_still()

## Previews stay frozen so they are easy to place. The game still animates.
func _hold_still()->void:
	for player in find_children("*","AnimationPlayer",true,false):
		(player as AnimationPlayer).pause()

func _show(path:String)->Node3D:
	var model:Node3D=(load(path) as PackedScene).instantiate() as Node3D
	add_child(model,false,Node.INTERNAL_MODE_FRONT)
	return model

func _idle(model:Node3D)->void:
	var player:=model.find_child("AnimationPlayer",true,false) as AnimationPlayer
	if player==null:return
	var clip:="Idle_03"
	if not player.has_animation(clip):
		var reference:Node3D=(load(RETARGET.SHIFTER_PATH) as PackedScene).instantiate() as Node3D
		add_child(reference,false,Node.INTERNAL_MODE_FRONT)
		RETARGET.install(model,reference)
		reference.free()
		clip="origin_retarget/Idle_03"
	if player.has_animation(clip):
		player.play(clip)
		player.advance(0.0)
