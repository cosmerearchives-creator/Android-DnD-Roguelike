extends SceneTree
func _initialize()->void:call_deferred("_run")
func _run()->void:
	root.size=Vector2i(1280,720)
	var screen:=load("res://inventory_screen.tscn") as PackedScene
	assert(screen!=null)
	var ui:=screen.instantiate()
	root.add_child(ui)
	await process_frame
	assert(ui.desktop_layout,"Mobile must use shared landscape inventory layout")
	assert(ui.slot_cells.size()==12)
	for name in ui.SLOTS:
		var slot:Button=ui.slot_cells[name]
		assert(is_equal_approx(slot.size.x,slot.size.y),"Landscape equipment slot not square: "+name)
		assert(slot.size.x>=44.0 and slot.size.x<=82.0)
	assert(ui.tab_controls.size()==4)
	print("INVENTORY_MOBILE_SQUARE_V221_OK 12 square equipment slots, landscape tabs and items")
	ui.queue_free()
	quit(0)
