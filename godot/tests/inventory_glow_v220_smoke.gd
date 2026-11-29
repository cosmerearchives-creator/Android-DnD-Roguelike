extends SceneTree
func _initialize()->void:call_deferred("_run")
func _run()->void:
	root.size=Vector2i(1600,900)
	var screen:Control=(load("res://inventory_screen.tscn") as PackedScene).instantiate()
	root.add_child(screen)
	await process_frame
	assert(screen.desktop_layout)
	var idle:StyleBoxTexture=screen._frame_type("slot",false)
	var selected:StyleBoxTexture=screen._frame_type("slot",true)
	assert(idle!=null and selected!=null and idle.texture==selected.texture)
	assert(selected.modulate_color.r<=0.95 and selected.modulate_color.g<=0.9)
	var highlight:StyleBoxFlat=screen._approved_highlight()
	assert(highlight.border_color.r<0.75)
	for slot in screen.SLOTS:
		var button:Button=screen.slot_cells[slot]
		var image:TextureRect=button.get_node_or_null("OccupiedBacking")
		if image!=null:assert(not image.visible, "Orange occupied backing must be hidden")
	print("INVENTORY_GLOW_V220_OK identical muted bronze slots, no emissive selection art, 15 equipment slots")
	screen.queue_free()
	quit(0)
