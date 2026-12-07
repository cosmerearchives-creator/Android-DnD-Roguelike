extends Control

func _ready()->void:
    call_deferred("_verify")

func _fail(message:String)->void:
    printerr("TESTING_BRANCH_MENU_FAIL: "+message)
    get_tree().quit(1)

func _verify()->void:
    await get_tree().process_frame
    var menu:Control=get_node("FrontMenu")
    if is_instance_valid(menu.testing_branch_button):
        _fail("Standalone testing shortcut must not appear on new main menu")
        return
    menu.settings()
    menu.dev_menu()
    var branch:=menu.content.get_node_or_null("Menu_Testing_Branch_Room") as Button
    if branch==null or branch.text!="Testing Branch Room":
        _fail("Testing Branch Room missing from Dev Menu")
        return
    if not branch.visible or branch.disabled:
        _fail("Testing Branch Room inaccessible in Dev Menu")
        return
    menu.main_menu()
    if menu.content.get_node_or_null("Menu_Testing_Branch_Room")!=null:
        _fail("Testing Branch Room leaked into main menu")
        return
    print("TESTING_BRANCH_MENU_OK testing_room_in_dev_menu_only")
    get_tree().quit(0)
