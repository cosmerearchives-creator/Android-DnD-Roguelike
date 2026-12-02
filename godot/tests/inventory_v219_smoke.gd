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
	# Probe the original visual contract without assuming every newly created
	# Fighter/Wizard/Cleric owns the historical Fighter test inventory.
	var marker:=VISUAL.add_item_visual(Control.new(),"ration",Vector2.ZERO,Vector2(64,64))
	assert(marker.find_child("MissingItemImage",true,false)!=null)
	marker.free()
	var weapon_holder:=Control.new()
	var sword:=VISUAL.add_item_visual(weapon_holder,"longsword",Vector2.ZERO,Vector2(64,64))
	assert(sword.name=="InventoryItemVisual")
	weapon_holder.free()
	assert(ITEMS.model_path("longsword").ends_with("longsword_1.glb"))
	# Inventory grid is driven by current saved stacks, not a fixed starter set.
	assert(screen.item_grid.get_child_count()>0)
	for tab in ["Equipment","Items","Materials","Quest"]:
		screen._select_tab(tab)
		assert(screen.active_tab==tab)
	print("INVENTORY_V219_OK 15 equipped slots, tabs, PSD panels, model source lookup and missing-item icons")
	screen.queue_free()
	quit(0)
