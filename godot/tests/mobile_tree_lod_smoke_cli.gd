extends SceneTree
## Phone tree levels: a lighter near tree and a distant stand-in per species.
## Desktop trees must stay exactly as they were; phones must draw far fewer
## triangles; and a render cell must never show both levels at once.
const TREES=preload("res://procedural_expedition_foliage.gd")
const PHONE=preload("res://phone_quality.gd")
const WORLD="res://procedural_expedition.tscn"
const TREE_NAMES=["DetailedDarkwoodPines","SilverneedlePines","AncientBroadleafTrees","AmberCanopyTrees","GhostwoodTrees"]
## Desktop leaf-vertex counts at the time phone levels were added (v294 meshes).
const DESKTOP_LEAF_VERTICES={"pine0":7200,"pine1":7200}

func _initialize()->void:call_deferred("_run")
func fail(message:String)->void:
    printerr("MOBILE_TREE_LOD_FAIL "+message)
    quit(1)

func _triangles(mesh:ArrayMesh)->int:
    var total:int=0
    for s in mesh.get_surface_count():total+=mesh.surface_get_array_len(s)/3
    return total

func _run()->void:
    var bark:=StandardMaterial3D.new()
    var leaves:=StandardMaterial3D.new()
    var desktop_total:int=0
    var near_total:int=0
    for species in [
        {"id":"pine","pine":true,"variant":0},
        {"id":"silver pine","pine":true,"variant":1},
        {"id":"broadleaf","pine":false,"variant":0},
        {"id":"autumn","pine":false,"variant":1},
        {"id":"ashen","pine":false,"variant":2}
    ]:
        var v:int=species.variant
        var full:ArrayMesh=TREES.pine(bark,leaves,v) if species.pine else TREES.broadleaf(bark,leaves,v)
        var near:ArrayMesh=TREES.pine(bark,leaves,v,1) if species.pine else TREES.broadleaf(bark,leaves,v,1)
        var far:ArrayMesh=TREES.pine_far(bark,leaves,v) if species.pine else TREES.broadleaf_far(bark,leaves,v)
        for mesh in [near,far]:
            if mesh.get_surface_count()!=2 or mesh.surface_get_material(0)!=bark or mesh.surface_get_material(1)!=leaves:
                fail("phone tree lost bark/leaf surfaces or materials "+species.id);return
        if species.pine and full.surface_get_array_len(1)!=DESKTOP_LEAF_VERTICES["pine%d" % v]:
            fail("desktop pine changed "+species.id+" leaf_vertices="+str(full.surface_get_array_len(1)));return
        var t_full:int=_triangles(full)
        var t_near:int=_triangles(near)
        var t_far:int=_triangles(far)
        if t_near>t_full*0.40:fail("phone near tree not light enough "+species.id+" "+str(t_near)+"/"+str(t_full));return
        if t_near<120:fail("phone near tree too sparse "+species.id+" "+str(t_near));return
        if t_far>80:fail("distant stand-in too heavy "+species.id+" "+str(t_far));return
        # Same footprint: heights within 20%, widths within 35% of the full tree.
        var a:AABB=full.get_aabb()
        for other in [near,far]:
            var b:AABB=other.get_aabb()
            if absf(b.size.y-a.size.y)>a.size.y*0.20:fail("tree height changed "+species.id+" "+str(b.size)+" vs "+str(a.size));return
            if absf(b.size.x-a.size.x)>a.size.x*0.35:fail("tree width changed "+species.id+" "+str(b.size)+" vs "+str(a.size));return
        desktop_total+=t_full
        near_total+=t_near
        print("MOBILE_TREE_LOD_SPECIES ",species.id," desktop_tris=",t_full," phone_near_tris=",t_near," phone_far_tris=",t_far)
    # World check in phone mode: both levels exist and never overlap per cell.
    OS.set_environment("FOH_TEST_MOBILE_STARTUP","1")
    if not PHONE.is_phone():fail("could not enable phone simulation");return
    if change_scene_to_file(WORLD)!=OK:fail("cannot open Eclipsed Wilds");return
    for i in 40:await process_frame
    var game:Node3D=current_scene
    if game==null or game.procedural_expedition==null:fail("missing generated realm");return
    var realm:Node3D=game.procedural_expedition
    if realm.phone_tree_lods.size()!=5:fail("phone tree levels not built");return
    realm._refresh_scenery_visibility(true)
    var near_batches:int=0
    var far_batches:int=0
    var shown:Dictionary={}
    for batch in realm.scenery_batches:
        if not (batch.kind in TREE_NAMES):continue
        if str(batch.get("lod",""))=="":fail("phone tree batch without a level "+str(batch.kind));return
        if batch.lod=="near":near_batches+=1
        else:far_batches+=1
        if batch.node.visible:
            var cell:String=str(batch.kind)+str(batch.center)
            if shown.has(cell):fail("near and far trees both visible in one cell");return
            shown[cell]=true
    if near_batches==0 or near_batches!=far_batches:
        fail("unmatched near/far tree batches "+str(near_batches)+"/"+str(far_batches));return
    print("MOBILE_TREE_LOD_OK desktop_tris_5_species=",desktop_total," phone_near_tris_5_species=",near_total,
        " near_batches=",near_batches," far_batches=",far_batches)
    quit(0)
