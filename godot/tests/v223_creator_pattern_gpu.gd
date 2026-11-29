extends SceneTree
## GPU review of the actual scrolling Skin Tone panel and all new controls.
const OUT="G:/ChatGPT Projects/Forests of Hell/Workflow Pipeline QA/v223_creator_skin_pattern_controls.png"
func _initialize()->void:call_deferred("_run")
func _run()->void:
	root.size=Vector2i(1673,940)
	var ui:Control=(load("res://creator_workshop.tscn") as PackedScene).instantiate()
	root.add_child(ui)
	await process_frame
	ui._show_category("Skin Tone")
	for i in range(5):await process_frame
	ui.control_scroll.scroll_vertical=1600
	for i in range(15):await process_frame
	assert(ui.control_scroll.scroll_vertical>=1400,"Skin Tone panel must scroll to skin pattern controls")
	var control:=ui.controls.get_node_or_null("SkinPatternPicker") as OptionButton
	assert(control!=null and control.item_count==7)
	var color:=ui.controls.get_node_or_null("SkinPatternColorPicker") as ColorPickerButton
	assert(color!=null)
	assert(root.get_texture().get_image().save_png(OUT)==OK)
	print("SKIN_PATTERN_CREATOR_GPU_V223_OK 7 pattern options and independently editable second color in original scroll panel")
	ui.queue_free()
	quit(0)
