extends SceneTree
const LOOT=preload("res://corpse_loot_screen.gd")
const DATA=preload("res://inventory_data.gd")
func _initialize()->void:call_deferred("_run")
func _fail(s:String)->void:
	printerr("CORPSE_LOOT_LAYOUT_FAIL "+s)
	quit(1)
func _run()->void:
	DATA.test_room_mode=true
	DATA.reset_test_room_items()
	var panel:Control=LOOT.new()
	var samples:Array[Dictionary]=[{"id":"shortsword","count":1,"variant":0,"enhancement":0},{"id":"holy_water","count":2}]
	panel.configure("Goblin Corpse",samples)
	root.add_child(panel)
	for viewport in [Vector2i(1280,720),Vector2i(1600,900),Vector2i(1920,864)]:
		root.size=viewport
		await process_frame
		var canvas:Control=panel.get_node("ReferenceSizedLootUI")
		var outside:Control=canvas.get_node("OuterGildedFrame")
		var scaled_pos:Vector2=canvas.position+outside.position*canvas.scale
		var scaled_extent:Vector2=outside.size*canvas.scale
		if scaled_pos.x<-0.5 or scaled_pos.y<-0.5 or scaled_pos.x+scaled_extent.x>float(viewport.x)+0.5 or scaled_pos.y+scaled_extent.y>float(viewport.y)+0.5:
			_fail("Panel overflows "+str(viewport));return
		print("CORPSE_LOOT_LAYOUT_OK "+str(viewport))
	var grid:Control=panel.get_node("ReferenceSizedLootUI/LootItemGrid")
	if grid.get_node_or_null("SelectLoot_0")==null or grid.get_node_or_null("SelectLoot_1")==null:
		_fail("Real clickable slots missing");return
	grid.get_node("SelectLoot_1").pressed.emit()
	if int(panel.selected)!=1:
		_fail("Slot 2 could not be selected");return
	DATA.test_room_mode=false
	print("CORPSE_LOOT_LAYOUT_PASS responsive_3_sizes selected_2_items")
	quit(0)
