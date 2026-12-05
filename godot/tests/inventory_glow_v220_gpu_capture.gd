extends SceneTree
func _initialize()->void:
	call_deferred("_run")
func _run()->void:
	root.size=Vector2i(1600,900)
	var loaded:=load("res://inventory_screen.tscn") as PackedScene
	assert(loaded!=null)
	var ui:Control=loaded.instantiate()
	root.add_child(ui)
	for i in 14:await process_frame
	assert(ui.desktop_layout and ui.tab_controls.size()==4 and ui.slot_cells.size()==12)
	var found_sword:=false
	var found_missing:=false
	for child in ui.item_grid.get_children():
		if child is Button and child.tooltip_text=="Longsword":
			found_sword=child.find_child("ActualModelPreview",true,false)!=null
		if child is Button and child.tooltip_text.to_lower().contains("ration"):
			found_missing=child.find_child("MissingItemImage",true,false)!=null
	assert(found_sword,"Owned longsword should have a sourced 3D preview")
	assert(found_missing,"Owned ration without supplied 3D mesh should display missing icon")
	var path="G:/ChatGPT Projects/Forests of Hell/Creator Review/inventory_glow_v220.png"
	var image:Image=root.get_texture().get_image()
	assert(image!=null)
	assert(image.save_png(path)==OK)
	print("INVENTORY_V219_GPU_OK swords use original GLB, ration broken-image placeholder, tabs=4 slots=12, capture=",path)
	quit(0)
