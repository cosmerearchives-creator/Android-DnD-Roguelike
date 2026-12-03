extends Control
## User-controlled alignment profile export/import; no game saves or model assets.
const TRANSFER=preload("res://alignment_profile_transfer.gd")
var status:Label
var source:TextEdit
var export_text:String=""
var approved_text:String=""
var importer:ConfirmationDialog
var picker:FileDialog
var saver:FileDialog
var main_scroll:ScrollContainer

func _ready()->void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var backdrop:=ColorRect.new()
	backdrop.color=Color("#101512")
	backdrop.mouse_filter=Control.MOUSE_FILTER_IGNORE
	backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(backdrop)
	var center:=CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(center)
	var scroll:=ScrollContainer.new()
	main_scroll=scroll
	scroll.custom_minimum_size=Vector2.ZERO
	scroll.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	scroll.size_flags_vertical=Control.SIZE_EXPAND_FILL
	center.add_child(scroll)
	var panel:=PanelContainer.new()
	panel.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	var panel_style:=StyleBoxFlat.new()
	panel_style.bg_color=Color("#231b16")
	panel_style.border_color=Color("#a08050")
	panel_style.set_border_width_all(3)
	panel_style.set_content_margin_all(24)
	panel.add_theme_stylebox_override("panel",panel_style)
	scroll.add_child(panel)
	resized.connect(_update_layout)
	call_deferred("_update_layout")
	var column:=VBoxContainer.new()
	column.add_theme_constant_override("separation",12)
	panel.add_child(column)
	_add_label(column,"ALIGNMENT PROFILES",34)
	_add_label(column,"Transfer head, hair, beard, ear, weapon, grip and animation-fit settings. Character, inventory and quest saves are not included.",19)
	_add_button(column,"Export Alignment Profile",_export)
	_add_button(column,"Copy Last Export to Clipboard",_copy_export)
	_add_button(column,"Save Export as JSON File",_save_file)
	_add_label(column,"Android: Export opens the system share sheet with JSON text. Save Export lets you select a .json file location. If the native picker cannot save or open a file, use Share or Clipboard instead.",18)
	_add_label(column,"Import a saved JSON alignment profile (your current fitting files will be backed up first):",21)
	source=TextEdit.new()
	source.name="AlignmentJSONInput"
	source.custom_minimum_size=Vector2(0,150)
	source.placeholder_text="Paste the complete alignment JSON here, or choose a JSON file."
	source.wrap_mode=TextEdit.LINE_WRAPPING_BOUNDARY
	source.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	column.add_child(source)
	_add_button(column,"Paste JSON from Clipboard",_paste)
	_add_button(column,"Choose JSON File",_choose_file)
	_add_button(column,"Validate and Import (with backup)",_preview_import)
	status=_add_label(column,"No alignment profile exported or imported.",18)
	status.name="AlignmentTransferStatus"
	status.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	_add_button(column,"Back to Main Menu",func():get_tree().change_scene_to_file("res://front_menu.tscn"))
	importer=ConfirmationDialog.new()
	importer.title="Import Alignment Profile"
	importer.confirmed.connect(_apply_import)
	add_child(importer)
	picker=FileDialog.new()
	picker.file_mode=FileDialog.FILE_MODE_OPEN_FILE
	picker.access=FileDialog.ACCESS_FILESYSTEM
	picker.use_native_dialog=true
	picker.add_filter("*.json","Alignment JSON")
	picker.file_selected.connect(_on_file)
	add_child(picker)
	saver=FileDialog.new()
	saver.file_mode=FileDialog.FILE_MODE_SAVE_FILE
	saver.access=FileDialog.ACCESS_FILESYSTEM
	saver.use_native_dialog=true
	saver.add_filter("*.json","Alignment JSON")
	saver.file_selected.connect(_on_save_file)
	add_child(saver)

func _update_layout()->void:
	if not is_instance_valid(main_scroll):return
	var area:Vector2=size if size.x>0.0 and size.y>0.0 else get_viewport_rect().size
	main_scroll.custom_minimum_size=Vector2(maxf(250.0,minf(740.0,area.x-24.0)),maxf(180.0,minf(550.0,area.y-20.0)))

func _add_label(parent:Control,value:String,font_size:int)->Label:
	var label:=Label.new()
	label.text=value
	label.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	label.add_theme_font_size_override("font_size",font_size)
	label.add_theme_color_override("font_color",Color("#efdab2"))
	parent.add_child(label)
	return label

