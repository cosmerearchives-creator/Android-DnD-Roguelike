extends SceneTree
## Checks the actual creator layout with the shared Android scrollbar policy.
const TOUCH=preload("res://touch_scroll_ui.gd")
func _initialize()->void:call_deferred("_run")
func _run()->void:
	root.size=Vector2i(1600,900)
	var policy:Node=TOUCH.new()
	policy.force_touch_for_tests=true
	root.add_child(policy)
	var creator:Control=(load("res://creator_workshop.tscn") as PackedScene).instantiate()
	root.add_child(creator)
	await process_frame
	await process_frame
	var right:ScrollContainer=creator.find_child("AppearanceScroll",true,false)
	var races:ScrollContainer=creator.find_child("RaceListScroll",true,false)
	assert(right!=null and races!=null)
	assert(right.vertical_scroll_mode==ScrollContainer.SCROLL_MODE_SHOW_ALWAYS)
	assert(right.get_v_scroll_bar().custom_minimum_size.x>=TOUCH.WIDE_BAR)
	assert(races.get_v_scroll_bar().custom_minimum_size.x>=TOUCH.COMPACT_BAR)
	var right_button:Button=creator.find_child("HeadSizeSliderIncrease",true,false)
	if right_button!=null:
		assert(right_button.mouse_filter==Control.MOUSE_FILTER_PASS)
	creator._select_page("Race")
	await process_frame
	var race_button:Button=creator.find_child("RaceGoblin",true,false)
	assert(race_button!=null and race_button.mouse_filter==Control.MOUSE_FILTER_PASS)
	creator._select_page("Appearance")
	creator._show_category("Hair")
	await process_frame
	var hair:ScrollContainer=creator.find_child("HairStyleScroll",true,false)
	assert(hair!=null)
	assert(hair.get_h_scroll_bar().custom_minimum_size.y>=TOUCH.HORIZONTAL_BAR)
	assert(hair.size.y-TOUCH.HORIZONTAL_BAR>=105.0)
	creator._show_category("Heads")
	await process_frame
	await process_frame
	assert(right.get_v_scroll_bar().visible)
	assert(right.scroll_deadzone==TOUCH.TOUCH_DRAG_DEADZONE)
	print("TOUCH_SCROLL_CREATOR_V267_OK")
	creator.queue_free()
	await process_frame
	quit(0)
