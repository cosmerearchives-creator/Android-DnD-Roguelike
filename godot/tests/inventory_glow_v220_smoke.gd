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
	assert(idle.texture.resource_path=="res://creator_ui/psd_theme/value_box.png")

	var highlight:StyleBoxFlat=screen._approved_highlight()
	assert(highlight.border_color.r<0.75)
	for slot in screen.SLOTS:
		var button:Button=screen.slot_cells[slot]
		assert(is_equal_approx(button.size.x,button.size.y),"Equipment slot must be square: "+slot)
		assert(is_equal_approx(button.size.x,76.0),"Equipment slot dimensions are inconsistent")
		var image:TextureRect=button.get_node_or_null("OccupiedBacking")
		if image!=null:assert(not image.visible, "Orange occupied backing must be hidden")
	for child in screen.item_grid.get_children():
		if child is Control and child.custom_minimum_size.x>0:
			assert(is_equal_approx(child.custom_minimum_size.x,child.custom_minimum_size.y),"Grid slots must be square")
	print("INVENTORY_GLOW_V220_OK ornate 76px square equipment slots, square items, no glow")
	screen.queue_free()
	quit(0)
