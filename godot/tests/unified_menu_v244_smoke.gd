extends SceneTree
## Shared menu geometry on PC and Android; no platform-dependent button sizes.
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
        var art:=menu.find_child("MenuBackground",true,false) as TextureRect
        if art==null or art.texture.resource_path!="res://menu_landscape.png" or art.stretch_mode!=TextureRect.STRETCH_KEEP_ASPECT_COVERED:
            fail("Original approved landscape background not shared");return
        var scroll:ScrollContainer=menu.menu_scroll
        var target_w:=minf(350.0,maxf(250.0,float(screen.x)*0.46))
        var target_h:=minf(500.0,maxf(250.0,float(screen.y)*0.83))
        if absf(scroll.custom_minimum_size.x-target_w)>1.0 or absf(scroll.custom_minimum_size.y-target_h)>1.0:
            fail("Compact responsive menu dimensions diverge at "+str(screen));return
        if not is_equal_approx(menu.content.custom_minimum_size.x,target_w-10.0):
            fail("Shared button width inconsistent");return
        await process_frame
        var expected_center:=Vector2(screen)*0.5
        var actual_center:=scroll.get_global_rect().get_center()
        if actual_center.distance_to(expected_center)>2.0:
            fail("Main menu not centered on full PC/Android viewport: "+str(screen)+" actual="+str(actual_center));return
        var found:=0
        var titles:=0
        for item in menu.content.get_children():
            if item is Button:
                found+=1
                if absf(item.custom_minimum_size.y-48.0)>0.1:
                    fail("PC/Android button touch proportions diverged");return
            elif item is Label and str(item.text) in ["FORESTS OF HELL","An adventure awaits"]:
                titles+=1
        if found<6 or titles!=2:
            fail("Main menu controls missing on "+str(screen));return
        print("UNIFIED_MENU_V244_LAYOUT_OK ",screen," buttons=",found," width=",target_w," height=",target_h)
        menu.queue_free()
        await process_frame
    print("UNIFIED_MENU_V244_OK same compact visual geometry for PC and Android")
    quit(0)
