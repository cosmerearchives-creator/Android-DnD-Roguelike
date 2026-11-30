extends SceneTree
const SCENE=preload("res://inventory_screen.tscn")
func _initialize() -> void:
	call_deferred("_run")
func _run() -> void:
	for dimensions in [Vector2i(1280,720),Vector2i(1600,900)]:
		root.size=dimensions
		var screen=SCENE.instantiate()
		root.add_child(screen)
		await process_frame
		await process_frame
		if screen.tab_controls.size()!=4 or screen.slot_cells.size()!=15:
			printerr("Inventory controls missing",screen.tab_controls.size(),screen.slot_cells.size())
			quit(1);return
		if screen.data.catalog.size()<100 or screen.data.icon("ration")==null:
			printerr("Inventory source catalog or art missing")
			quit(1);return
		if not screen.desktop_layout:
			printerr("Mobile landscape did not use shared landscape inventory",dimensions)
			quit(1);return
		var last_slot: Rect2=screen.slot_cells["Accessory"].get_global_rect()
		var carry: Rect2=screen.find_child("CarryHeading",true,false).get_global_rect()
		if last_slot.end.y > dimensions.y + 2 or carry.end.y > dimensions.y + 2:
			printerr("Landscape equipment overflows viewport",last_slot,carry,dimensions)
			quit(1);return
		for tab in ["Equipment","Items","Materials","Quest"]:
			screen._select_tab(tab)
			if screen.active_tab != tab:
				printerr("Tab selection failed",tab)
				quit(1);return
			if tab != "Equipment":
				await process_frame
				var list_scroll:Rect2=screen.list_scroll.get_global_rect()
				if list_scroll.end.y>dimensions.y+2 or list_scroll.end.x>dimensions.x+2:
					printerr("Landscape inventory list extends outside viewport",list_scroll,dimensions)
					quit(1);return
		if screen.data.equipped_id("Main Hand")=="": 
			printerr("Starter equipment not populated")
			quit(1);return
		print("INVENTORY_SMOKE_OK",dimensions,"tabs",screen.tab_controls.size(),"slots",screen.slot_cells.size(),"catalog",screen.data.catalog.size(),"atlas",screen.data.icon("ration")!=null)
		root.remove_child(screen)
		screen.queue_free()
		await process_frame
	quit(0)
