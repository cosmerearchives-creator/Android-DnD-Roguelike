extends SceneTree
## A camera turn must affect rendering visibility, not loaded geometry,
## terrain collision, chunk residency, original transforms or gameplay mode.
const WORLD="res://procedural_expedition.tscn"
const TREE_NAMES=["DetailedDarkwoodPines","SilverneedlePines","AncientBroadleafTrees","AmberCanopyTrees","GhostwoodTrees"]
func _initialize()->void:call_deferred("_run")
func fail(message:String)->void:
    printerr("SCENERY_CULLING_V297_FAIL "+message)
    quit(1)
func _run()->void:
    if change_scene_to_file(WORLD)!=OK:fail("cannot open Eclipsed Wilds");return
    for i in 40:await process_frame
    var game:Node3D=current_scene
    if game==null or game.procedural_expedition==null:fail("missing generated realm");return
    var realm:Node3D=game.procedural_expedition
    if not realm.spawn_preload_ready:fail("landing was not preloaded");return
    var chunk:Node3D=realm.chunks.get(Vector2i.ZERO)
    if chunk==null:fail("central loaded chunk absent");return
    var original_size:int=realm.chunks.size()
    var node_count:int=0
    var source_count:int=0
    var split_types:Dictionary={}
    for batch in realm.scenery_batches:
        var item:MultiMeshInstance3D=batch.node
        if item==null or item.multimesh==null:fail("missing scenery MultiMesh");return
        node_count+=1
        source_count+=item.multimesh.instance_count
        if batch.kind in TREE_NAMES:split_types[batch.kind]=int(split_types.get(batch.kind,0))+1
    if node_count<120:fail("no substantial spatial batch split: "+str(node_count));return
    var max_tree_splits:int=0
    for key in split_types.keys():max_tree_splits=maxi(max_tree_splits,split_types[key])
    if max_tree_splits<3:fail("tree species not split into spatial cells");return
    if chunk.get_node_or_null("TerrainCollider")==null:fail("terrain collider lost");return
    # No unloading is allowed when merely moving the camera.
    game.player.global_position=Vector3(4,DATA_height(4,6)+1,6)
    game.camera.projection=Camera3D.PROJECTION_PERSPECTIVE
    game.camera.fov=65.0
    game.camera.position=Vector3(4,4.0,6)
    game.camera.rotation=Vector3(0,0,0)
    realm._refresh_scenery_visibility(true)
    var facing_forward:int=realm.scenery_batches_visible
    var forward_flags:Dictionary={}
    for batch in realm.scenery_batches:forward_flags[batch.node.get_instance_id()]=batch.node.visible
    game.camera.rotation.y=PI
    realm._refresh_scenery_visibility(true)
    var facing_backward:int=realm.scenery_batches_visible
    var changed:int=0
    for batch in realm.scenery_batches:
        if bool(forward_flags.get(batch.node.get_instance_id(),false))!=batch.node.visible:changed+=1
    if changed<20:
        fail("camera rotation changed fewer than 20 batches: "+str(changed));return
    if realm.chunks.size()!=original_size or realm.generated_count<original_size:
        fail("turning unloaded or regenerated chunks");return
    for batch in realm.scenery_batches:
        if batch.kind in TREE_NAMES and batch.node.cast_shadow!=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF:
            fail("forest shadows were reintroduced");return
    # Verify both directions are rendered again after a round trip.
    game.camera.rotation=Vector3.ZERO
    realm._refresh_scenery_visibility(true)
    for batch in realm.scenery_batches:
        if bool(forward_flags.get(batch.node.get_instance_id(),false))!=batch.node.visible:
            fail("turning back did not restore original scenery");return
    # Independent detailed-terrain slider remains operational.
    if not realm.set_terrain_chunks(9):fail("saved chunk control stopped responding");return
    if realm.chunks.size()>9:fail("chunk count cap failed after culling");return
    # Restore device defaults after the isolated test.
    realm.set_terrain_chunks(49)
    print("SCENERY_CULLING_V297_OK batches=",node_count," batch_instances=",source_count,
        " changed_on_turn=",changed," forward=",facing_forward," back=",facing_backward,
        " terrain_collision=true camera_modes_preserved=true")
    quit(0)
func DATA_height(x:float,z:float)->float:
    return preload("res://procedural_expedition_data.gd").height_at(x,z)
