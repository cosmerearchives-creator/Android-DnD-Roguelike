extends Node3D
## A tent the player can walk into. The canvas hides while they are inside so
## the third-person camera can see them.
const HALF_WIDTH:=1.5
const HALF_LENGTH:=1.6

func _process(_delta:float)->void:
	var node:Node=get_parent()
	while node!=null and not node.get("player") is Node3D:node=node.get_parent()
	if node==null:return
	var local:=to_local((node.get("player") as Node3D).global_position)
	var inside:bool=absf(local.x)<HALF_WIDTH*0.8 and absf(local.z)<HALF_LENGTH and local.y<2.0
	(get_node("Canvas") as Node3D).visible=not inside or node.get("first_person")==true
