extends SceneTree
## Exercises the shared policy against the actual inventory and main menu.
const TOUCH=preload("res://touch_scroll_ui.gd")

func _initialize()->void:
	call_deferred("_run")

func _run()->void:
	root.size=Vector2i(1280,720)
	var policy:Node=TOUCH.new()
	policy.force_touch_for_tests=true
	root.add_child(policy)
	var inventory:Control=(load("res://inventory_screen.tscn") as PackedScene).instantiate()
	root.add_child(inventory)
	await process_frame
	await process_frame
	var scrolls:Array=inventory.find_children("*","ScrollContainer",true,false)
	assert(not scrolls.is_empty())
	var vertical_count:int=0
	for node in scrolls:
		var scroll:ScrollContainer=node
		assert(scroll.scroll_deadzone==TOUCH.TOUCH_DRAG_DEADZONE)
		if scroll.vertical_scroll_mode!=ScrollContainer.SCROLL_MODE_DISABLED:
			vertical_count+=1
			var minimum:float=TOUCH.COMPACT_BAR if scroll.size.x<400.0 else TOUCH.WIDE_BAR
			assert(scroll.get_v_scroll_bar().custom_minimum_size.x>=minimum)
	assert(vertical_count>0)
	inventory._select_tab("Items")
	await process_frame
	var buttons:int=0
	for scroll in inventory.find_children("*","ScrollContainer",true,false):
		for child in scroll.find_children("*","Button",true,false):
			buttons+=1
			assert((child as Button).mouse_filter==Control.MOUSE_FILTER_PASS)
	assert(buttons>0)
	inventory.queue_free()
	await process_frame
	var menu:Control=(load("res://front_menu.tscn") as PackedScene).instantiate()
	root.add_child(menu)
	await process_frame
	await process_frame
	var menu_scrolls:Array=menu.find_children("*","ScrollContainer",true,false)
	assert(not menu_scrolls.is_empty())
	for scroll in menu_scrolls:
		assert((scroll as ScrollContainer).scroll_deadzone==TOUCH.TOUCH_DRAG_DEADZONE)
	print("TOUCH_SCROLL_MENU_INVENTORY_V267_OK")
	menu.queue_free()
	await process_frame
	quit(0)
