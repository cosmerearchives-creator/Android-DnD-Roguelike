extends SceneTree
## v294: reduce only Eclipsed Wilds tree mesh complexity, not tree count,
## other procedural props, world rendering or device quality preferences.
const TREES=preload("res://procedural_expedition_foliage.gd")
const ORIGINAL_PINE_LEAVES:=38220
const ORIGINAL_BROADLEAF_LEAVES:=9720

func _initialize()->void:call_deferred("_run")
func fail(message:String)->void:
    printerr("TREE_REDUCTION_V294_FAIL "+message)
    quit(1)

func _run()->void:
    var bark:=StandardMaterial3D.new()
    var leaves:=StandardMaterial3D.new()
    var total:int=0
    for species in [
        {"id":"pine","pine":true,"variant":0},
        {"id":"silver pine","pine":true,"variant":1},
        {"id":"broadleaf","pine":false,"variant":0},
        {"id":"autumn","pine":false,"variant":1},
        {"id":"ashen","pine":false,"variant":2}
    ]:
        var tree:ArrayMesh=TREES.pine(bark,leaves,species.variant) if species.pine else TREES.broadleaf(bark,leaves,species.variant)
        if tree==null or tree.get_surface_count()!=2:
            fail("real bark/leaf surfaces missing for "+species.id);return
        var trunk:int=tree.surface_get_array_len(0)
        var canopy:int=tree.surface_get_array_len(1)
        var original:int=ORIGINAL_PINE_LEAVES if species.pine else ORIGINAL_BROADLEAF_LEAVES
        if canopy<1500 or trunk<400:
            fail("tree too sparse or branches removed "+species.id);return
        if canopy>=original*0.4:
            fail("tree detail not substantially reduced "+species.id+" verts="+str(canopy));return
        if tree.surface_get_material(0)!=bark or tree.surface_get_material(1)!=leaves:
            fail("tree source materials changed "+species.id);return
        total+=canopy+trunk
        print("TREE_V294_SPECIES ",species.id,
              " trunk_vertices=",trunk," leaf_vertices=",canopy,
              " leaf_reduction_percent=",roundi(100.0*(1.0-float(canopy)/float(original))))
    print("TREE_REDUCTION_V294_OK all_five_species=true reduced_total_vertices=",total)
    quit(0)
