extends SceneTree
const AP=preload("res://character_appearance.gd")
const OUT="res://assets/appearance/heads/female_body_without_head.res"
func _initialize()->void:call_deferred("_run")
func _run()->void:
    var pack:=load("res://assets/female_no_race_base.glb") as PackedScene
    assert(pack!=null)
    var model:=pack.instantiate() as Node3D
    var rig:=AP._skeleton(model)
    assert(rig!=null and rig.get_bone_count()==66)
    var original:=model.find_child("output_unwrapped",true,false) as MeshInstance3D
    assert(original!=null)
    var derived:Mesh=AP._generate_headless_body_mesh_source(original.mesh)
    assert(derived!=null and derived.get_surface_count()==original.mesh.get_surface_count())
    var err:=ResourceSaver.save(derived,OUT)
    print("HEADLESS_MESH_GENERATED ",err," size ",FileAccess.get_file_as_bytes(OUT).size(), " path ",OUT)
    assert(err==OK)
    model.free()
    quit(0)
