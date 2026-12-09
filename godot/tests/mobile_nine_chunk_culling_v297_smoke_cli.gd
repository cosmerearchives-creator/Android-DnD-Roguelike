extends SceneTree
## Verify the user's actual low-detail streaming configuration: nine loaded
## sectors, 3D grass OFF, with live directional culling and no reload on turn.
const SETTINGS=preload("res://expedition_terrain_settings.gd")
const GRASS=preload("res://grass_preferences.gd")
func _initialize()->void:call_deferred("_run")
func fail(reason:String)->void:
    printerr("MOBILE_NINE_CULLING_V297_FAIL "+reason)
    quit(1)
func _run()->void:
    if not SETTINGS.save_chunks(9) or not GRASS.save_enabled(false):
        fail("cannot configure isolated low-residency test");return
    if change_scene_to_file("res://procedural_expedition.tscn")!=OK:
        fail("scene missing");return
    for i in 35:await process_frame
    var game:Node3D=current_scene
    var realm:Node3D=game.procedural_expedition
    if realm==null or not realm.spawn_preload_ready:
        fail("world did not preload");return
    var report:Dictionary=realm.report()
    if int(report.resident_chunks)!=9 or int(report.selected_terrain_chunks)!=9:
        fail("9 chunk cap broken: "+str(report));return
    if bool(report.grass_enabled):fail("3D grass should be off");return
    if int(report.scenery_batches_total)>450 or int(report.scenery_batches_total)<70:
        fail("unexpected render batch overhead at 9 chunks: "+str(report.scenery_batches_total));return
    game.camera.projection=Camera3D.PROJECTION_PERSPECTIVE
    game.camera.global_position=Vector3(0,3,0)
    game.camera.rotation=Vector3.ZERO
    realm._refresh_scenery_visibility(true)
    var front:int=realm.scenery_batches_visible
    var prior:int=realm.generated_count
    game.camera.rotation.y=PI
    realm._refresh_scenery_visibility(true)
    var back:int=realm.scenery_batches_visible
    if front<1 or back<1 or front>=realm.scenery_batches.size() or back>=realm.scenery_batches.size():
        fail("directional rendering did not exclude scenery");return
    if prior!=realm.generated_count or realm.chunks.size()!=9:
        fail("turning caused new terrain generation");return
    if not SETTINGS.save_chunks(49):fail("could not restore chunk default");return
    print("MOBILE_NINE_CULLING_V297_OK loaded=",realm.chunks.size(),
        " batches=",realm.scenery_batches_total," visible_forward=",front,
        " visible_backward=",back," grass=OFF no_regeneration=true")
    quit(0)
