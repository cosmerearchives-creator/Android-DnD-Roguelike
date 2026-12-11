@tool
extends Node3D
## Hand-placed hub decorations. Open hub_decorations.tscn in Godot and drag
## things from the placeables folder into it; the hub loads whatever is saved.
## Buildings, characters and props are the markers under "Layout", and paths
## are painted on "GroundTiles". The grass underneath appears in the editor only.

func _ready()->void:
	if Engine.is_editor_hint():
		var guides:Node=(load("res://placeables/hub_editor_guides.tscn") as PackedScene).instantiate()
		add_child(guides,false,Node.INTERNAL_MODE_FRONT)
		# A floating island brings its own ground.
		if has_node("FloatingIsland"):(guides.get_node("Ground") as Node3D).hide()
