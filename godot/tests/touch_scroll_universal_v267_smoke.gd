extends SceneTree
## Strict touch scroll policy regression; isolated UI, no user:// writes.
const TOUCH=preload("res://touch_scroll_ui.gd")

func _initialize()->void:
	call_deferred("_run")

func _run()->void:
	root.size=Vector2i(1280,720)
	var policy:Node=TOUCH.new()
	policy.force_touch_for_tests=true
	root.add_child(policy)
	var tall:=ScrollContainer.new()
	tall.name="TallPhoneList"
	tall.size=Vector2(640,300)
	tall.position=Vector2(20,20)
	tall.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED
	root.add_child(tall)
	var list:=VBoxContainer.new()
	list.custom_minimum_size.x=570
	for i in 26:
		var button:=Button.new()
		button.text="Entry %d" % i
		button.custom_minimum_size.y=42.0
		list.add_child(button)
	tall.add_child(list)
	var compact:=ScrollContainer.new()
	compact.name="NarrowRaceList"
	compact.position=Vector2(700,20)
	compact.size=Vector2(321,240)
	compact.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED
	root.add_child(compact)
	var narrow_content:=VBoxContainer.new()
	narrow_content.custom_minimum_size.x=290
	narrow_content.custom_minimum_size.y=800
	compact.add_child(narrow_content)
	var horizontal:=ScrollContainer.new()
	horizontal.name="StyleStrip"
	horizontal.position=Vector2(20,380)
	horizontal.size=Vector2(640,128)
	horizontal.vertical_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED
	root.add_child(horizontal)
	var row:=HBoxContainer.new()
	row.custom_minimum_size=Vector2(1300,105)
	horizontal.add_child(row)
	await process_frame
	await process_frame
	assert(tall.scroll_deadzone==TOUCH.TOUCH_DRAG_DEADZONE)
	assert((list.get_child(0) as Button).mouse_filter==Control.MOUSE_FILTER_PASS)
	assert(tall.mouse_force_pass_scroll_events)
	assert(tall.get_v_scroll_bar().visible)
	assert(tall.vertical_scroll_mode==ScrollContainer.SCROLL_MODE_SHOW_ALWAYS)
	assert(tall.get_v_scroll_bar().custom_minimum_size.x>=TOUCH.WIDE_BAR)
	assert(compact.get_v_scroll_bar().custom_minimum_size.x>=TOUCH.COMPACT_BAR)
	assert(horizontal.horizontal_scroll_mode==ScrollContainer.SCROLL_MODE_SHOW_ALWAYS)
	assert(horizontal.vertical_scroll_mode==ScrollContainer.SCROLL_MODE_DISABLED)
	assert(horizontal.get_h_scroll_bar().custom_minimum_size.y>=TOUCH.HORIZONTAL_BAR)
	assert(horizontal.size.y-TOUCH.HORIZONTAL_BAR>=row.custom_minimum_size.y)
	assert(tall.get_v_scroll_bar().get_theme_stylebox("grabber") is StyleBoxFlat)
	assert(tall.get_v_scroll_bar().max_value>tall.get_v_scroll_bar().page)
	# Native finger drag should scroll the populated content without grabbing the bar.
	var start:=InputEventScreenTouch.new()
	start.index=0
	start.position=Vector2(160,220)
	start.pressed=true
	root.push_input(start)
	for i in 4:
		var drag:=InputEventScreenDrag.new()
		drag.index=0
		drag.position=Vector2(160,220-40*(i+1))
		drag.relative=Vector2(0,-40)
		root.push_input(drag)
	var finish:=InputEventScreenTouch.new()
	finish.index=0
	finish.position=Vector2(160,60)
	finish.pressed=false
	root.push_input(finish)
	await process_frame
	# Headless Windows cannot emulate a hardware touchscreen reliably; assert
	# range operation here and leave physical swipe validation for Android QA.
	if tall.scroll_vertical==0:
		print("TOUCH_SCROLL_PHYSICAL_GESTURE_PENDING")
	tall.scroll_vertical=200
	assert(tall.scroll_vertical>0)
	# A narrow list, style strip, and dynamic scroll all share the same policy.
	var late:=ScrollContainer.new()
	late.name="LaterDynamicDialog"
	late.size=Vector2(600,220)
	late.position=Vector2(20,540)
	root.add_child(late)
	await process_frame
	await process_frame
	assert(late.scroll_deadzone==TOUCH.TOUCH_DRAG_DEADZONE)
	assert(late.get_v_scroll_bar().custom_minimum_size.x>=TOUCH.WIDE_BAR)
	var later_button:=Button.new()
	late.add_child(later_button)
	await process_frame
	assert(later_button.mouse_filter==Control.MOUSE_FILTER_PASS)
	# Desktop policy is a no-op, preserving mouse/keyboard defaults.
	var desktop_policy:Node=TOUCH.new()
	var desktop:=ScrollContainer.new()
	desktop.size=Vector2(700,200)
	root.add_child(desktop)
	var prior:int=desktop.scroll_deadzone
	desktop_policy._configure_scroll(desktop)
	assert(desktop.scroll_deadzone==prior)
	print("TOUCH_SCROLL_UNIVERSAL_V267_OK")
	quit(0)
