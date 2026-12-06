extends SceneTree
## Main menu uses one centered, minimally framed layout at PC and Android resolutions.
func _initialize()->void:call_deferred("_run")
func fail(message:String)->void:
    printerr("UNIFIED_MENU_V244_FAILED: "+message)
    quit(1)
func _run()->void:
    for screen in [Vector2i(1280,720),Vector2i(1600,900),Vector2i(1024,576)]:
        root.size=screen
        var menu:Control=(load("res://front_menu.tscn") as PackedScene).instantiate()
        root.add_child(menu)
        menu.set_anchors_and_offsets_preset(Control.PRESET_TOP_LEFT)
        menu.size=Vector2(screen)
        await process_frame
        menu._refresh_menu_geometry()
        var art:=menu.find_child("MenuBackground",true,false) as ColorRect
        if art==null or art.color!=Color("#0c1015"):
            fail("Approved dark background not present");return
        var scroll:ScrollContainer=menu.menu_scroll
        var target_w:=minf(430.0,maxf(270.0,float(screen.x)*0.54))
        var target_h:=minf(590.0,maxf(220.0,float(screen.y)*0.85))
        if absf(scroll.custom_minimum_size.x-target_w)>1.0 or absf(scroll.custom_minimum_size.y-target_h)>1.0:
            fail("Responsive menu dimensions diverge at "+str(screen));return
        if not is_equal_approx(menu.content.custom_minimum_size.x,target_w-12.0):
            fail("Shared button width inconsistent");return
        await process_frame
        var expected_center:=Vector2(screen)*0.5
        var actual_center:=scroll.get_global_rect().get_center()
        if actual_center.distance_to(expected_center)>2.0:
            fail("Main menu not centered: "+str(actual_center));return
        var actual:Array[String]=[]
        for item in menu.content.get_children():
            if item is Button:
                actual.append(item.text)
                if absf(item.custom_minimum_size.y-54.0)>0.1:
                    fail("Button touch dimensions diverged");return
        if actual!=["New Character","Enter Hub","Mobile Combat Arena","Settings"]:
            fail("Unapproved main controls: "+str(actual));return
        print("UNIFIED_MENU_V244_LAYOUT_OK ",screen," buttons=",actual.size())
        menu.queue_free()
        await process_frame
    print("UNIFIED_MENU_V244_OK same simple layout for PC and Android")
    quit(0)
