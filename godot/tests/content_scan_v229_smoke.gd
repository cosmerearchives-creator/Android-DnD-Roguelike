extends SceneTree
const LOADER=preload("res://asset_pack_installer.gd")
const ROOT="user://assetpacks/"
const FILE="v229-scan-cache-test.pck"

func _initialize()->void:call_deferred("_run")

func _run()->void:
    var folder:=DirAccess.open("user://")
    assert(folder!=null and folder.make_dir_recursive("assetpacks")==OK)
    var path:=ROOT+FILE
    var disk_path:=ProjectSettings.globalize_path(path)
    var source:=ProjectSettings.globalize_path("res://tests/content_bootstrap_v218_smoke.gd")
    var packer:=PCKPacker.new()
    assert(packer.pck_start(disk_path)==OK)
    assert(packer.add_file("res://v229-content-test-marker.txt",source)==OK)
    assert(packer.flush()==OK)
    var size:int=FileAccess.open(path,FileAccess.READ).get_length()
    var digest:=FileAccess.get_sha256(path)
    assert(digest.length()==64)
    var final_path:=ROOT+digest+".pck"
    assert(DirAccess.rename_absolute(disk_path,ProjectSettings.globalize_path(final_path))==OK)
    path=final_path
    disk_path=ProjectSettings.globalize_path(final_path)
    var actual:Dictionary={"id":"test-scan","file":FILE,"size":size,"sha256":digest}
    var absent:Dictionary={"id":"missing","file":"v229-missing.pck","size":937,"sha256":"a".repeat(64)}
    var cache_path:String=LOADER.VERIFY_CACHE_PATH
    if FileAccess.file_exists(cache_path):
        DirAccess.remove_absolute(ProjectSettings.globalize_path(cache_path))
    var first:=LOADER.new()
    root.add_child(first)
    first.packs=[actual,absent]
    first._scan_installed()
    assert(first.scan_active)
    # Worker SHA checks do not block the main render/event loop.
    await process_frame
    await _until_scan_done(first)
    assert(first.known_verified.has(path))
    assert(first.known_invalid.has(ROOT+"a".repeat(64)+".pck"))
    assert(first.full_hash_checks==1)
    assert(first.action.visible)
    assert(FileAccess.file_exists(cache_path))
    print("CONTENT_SCAN_V229_BACKGROUND_HASH_OK",first.full_hash_checks)
    first.queue_free()
    await process_frame
    var second:=LOADER.new()
    root.add_child(second)
    second.packs=[actual,absent]
    second._scan_installed()
    await _until_scan_done(second)
    assert(second.known_verified.has(path))
    assert(second.full_hash_checks==0)
    assert(second.action.visible)
    assert(second._verified(actual))
    assert(second.full_hash_checks==0)
    print("CONTENT_SCAN_V229_RESTART_CACHE_OK",second.full_hash_checks)
    second.queue_free()
    await process_frame
    # A byte-count change invalidates the remembered proof and rejects the file
    # instead of silently mounting damaged content.
    var corrupt:=FileAccess.open(path,FileAccess.READ_WRITE)
    assert(corrupt!=null)
    corrupt.seek_end()
    corrupt.store_8(0)
    corrupt.close()
    var third:=LOADER.new()
    root.add_child(third)
    assert(not third._verified(actual))
    third.packs=[actual,absent]
    third._scan_installed()
    await _until_scan_done(third)
    assert(third.known_invalid.has(path))
    assert(not third.known_verified.has(path))
    assert(third.action.visible)
    third.queue_free()
    await process_frame
    DirAccess.remove_absolute(disk_path)
    if FileAccess.file_exists(cache_path):
        DirAccess.remove_absolute(ProjectSettings.globalize_path(cache_path))
    print("CONTENT_SCAN_V229_OK background hash, restart skip, missing pack, changed-file rejection")
    quit(0)

func _until_scan_done(node:Node)->void:
    for i in range(180):
        if not bool(node.get("scan_active")):return
        await process_frame
    assert(false,"Content scan worker failed to complete")
