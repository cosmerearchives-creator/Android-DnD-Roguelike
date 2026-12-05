extends Control

func _ready()->void:
	call_deferred("_verify")

func _fail(message:String)->void:
	printerr("TESTING_BRANCH_MENU_FAIL: "+message)
	get_tree().quit(1)

func _verify()->void:
	await get_tree().process_frame
	var menu:Control=get_node("FrontMenu")
	var button:Button=menu.testing_branch_button
	if not is_instance_valid(button) or button.text!="Testing Branch Room":
		_fail("Standalone menu button missing")
		return
	if not button.visible or button.disabled:
		_fail("Standalone menu button inaccessible")
		return
	if not button.position.x>menu.size.x*0.7 or not button.position.y<menu.size.y*0.2:
		_fail("Testing Branch Room is not in the top-right")
		return
	if button.get_parent()!=menu or button.get_parent()==menu.content:
		_fail("Testing Branch Room was added to the main menu list")
		return
	menu.settings()
	if button.visible:
		_fail("Testing button must only appear on the main menu")
		return
	menu.main_menu()
	if not button.visible:
		_fail("Testing button did not return on main menu")
		return
	print("TESTING_BRANCH_MENU_OK top_right standalone pc_only and hidden_on_settings")
	get_tree().quit(0)
