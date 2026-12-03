extends SceneTree
func _initialize()->void:call_deferred("_run")
func _run()->void:
	for dims in [Vector2i(832,384),Vector2i(1024,576),Vector2i(1280,720),Vector2i(1600,900)]:
		root.size=dims
		var ui:Control=(load("res://alignment_transfer_screen.tscn") as PackedScene).instantiate()
		root.add_child(ui)
		await process_frame
		await process_frame
		var rect:Rect2=ui.main_scroll.get_global_rect()
		print("ALIGNMENT_LAYOUT_SIZE ",dims," viewport=",root.size," ui=",ui.size," rect=",rect," scroll_min=",ui.main_scroll.custom_minimum_size," panel_min=",ui.main_scroll.get_child(0).get_combined_minimum_size())
		# Godot canvas_items stretch maps physical root pixels into logical UI units.
		var canvas_rect:Rect2=ui.get_global_rect()
		assert(rect.position.x>=canvas_rect.position.x-1.0 and rect.position.y>=canvas_rect.position.y-1.0,"Clipped top or left at "+str(dims))
		assert(rect.end.x<=canvas_rect.end.x+1.0 and rect.end.y<=canvas_rect.end.y+1.0,"Clipped bottom or right at "+str(dims))
		assert(ui.source is TextEdit)
		assert(ui.picker.access==FileDialog.ACCESS_FILESYSTEM)
		assert(ui.saver.file_mode==FileDialog.FILE_MODE_SAVE_FILE)
		var found:Dictionary={}
		for btn in ui.find_children("*","Button",true,false):
			found[(btn as Button).text]=true
		for name in ["Export Alignment Profile","Copy Last Export to Clipboard","Save Export as JSON File",
			"Paste JSON from Clipboard","Choose JSON File","Validate and Import (with backup)"]:
			assert(found.has(name),"Missing "+name)
		ui.queue_free()
		await process_frame
	print("ALIGNMENT_TRANSFER_LAYOUT_V268_OK")
	quit(0)
