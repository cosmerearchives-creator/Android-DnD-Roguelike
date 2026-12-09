extends SceneTree
## Android must receive the full desktop-crafted visual geometry, not the
## original sparse 16-tree/650-grass simplified world from v292.
const DATA=preload("res://procedural_expedition_data.gd")
const WORLD="res://procedural_expedition.tscn"

func _initialize()->void:call_deferred("_run")

func fail(reason:String)->void:
    printerr("FULL_FIDELITY_MOBILE_V293_FAIL "+reason)
    quit(1)

func _run()->void:
    if OS.get_environment("FOH_TEST_MOBILE_STARTUP")!="1":
        fail("run with Android simulation enabled");return
    if change_scene_to_file(WORLD)!=OK:
        fail("cannot load showcase scene");return
    for i in 12:await process_frame
    var game:Node3D=current_scene
    if game==null or game.procedural_expedition==null:
        fail("procedural game scene missing");return
    if game.pc_mode:
        fail("simulation is accidentally using the PC UI/platform");return
    var terrain:Node3D=game.procedural_expedition
    if not terrain.pc_high or game.camera.far<600.0:
        fail("mobile geometry or camera still reduced from desktop");return
    var report:Dictionary=terrain.report()
    if not bool(report.mobile) or not bool(report.desktop_visual_fidelity):
        fail("reported Android platform and full visual fidelity disagree");return
    var distant:MeshInstance3D=terrain.get_node_or_null("GeneratedDistantMountainRelief")
    if distant==null or distant.mesh==null or distant.mesh.surface_get_array_len(0)<25000:
        fail("continuous detailed 2km mountain horizon not generated");return
    if terrain.landmarks.size()<8:
        fail("watchtower/citadel/falls destinations missing");return
    if terrain.get_node_or_null("GeneratedSilverRiver")==null:
        fail("procedural long river missing");return
    var sky:ProceduralSkyMaterial=game._world_environment.environment.sky.sky_material
    if sky==null or sky.sky_cover==null:
        fail("fractal cloud cover missing");return
    var pine:Mesh=terrain.large_pine_mesh
    var broad:Mesh=terrain.broadleaf_model
    if pine==null or broad==null or pine.get_surface_count()!=2 or broad.get_surface_count()!=2:
        fail("branching foliage material surfaces missing");return
    # v294 intentionally lowers only tree geometry, preserving real bark
    # branches and shaped foliage (never cone/blob placeholder models).
    var pine_leaves:int=pine.surface_get_array_len(1)
    var broad_leaves:int=broad.surface_get_array_len(1)
    if pine_leaves<4500 or pine_leaves>9000 or broad_leaves<1500 or broad_leaves>3000:
        fail("tree canopy did not retain the expected reduced but branched mesh: pine="+str(pine_leaves)+" broad="+str(broad_leaves));return
    if terrain.flower_mesh==null or terrain.flower_mesh.surface_get_array_len(0)<20:
        fail("generated wildflower mesh missing");return
    var biome:Node3D=terrain.chunks.get(Vector2i.ZERO)
    if not is_instance_valid(biome):
        fail("spawn terrain chunk absent");return
    for name in ["GeneratedMountainTerrain","TerrainCollider","DetailedDarkwoodPines",
                 "AncientBroadleafTrees","MeadowWildflowers","ThreeDimensionalFerns","WindGrass"]:
        if biome.find_child(name,true,false)==null:
            fail("desktop quality scatter missing on Android: "+name);return
    var flowers=biome.find_child("MeadowWildflowers",true,false) as MultiMeshInstance3D
    var grass=biome.find_child("WindGrass",true,false) as MultiMeshInstance3D
    if flowers==null or flowers.multimesh.instance_count<100:
        fail("wildflower density too low");return
    if grass==null or grass.multimesh.instance_count<2000:
        fail("desktop-scale 3D grass density not being rendered on Android");return
    var grass_count:int=grass.multimesh.instance_count
    var flowers_count:int=flowers.multimesh.instance_count
    var tour:Node=game.expedition_controller
    for i in 6:
        tour.visit_next_landmark()
        for tick in 3:await process_frame
    if terrain.landmarks["StormglassWatchtower"].get("node",null)==null:
        fail("new far mountain landmark did not stream in");return
    if terrain.chunks.size()>49:
        fail("full-fidelity mobile streamed more than 49 detailed chunks");return
    var rss:int=roundi(OS.get_static_memory_usage()/1048576.0)
    print("FULL_FIDELITY_MOBILE_V293_OK far=",game.camera.far,
        " pine_leaves=",pine.surface_get_array_len(1),
        " broadleaf_leaves=",broad.surface_get_array_len(1),
        " flora=",grass_count,
        " flowers=",flowers_count,
        " resident_chunks=",terrain.chunks.size()," static_MiB=",rss)
    quit(0)
