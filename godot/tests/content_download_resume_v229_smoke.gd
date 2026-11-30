extends SceneTree
const LOADER=preload("res://asset_pack_installer.gd")
const ROOT="user://assetpacks/"

func _initialize()->void:call_deferred("_run")

func _create_pack(marker:String)->Dictionary:
    var folder:=DirAccess.open("user://")
    assert(folder!=null and folder.make_dir_recursive("assetpacks")==OK)
    var raw:="user://assetpacks/v229-generated-"+marker+".pck"
    var raw_abs:=ProjectSettings.globalize_path(raw)
    var packer:=PCKPacker.new()
    assert(packer.pck_start(raw_abs)==OK)
    var source:=ProjectSettings.globalize_path("res://tests/content_bootstrap_v218_smoke.gd")
    assert(packer.add_file("res://v229-"+marker+".txt",source)==OK)
    assert(packer.flush()==OK)
    var size:int=FileAccess.open(raw,FileAccess.READ).get_length()
    var digest:String=FileAccess.get_sha256(raw)
    return {"file":"foh-windows-"+marker+".pck","sha256":digest,"size":size,"id":marker,"raw":raw,"final":ROOT+digest+".pck","part":ROOT+digest+".pck.part","resume":ROOT+digest+".pck.resume"}

func _write_bytes(path:String,bytes:PackedByteArray)->void:
    var f:=FileAccess.open(path,FileAccess.WRITE)
    assert(f!=null)
    f.store_buffer(bytes)
    f.close()

func _wait_final(info:Dictionary)->void:
    for i in range(300):
        if FileAccess.file_exists(info["final"]):return
        await process_frame
    assert(false,"Download finalization failed to create the valid final pack")

func _run()->void:
    # A full .part from an interrupted previous launch must be verified, not
    # deleted or re-downloaded. This intentionally bypasses HTTP networking.
    var complete:=_create_pack("complete")
    assert(DirAccess.rename_absolute(ProjectSettings.globalize_path(complete["raw"]),ProjectSettings.globalize_path(complete["part"]))==OK)
    var old:=LOADER.new()
    root.add_child(old)
    old.packs=[complete]
    old.loading=true
    old.required_total=int(complete["size"])
    old._next()
    assert(old.download_verify_thread!=null)
    await _wait_final(complete)
    await process_frame
    assert(FileAccess.file_exists(complete["final"]))
    assert(not FileAccess.file_exists(complete["part"]))
    assert(FileAccess.file_exists("res://v229-complete.txt"))
    print("CONTENT_V229_COMPLETE_PART_RECOVERY_OK")

    # Resuming from HTTP 206 merges only the remaining bytes on a worker.
    var partial:=_create_pack("resume")
    var bytes:PackedByteArray=FileAccess.get_file_as_bytes(partial["raw"])
    var prefix:int=int(bytes.size()/3)
    _write_bytes(partial["part"],bytes.slice(0,prefix))
    _write_bytes(partial["resume"],bytes.slice(prefix))
    DirAccess.remove_absolute(ProjectSettings.globalize_path(partial["raw"]))
    var resumed:=LOADER.new()
    root.add_child(resumed)
    resumed.packs=[partial]
    resumed.loading=true
    resumed.index=0
    resumed.current_part=partial["part"]
    resumed.current_resume=partial["resume"]
    resumed._start_download_worker(partial,206,prefix)
    assert(resumed.download_verify_thread!=null)
    await _wait_final(partial)
    await process_frame
    assert(not FileAccess.file_exists(partial["part"]))
    assert(not FileAccess.file_exists(partial["resume"]))
    assert(FileAccess.file_exists("res://v229-resume.txt"))
    print("CONTENT_V229_RESUME_206_OK")

    # Some CDNs return HTTP 200 despite Range; replace stale part with
    # the complete response in the worker instead of appending twice.
    var ignored:=_create_pack("ignored-range")
    var all_bytes:PackedByteArray=FileAccess.get_file_as_bytes(ignored["raw"])
    _write_bytes(ignored["part"],all_bytes.slice(0,int(all_bytes.size()/4)))
    _write_bytes(ignored["resume"],all_bytes)
    DirAccess.remove_absolute(ProjectSettings.globalize_path(ignored["raw"]))
    var http200:=LOADER.new()
    root.add_child(http200)
    http200.packs=[ignored]
    http200.loading=true
    http200.current_part=ignored["part"]
    http200.current_resume=ignored["resume"]
    http200._start_download_worker(ignored,200,int(all_bytes.size()/4))
    await _wait_final(ignored)
    await process_frame
    assert(not FileAccess.file_exists(ignored["part"]))
    assert(not FileAccess.file_exists(ignored["resume"]))
    assert(FileAccess.file_exists("res://v229-ignored-range.txt"))
    print("CONTENT_V229_RANGE_IGNORED_200_OK")

    # Same-size corruption must not be trusted as a complete download,
    # and must not be recorded in the persistent trusted cache.
    var broken:=_create_pack("corrupt")
    var corrupted:PackedByteArray=FileAccess.get_file_as_bytes(broken["raw"])
    corrupted[corrupted.size()-1]=(int(corrupted[corrupted.size()-1])+17)%256
    _write_bytes(broken["part"],corrupted)
    DirAccess.remove_absolute(ProjectSettings.globalize_path(broken["raw"]))
    var bad:=LOADER.new()
    root.add_child(bad)
    bad.packs=[broken]
    bad.loading=true
    bad.current_part=broken["part"]
    bad.current_resume=broken["resume"]
    bad._start_download_worker(broken,200,0)
    for i in range(300):
        if bad.download_verify_thread==null:break
        await process_frame
    assert(bad.download_verify_thread==null)
    assert(not FileAccess.file_exists(broken["final"]))
    assert(not FileAccess.file_exists(broken["part"]))
    assert(bad.action.visible)
    print("CONTENT_V229_CORRUPT_PART_REJECTED_OK")

    for info in [complete,partial,ignored,broken]:
        if FileAccess.file_exists(info["final"]):
            DirAccess.remove_absolute(ProjectSettings.globalize_path(info["final"]))
    print("CONTENT_DOWNLOAD_V229_OK complete partial recovery, resumed 206, ignored-range 200, corrupted rejection")
    quit(0)
