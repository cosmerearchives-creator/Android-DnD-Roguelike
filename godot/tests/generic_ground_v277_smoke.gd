extends SceneTree
## v277: six connected terrain materials replace the old ground-cover pipeline.
const TERRAIN = preload("res://terrain_layer.gd")
func _initialize()->void:call_deferred("_run")
func fail(why:String)->void:
    printerr("GENERIC_GROUND_V277_FAILED: "+why)
    quit(1)
func _run()->void:
    var terrain:Node3D=TERRAIN.new()
    root.add_child(terrain)
    await process_frame
    if terrain.KINDS.size()!=6 or terrain.terrain_counts.size()!=6:
        fail("Missing one of six material categories");return
    var colors=load("res://generated_ground/six_terrain_atlas.png") as Texture2D
    var masks=load("res://generated_ground/47_blob_connection_masks.png") as Texture2D
    if colors==null or masks==null or colors.get_size()!=Vector2(1560,1040) or masks.get_size()!=Vector2(1024,768):
        fail("Generic albedo or 47-mask tile atlas missing");return
    for kind in terrain.KINDS:
        var sheet=load("res://generated_ground/%s_47_autotile.png" % kind) as Texture2D
        if sheet==null or sheet.get_size()!=Vector2(1024,768):
            fail("Missing full edge and corner tilemap for "+kind);return
    if terrain.material.get_shader_parameter("biome_map")==null or terrain.material.get_shader_parameter("ground_atlas")==null:
        fail("Runtime atlas shader not bound");return
    var map:Image=(terrain.material.get_shader_parameter("biome_map") as Texture2D).get_image()
    var total=0
    for count in terrain.terrain_counts.values():total+=int(count)
    if total!=map.get_width()*map.get_height() or total!=146*146:
        fail("Ground topology contains holes");return
    for x in range(TERRAIN.MIN_X,TERRAIN.MAX_X+1):
        for z in range(TERRAIN.MIN_Z,TERRAIN.MAX_Z+1):
            var id:int=TERRAIN.KINDS.find(terrain._type_at(x,z))+1
            if map.get_pixel(x-TERRAIN.MIN_X,z-TERRAIN.MIN_Z).r8!=id:
                fail("Biome map inaccurate at "+str(Vector2i(x,z)));return
    var cfg=ConfigFile.new()
    terrain.set_blend_inches(11.0)
    if cfg.load(TERRAIN.STORAGE)!=OK or absf(float(cfg.get_value("terrain","edge_blend_inches",0.0))-11.0)>0.01:
        fail("Edge blending persistence broken");return
    terrain.set_blend_inches(6.0)
    var world:Node3D=(load("res://world.tscn") as PackedScene).instantiate()
    root.add_child(world)
    if world.ground_cover_layer!=null or world.get_node_or_null("GroundTileStream")==null:
        fail("Legacy ground cover still active or new ground not streamed");return
    if world.terrain_layer.material!=world.get_node("GroundTileStream").material:
        fail("Streamed mesh is not using generic ground shader");return
    # Authored counts are attempts; the existing center clearings skip placements.
    var partition_count:=0
    for jobs in world.chunk_jobs.values():partition_count+=jobs.size()
    if world.scenery_jobs.size()<400 or world.scenery_jobs.size()>420 or partition_count!=world.scenery_jobs.size():
        fail("Scenery partition lost authored placements");return
    for job in world.scenery_jobs:
        if job.position.length()<(8.0 if job.kind=="tree" else 3.0):
            fail("Existing spawn clearing was not preserved");return
    print("GENERIC_GROUND_V277_OK six=6 blob_patterns=47 atlas=1560x1040 tiles=146x146 cover_removed=true")
    quit(0)
