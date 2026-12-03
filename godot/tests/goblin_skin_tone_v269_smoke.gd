extends SceneTree
## Race and Appearance swatches must select and persist all Goblin skin tones.
const AP=preload("res://character_appearance.gd")
const RACES=preload("res://race_catalog.gd")

func _initialize()->void:call_deferred("_run")
func _run()->void:
	var creator:Control=(load("res://creator_workshop.tscn") as PackedScene).instantiate()
	root.add_child(creator)
	await process_frame
	creator._choose_race("Goblin")
	assert(creator.appearance["race"]=="Goblin")
	for i in range(6):
		var button:Button=creator.controls.get_node_or_null("RaceSkinSlot%d" % i)
		assert(button!=null,"Race palette colors must be clickable")
		button.pressed.emit()
		assert(creator.appearance["skin_slot"]==i)
		assert(creator.appearance["skin_color"]==RACES.tones("Goblin","")[i])
		assert(AP.settings()["skin_color"]==RACES.tones("Goblin","")[i])
	creator._select_page("Appearance")
	creator._show_category("Skin Tone")
	var chosen:Button=creator.controls.get_node_or_null("SkinSlot0")
	assert(chosen!=null)
	chosen.pressed.emit()
	assert(creator.appearance["skin_color"]==RACES.tones("Goblin","")[0])
	var custom:Button=creator.controls.get_node_or_null("SkinSlot6")
	assert(custom!=null)
	custom.pressed.emit()
	var picker:=creator.controls.get_node_or_null("SkinTonePicker") as ColorPickerButton
	assert(picker!=null)
	picker.color_changed.emit(Color("#3366CC"))
	assert(creator.appearance["skin_color"]==Color("#3366CC"))
	assert(int(creator.appearance["skin_slot"])==6)
	assert(AP.settings()["skin_color"]==Color("#3366CC"))
	creator.queue_free()
	await process_frame
	print("GOBLIN_SKIN_TONE_V269_OK: Race/Appearance swatches and custom color persisted")
	quit(0)
