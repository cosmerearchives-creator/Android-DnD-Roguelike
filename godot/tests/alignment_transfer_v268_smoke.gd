extends SceneTree
const TRANSFER=preload("res://alignment_profile_transfer.gd")
func _initialize()->void:call_deferred("_run")

func _write_fixture(id:String)->void:
	var cfg:=ConfigFile.new()
	match id:
		"appearance":
			cfg.set_value("appearance","head_offset_0",Vector3(0.06,-0.04,0.11))
			cfg.set_value("appearance","head_scale_0",1.12)
			cfg.set_value("appearance","hair_offset_1",Vector3(-0.15,0.2,0.04))
			cfg.set_value("appearance","beard_offset_0",Vector3(0.1,0.1,0.0))
			cfg.set_value("appearance","ear_rotation_1",Vector3(10,2,3))
			cfg.set_value("appearance","gender_positions",{"Male":{"head_offsets":[Vector3(1,2,3)]},"Female":{"head_offsets":[Vector3(4,5,6)]}})
			cfg.set_value("appearance","race_saved_states",{"Goblin":{"head_offset":Vector3(0.01,0.2,0.3)}})
		"weapon_fits":
			cfg.set_value("longsword__0__Main_Hand","position",Vector3(0.2,-0.08,0.17))
			cfg.set_value("longsword__0__Main_Hand","rotation",Vector3(30,0,65))
			cfg.set_value("longsword__0__Main_Hand","speeds",{"attack":1.2,"idle":0.8})
			cfg.set_value("longsword__0__Main_Hand","clip_positions",{"attack":{"position":[0.2,0.3,0.4],"rotation":[0,15,22],"scale":1.1}})
			cfg.set_value("longsword__0__Main_Hand","grip",{"enabled":true,"curl":[0.5,0.7,0.8,0.8,0.6]})
		"grip_anchors":
			cfg.set_value("hand","Female|Main Hand",Vector3(0.04,-0.02,0.09))
			cfg.set_value("weapon","longsword|0",Vector3(0.2,0,0))
		"preview_presets":
			cfg.set_value("presets","items",{"Fit One":{"position":Vector3(0.3,0.4,0.5),"scale":1.09}})
	assert(cfg.save(TRANSFER.FILES[id])==OK)

func _run()->void:
	for id in TRANSFER.FILES:_write_fixture(str(id))
	var expected:Dictionary={}
	for id in TRANSFER.FILES:
		expected[id]=FileAccess.get_file_as_string(TRANSFER.FILES[id])
	var bundle:Dictionary=TRANSFER.export_file()
	assert(bool(bundle.get("ok",false)),str(bundle))
	assert(bundle["sections"].size()==4)
	assert(FileAccess.file_exists(TRANSFER.EXPORT_PATH))
	var encoded:String=str(bundle["json"])
	assert(TRANSFER.inspect_json(encoded)["ok"])
	# Tampering with any byte must be rejected and must not touch current saves.
	var altered:Dictionary=JSON.parse_string(encoded)
	altered["sections"]["appearance"]["config"]="[appearance]\nhead_offset_0=Vector3(999,999,999)\n"
	assert(not bool(TRANSFER.inspect_json(JSON.stringify(altered)).get("ok",false)))
	assert(FileAccess.get_file_as_string(TRANSFER.FILES["appearance"])==expected["appearance"])
	# Same when a stranger sends a fake schema or a game-save file.
	altered=JSON.parse_string(encoded)
	altered["schema"]=999
	assert(not bool(TRANSFER.inspect_json(JSON.stringify(altered)).get("ok",false)))
	altered=JSON.parse_string(encoded)
	altered["sections"]["hero"]={"config":"[hero]\ngold=999\n","sha256":"x"}
	assert(not bool(TRANSFER.inspect_json(JSON.stringify(altered)).get("ok",false)))
	for id in TRANSFER.FILES:
		var cfg:=ConfigFile.new()
		cfg.set_value("appearance" if id=="appearance" else "test","temporary",1)
		assert(cfg.save(TRANSFER.FILES[id])==OK)
	var imported:Dictionary=TRANSFER.import_json(encoded)
	assert(imported["ok"],str(imported))
	for id in TRANSFER.FILES:
		assert(FileAccess.get_file_as_string(TRANSFER.FILES[id])==expected[id],"Mismatch: "+str(id))
		var saved:String=str(imported["backup"]).path_join(str(TRANSFER.FILES[id]).get_file())
		assert(FileAccess.file_exists(saved),"Missing backup "+str(id))
	# A second import never overwrites the first import's backups.
	var second:Dictionary=TRANSFER.import_json(encoded)
	assert(bool(second.get("ok",false)))
	assert(second["backup"]!=imported["backup"])
	# A partial import must not overwrite unrelated adjustment types.
	var single:Dictionary=JSON.parse_string(encoded)
	single["sections"]={"weapon_fits":single["sections"]["weapon_fits"]}
	assert(TRANSFER.inspect_json(JSON.stringify(single))["ok"])
	var before_appearance:String=FileAccess.get_file_as_string(TRANSFER.FILES["appearance"])
	assert(TRANSFER.import_json(JSON.stringify(single))["ok"])
	assert(FileAccess.get_file_as_string(TRANSFER.FILES["appearance"])==before_appearance)
	var scene:PackedScene=load("res://alignment_transfer_screen.tscn") as PackedScene
	assert(scene!=null)
	var ui:Control=scene.instantiate()
	root.add_child(ui)
	await process_frame
	assert(ui.find_child("AlignmentJSONInput",true,false) is TextEdit)
	assert(ui.find_child("AlignmentTransferStatus",true,false) is Label)
	ui._export()
	assert(not ui.export_text.is_empty())
	assert(ui.picker.use_native_dialog and ui.saver.use_native_dialog)
	var selected_file:String="user://alignment_test_save_as.json"
	ui._on_save_file(selected_file)
	assert(FileAccess.get_file_as_string(selected_file)==ui.export_text)
	ui._on_file(selected_file)
	assert(ui.source.text==ui.export_text)
	ui.importer.hide()
	ui.source.text=encoded
	ui._preview_import()
	assert(not ui.approved_text.is_empty())
	ui.importer.hide()
	ui.queue_free()
	await process_frame
	print("ALIGNMENT_TRANSFER_V268_OK")
	quit(0)
