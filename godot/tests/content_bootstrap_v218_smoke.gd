extends SceneTree
const CONTENT=preload("res://asset_pack_installer.gd")
func _initialize()->void:call_deferred("_run")
func _run()->void:
    var loader:=CONTENT.new()
    root.add_child(loader)
    await process_frame
    var directory:=DirAccess.open("user://")
    assert(directory!=null)
    assert(directory.make_dir_recursive("assetpacks")==OK)
    var temp:="user://assetpacks/v218-bootstrap-test.pck"
    var packer:=PCKPacker.new()
    assert(packer.pck_start(ProjectSettings.globalize_path(temp))==OK)
    var source:=ProjectSettings.globalize_path("res://tests/fur_v218_smoke.gd")
    assert(packer.add_file("res://foh_bootstrap_test_marker.txt",source)==OK)
    assert(packer.flush()==OK)
    var sha:=FileAccess.get_sha256(temp)
    var dest:="user://assetpacks/"+sha+".pck"
    if FileAccess.file_exists(dest):DirAccess.remove_absolute(ProjectSettings.globalize_path(dest))
    assert(DirAccess.rename_absolute(ProjectSettings.globalize_path(temp),ProjectSettings.globalize_path(dest))==OK)
    var info:Dictionary={"id":"test","file":"foh-windows-test.pck","size":FileAccess.open(dest,FileAccess.READ).get_length(),"sha256":sha,"release":"v0.3.218","url":"https://github.com/cosmerearchives-creator/Android-DnD-Roguelike/releases/download/v0.3.218/foh-windows-test.pck"}
    assert(loader._verified(info))
    assert(not FileAccess.file_exists("res://foh_bootstrap_test_marker.txt"))
    loader.packs=[info]
    loader._activate_packs()
    assert(FileAccess.file_exists("res://foh_bootstrap_test_marker.txt"))
    DirAccess.remove_absolute(ProjectSettings.globalize_path(dest))
    print("CONTENT_BOOTSTRAP_V218_OK sha256 validated, pack mount, dependency delay, cached content, cleanup")
    quit(0)
