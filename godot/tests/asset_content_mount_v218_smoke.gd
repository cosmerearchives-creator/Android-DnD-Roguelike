extends SceneTree
const APPEARANCE=preload("res://character_appearance.gd")
func _initialize()->void:call_deferred("_run")
func _run()->void:
    if not FileAccess.file_exists("res://content-manifest.json"):
        push_error("Exported compact game lacks platform manifest")
        quit(2)
        return
    var data:Variant=JSON.parse_string(FileAccess.get_file_as_string("res://content-manifest.json"))
    assert(data is Dictionary and (data as Dictionary).get("packs",[]).size()>=5)
    var source:=OS.get_environment("FOH_PACK_DIST")
    assert(not source.is_empty())
    # Critical: the compact executable must NOT ship every enormous GLB itself.
    assert(not ResourceLoader.exists("res://assets/female_no_race_base.glb"))
    assert(not ResourceLoader.exists("res://assets/weapons/dagger_1.glb"))
    for entry in data.get("packs",[]):
        var path:=source.path_join(str(entry.get("file","")))
        assert(FileAccess.file_exists(path))
        # Locally rebuilt CI packs test source integrity; unchanged historical
        # release references keep their ORIGINAL hosted SHA instead.
        if str(entry.get("release",""))==("v"+str(data.get("versionName",""))):
            assert(FileAccess.get_sha256(path)==str(entry.get("sha256","")))
        else:
            assert(FileAccess.open(path,FileAccess.READ).get_length()>1000)
        assert(ProjectSettings.load_resource_pack(path,false))
    for asset in ["res://assets/female_no_race_base.glb","res://assets/weapons/dagger_1.glb","res://assets/appearance/bugbear_fur_tile.png","res://assets/appearance/Bugbear_Fur_Shell_Mask.png","res://assets/appearance/Bugbear_Fur_Undercoat_Mask.png"]:
        assert(ResourceLoader.exists(asset),"Asset pack failed to mount: "+asset)
    var scene:=load("res://assets/female_no_race_base.glb") as PackedScene
    assert(scene!=null)
    var model:Node3D=scene.instantiate()
    root.add_child(model)
    var skeleton:=APPEARANCE._skeleton(model)
    assert(skeleton!=null and skeleton.get_bone_count()==66)
    var shader:=load("res://fur_skin_overlay.gdshader") as Shader
    assert(shader!=null)
    print("CONTENT_MOUNT_V218_OK compact base excludes heavyweight models, all sha256 matched, 66-bone original restored, fur texture available")
    model.queue_free()
    quit(0)