func _add_button(parent:Control,caption:String,callback:Callable)->Button:
	var b:=Button.new()
	b.text=caption
	b.custom_minimum_size.y=52
	b.add_theme_font_size_override("font_size",20)
	b.pressed.connect(callback)
	parent.add_child(b)
	return b

func _export()->void:
	var result:Dictionary=TRANSFER.export_file()
	if not bool(result.get("ok",false)):
		status.text="Export failed: "+str(result.get("error","unknown error"))
		return
	export_text=str(result["json"])
	var names:String=", ".join(result["sections"])
	status.text="Export ready: %s\nSections: %s" % [str(result["path"]),names]
	if OS.has_feature("android"):
		if _android_share(export_text):
			status.text+="\nSystem share sheet opened. Choose a destination to keep the JSON text."
		else:
			DisplayServer.clipboard_set(export_text)
			status.text+="\nShare sheet unavailable; JSON copied to clipboard. Paste into a note or email."

func _android_share(payload:String)->bool:
	if not OS.has_feature("android") or not Engine.has_singleton("AndroidRuntime"):return false
	var runtime=Engine.get_singleton("AndroidRuntime")
	var activity=runtime.getActivity()
	if activity==null:return false
	var intent_class=JavaClassWrapper.wrap("android.content.Intent")
	var intent=intent_class.new()
	intent.setAction("android.intent.action.SEND")
	intent.setType("text/plain")
	intent.putExtra("android.intent.extra.SUBJECT","Forests of Hell Alignment Profile.json")
	intent.putExtra("android.intent.extra.TEXT",payload)
	var chooser=intent_class.createChooser(intent,"Share Forests of Hell alignment")
	activity.startActivity(chooser)
	return true

func _copy_export()->void:
	if export_text.is_empty():
		status.text="Export a profile first."
		return
	DisplayServer.clipboard_set(export_text)
	status.text="Alignment JSON copied. Paste into a message or save as a .json file."

func _save_file()->void:
	if export_text.is_empty():
		var result:Dictionary=TRANSFER.export_file()
		if not bool(result.get("ok",false)):
			status.text="Export failed: "+str(result.get("error","unknown error"))
			return
		export_text=str(result["json"])
	saver.current_file="forests-of-hell-alignment.json"
	saver.popup_centered_ratio(0.8)

func _on_save_file(path:String)->void:
	var file:=FileAccess.open(path,FileAccess.WRITE)
	if file==null:
		status.text="Could not save at the selected location; use Share or Copy JSON instead."
		return
	file.store_string(export_text)
	file.close()
	status.text="Alignment JSON saved to: "+path

func _paste()->void:
	var value:String=DisplayServer.clipboard_get()
	if value.length()>TRANSFER.MAX_PROFILE_BYTES:
		status.text="Clipboard profile exceeds the allowed size."
		return
	source.text=value
	status.text="Clipboard pasted. Validate before importing."

func _choose_file()->void:
	picker.popup_centered_ratio(0.8)

func _on_file(path:String)->void:
	var file:=FileAccess.open(path,FileAccess.READ)
	if file==null:
		status.text="Could not read selected JSON file."
		return
	if file.get_length()>TRANSFER.MAX_PROFILE_BYTES:
		status.text="Selected file exceeds the allowed size."
		file.close()
		return
	source.text=file.get_as_text()
	file.close()
	_preview_import()

func _preview_import()->void:
	approved_text=""
	var data:String=source.text.strip_edges()
	var outcome:Dictionary=TRANSFER.inspect_json(data)
	if not bool(outcome.get("ok",false)):
		status.text="Profile rejected: "+str(outcome.get("error","invalid profile"))
		return
	approved_text=data
	importer.dialog_text="Replace these local alignment sections?\n%s\n\nExisting files will be backed up. Only the listed alignment files are affected." % "\n".join(outcome["names"])
	status.text="Validated: "+", ".join(outcome["names"])+". Confirm to import."
	importer.popup_centered()

func _apply_import()->void:
	if approved_text.is_empty():return
	var outcome:Dictionary=TRANSFER.import_json(approved_text)
	approved_text=""
	if bool(outcome.get("ok",false)):
		status.text="Alignment imported. Backup: %s\nReopen the creator or fitting room to refresh saved settings." % str(outcome["backup"])
	else:
		status.text="Import failed: "+str(outcome.get("error","unknown error"))
