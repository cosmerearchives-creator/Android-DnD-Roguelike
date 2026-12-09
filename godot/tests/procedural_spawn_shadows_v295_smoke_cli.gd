extends SceneTree
## Verify Eclipsed Wilds shows playable content only after the full spawn ring
## exists, and no longer rasterizes the dense forest into directional shadows.
const SCENE="res://procedural_expedition.tscn"
const LANDING=Vector2i.ZERO
func _initialize()->void:call_deferred("_run")
func fail(message:String)->void:
    printerr("SPAWN_SHADOWS_V295_FAIL "+message)
    quit(1)
func _run()->void:
    if change_scene_to_file(SCENE)!=OK:
        fail("cannot load Eclipsed Wilds");return
    for i in 3:await process_frame
    var game:Node3D=current_scene
    if game==null or game.procedural_expedition==null:
        fail("expedition scene absent");return
    var realm:Node3D=game.procedural_expedition
    if realm.spawn_preload_ready or game._gameplay_active:
        fail("gameplay activated before landing preload");return
    if realm.chunks.size()<1 or realm.chunks.size()>=9:
        fail("startup must begin before all nine sectors are ready");return
    if not game._sun.shadow_enabled or game._sun.directional_shadow_max_distance>43.0:
        fail("directional shadow distance not reduced");return
    if game._sun.directional_shadow_mode!=DirectionalLight3D.SHADOW_ORTHOGONAL:
        fail("cascaded shadow setting still active");return
    for i in 45:
        if game._gameplay_active and not realm.spawn_preload_ready:
            fail("gameplay entered before preloading finished");return
        await process_frame
        if realm.spawn_preload_ready:break
    if not realm.spawn_preload_ready or realm.spawn_preload_built!=9:
        fail("spawn ring never became ready: "+str(realm.report()));return
    for z in range(-1,2):
        for x in range(-1,2):
            var key:=Vector2i(x,z)
            var sector:Node3D=realm.chunks.get(key)
            if sector==null:
                fail("missing landing sector "+str(key));return
            var terrain_body:StaticBody3D=sector.get_node_or_null("TerrainCollider")
            if terrain_body==null or terrain_body.get_child_count()!=1:
                fail("landing sector missing physical collider "+str(key));return
            var collider:CollisionShape3D=terrain_body.get_child(0) as CollisionShape3D
            if collider==null or collider.shape==null:
                fail("landing sector collider shape not ready "+str(key));return
    for i in 4:await process_frame
    if not game._gameplay_started_once or not game._gameplay_active:
        fail("ready landing never opened gameplay");return
    var central:Node3D=realm.chunks.get(LANDING)
    var trees:=0
    for name in ["DetailedDarkwoodPines","SilverneedlePines","AncientBroadleafTrees",
                 "AmberCanopyTrees","GhostwoodTrees","WindGrass","MeadowWildflowers","GeneratedBasaltOutcrops"]:
        var item:MultiMeshInstance3D=central.find_child(name,true,false) as MultiMeshInstance3D
        if item==null:continue
        if name in ["GeneratedBasaltOutcrops"]:
            if item.cast_shadow!=GeometryInstance3D.SHADOW_CASTING_SETTING_ON:
                fail("rock shadow no longer enabled");return
        elif item.cast_shadow!=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF:
            fail(name+" still casts expensive shadows");return
        if name in ["DetailedDarkwoodPines","SilverneedlePines","AncientBroadleafTrees",
                 "AmberCanopyTrees","GhostwoodTrees"]:
            trees+=item.multimesh.instance_count
    if trees<4:fail("forest population missing after preload");return
    var before:int=realm.generated_count
    game.player.global_position=Vector3(180,2,180)
    for i in 25:await process_frame
    if realm.generated_count<=before:
        fail("normal terrain streaming stopped after initial preload");return
    print("SPAWN_SHADOWS_V295_OK preload=9 warmup=",realm.spawn_warmup_frames,
        " distance=",game._sun.directional_shadow_max_distance,
        " tree_instances=",trees," terrain_continues=true")
    quit(0)
