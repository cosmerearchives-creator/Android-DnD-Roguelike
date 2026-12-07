extends SceneTree
## CI-only supplemental mount check when the release reuses historic content PCKs.
## The complete historical pack integrity gate runs in plan_content_reuse_v221.py.
func _initialize()->void:
	call_deferred("_run")

func _run()->void:
	if OS.has_environment("FOH_INCREMENTAL_PARSE_ONLY"):
		print("INCREMENTAL_PACK_MOUNT_PARSE_OK")
		quit(0)
		return
	var folder:String=OS.get_environment("FOH_PACK_DIST")
	assert(not folder.is_empty(),"Missing pack export directory")
	var path:String=folder.path_join("content-windows.json")
	assert(FileAccess.file_exists(path),"Missing compact Windows manifest")
	var raw:Variant=JSON.parse_string(FileAccess.get_file_as_string(path))
	assert(raw is Dictionary and raw.get("platform","")=="windows")
	assert(raw.get("packs",[]).size()==6)
	var current_tag:String="v"+str(raw.get("versionName",""))
	var changed:int=0
	var reused:int=0
	for entry in raw["packs"]:
		var filename:String=str(entry.get("file",""))
		assert(filename.begins_with("foh-windows-") and filename.ends_with(".pck"))
		var file:String=folder.path_join(filename)
		if str(entry.get("release",""))!=current_tag:
			assert(not FileAccess.file_exists(file),"An unchanged PCK was unexpectedly regenerated")
			reused+=1
			continue
		assert(FileAccess.file_exists(file),"New PCK missing")
		assert(FileAccess.get_sha256(file)==str(entry.get("sha256","")),"New PCK checksum mismatch")
		assert(ProjectSettings.load_resource_pack(file,false),"New PCK cannot be mounted")
		changed+=1
	assert(changed+reused==raw.get("packs",[]).size() and changed+reused>0)
	print("INCREMENTAL_PACK_MOUNT_OK changed=",changed," reused_verified_remotely=",reused)
	quit(0)
