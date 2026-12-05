extends Node
const MENU=preload("res://pc_pause_menu.gd")
func _ready()->void:call_deferred("_check")
func _bad(reason:String)->void:
	printerr("PC_PAUSE_LAYOUT_FAIL "+reason)
	get_tree().quit(1)
func _check()->void:
	var panel:Control=MENU.new()
	get_tree().root.add_child(panel)
	panel.open_pause()
	for viewport in [Vector2i(1280,720),Vector2i(1600,900),Vector2i(1920,864)]:
		get_tree().root.size=viewport
		for i in 4:await get_tree().process_frame
		panel._fit()
		var canvas:Control=panel.get_node("Reference1600x900")
		for name in ["Resume","Speed1","Speed2","Speed3","Settings","ReturnToHub","ReturnToMainMenu"]:
			var button:Button=canvas.get_node_or_null(name)
			if button==null:_bad("Missing "+name);return
			var box:Rect2=button.get_global_rect()
			if box.position.x<0 or box.position.y<0 or box.end.x>float(viewport.x)+0.5 or box.end.y>float(viewport.y)+0.5:
				_bad("Button "+name+" outside viewport "+str(viewport)+": "+str(box));return
		print("PC_PAUSE_LAYOUT_OK "+str(viewport))
	panel.close_pause()
	print("PC_PAUSE_LAYOUT_PASS 1280x720 1600x900 1920x864")
	get_tree().quit(0)
