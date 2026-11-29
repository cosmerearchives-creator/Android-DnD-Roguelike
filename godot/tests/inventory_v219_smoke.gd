extends SceneTree
const VISUAL=preload("res://inventory_item_visual.gd")
const ITEMS=preload("res://inventory_item_preview.gd")
func _initialize()->void:call_deferred("_run")
func _run()->void:
	root.size=Vector2i(1600,900)
	assert(ITEMS.model_path("ration")=="")
	assert(ITEMS.model_path("longsword").ends_with("longsword_1.glb"))
	var screen:Control=(load("res://inventory_screen.tscn") as PackedScene).instantiate()
	root.add_child(screen)
	await process_frame
	assert(screen.slot_cells.size()==15 and screen.tab_controls.size()==4)
	assert(screen.find_child("NewInventoryHeading",true,false)!=null)
	assert(screen.data.count_of("ration")>0 and screen.data.count_of("longsword")>0)
	var found_ration:=false
	var found_sword:=false
	for cell in screen.item_grid.get_children():
		if cell is Button:
			if cell.tooltip_text.to_lower().contains("ration"):
				found_ration=cell.find_child("MissingItemImage",true,false)!=null
			if cell.tooltip_text=="Longsword":
				found_sword=cell.find_child("InventoryItemVisual",true,false)!=null
	assert(found_ration and found_sword)
	for tab in ["Equipment","Items","Materials","Quest"]:
		screen._select_tab(tab)
		assert(screen.active_tab==tab)
	print("INVENTORY_V219_OK 15 equipped slots, tabs, PSD panels, model source lookup and missing-item icons")
	screen.queue_free()
	quit(0)
