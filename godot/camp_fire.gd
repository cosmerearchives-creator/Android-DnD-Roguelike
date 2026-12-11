@tool
extends Node3D
## Placeable campfire using the game's animated fire. Phones only load it when
## the player is nearby.
const FIRE:=preload("res://campfire_site.gd")
const QUALITY:=preload("res://phone_quality.gd")
const LOAD_RADIUS:=22.0
const RELEASE_RADIUS:=28.0
var fire:Node3D
var _wait:=0.0

func _ready()->void:
	if Engine.is_editor_hint():
		_light_fire()
		# Held still while editing; it burns in the game.
		fire.set_process(false)
		if fire.animator!=null:fire.animator.pause()
		set_process(false)
	elif not QUALITY.is_phone():
		_light_fire()
		set_process(false)

func _light_fire()->void:
	fire=FIRE.new()
	add_child(fire,false,Node.INTERNAL_MODE_FRONT)

func _process(delta:float)->void:
	_wait-=delta
	if _wait>0.0:return
	_wait=0.4
	var node:Node=get_parent()
	while node!=null and not node.get("player") is Node3D:node=node.get_parent()
	if node==null:return
	var distance:float=global_position.distance_to((node.get("player") as Node3D).global_position)
	if fire==null and distance<LOAD_RADIUS:_light_fire()
	elif fire!=null and distance>RELEASE_RADIUS:
		fire.queue_free()
		fire=null
