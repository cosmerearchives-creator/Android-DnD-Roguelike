extends SceneTree
const AP=preload("res://character_appearance.gd")

func _initialize()->void:call_deferred("_test")

func _test()->void:
    var model:Node3D=(load("res://assets/female_no_race_base.glb") as PackedScene).instantiate()
    root.add_child(model)
    await process_frame
    var skeleton:=AP._skeleton(model)
    assert(skeleton!=null and skeleton.get_bone_count()==66)
    var names:=PackedStringArray()
    for i in range(skeleton.get_bone_count()):names.append(skeleton.get_bone_name(i))
    var body:=model.find_child("output_unwrapped",true,false) as MeshInstance3D
    assert(body!=null and body.mesh!=null)
    var original_body:Mesh=body.mesh
    var data:Dictionary=AP.settings().duplicate(true)
    # Legacy original-head test must not inherit a saved modern race profile.
    data["race"]=""
    data["subrace"]=""
    data["head_family"]=""
    data["gender"]="Female"
    data["skin_color"]=Color.WHITE
    data["skin_pattern"]=0
    data["fur_enabled"]=false
    data["hair"]=0
    data["beard"]=0
    AP.select_head(data,1)
    AP.apply(model,data)
    var attach:=model.find_child("ModularAppearance",true,false) as BoneAttachment3D
    assert(attach!=null and attach.bone_idx==AP._head_bone(skeleton))
    var head:=attach.get_node_or_null("Head") as Node3D
    assert(head!=null)
    var meshes:Array[MeshInstance3D]=[]
    AP._collect_ear_meshes(head,meshes)
    assert(meshes.size()>0)
    var matched:Texture2D=load(AP.HEAD_MATCHED_ALBEDO) as Texture2D
    assert(matched!=null and matched.get_width()==2048 and matched.get_height()==2048)
    for part in meshes:
        for surface in range(part.mesh.get_surface_count()):
            var base:=part.mesh.surface_get_material(surface) as BaseMaterial3D
            var actual:=part.get_active_material(surface) as BaseMaterial3D
            assert(base!=null and actual!=null and base!=actual)
            assert(actual.albedo_texture==matched)
            assert(base.albedo_texture!=matched)
            assert(actual.normal_texture==base.normal_texture)
            assert(actual.metallic_texture==base.metallic_texture)
            assert(actual.roughness_texture==base.roughness_texture)
            assert(actual.metallic==base.metallic and actual.roughness==base.roughness)
    assert(body.mesh!=original_body)
    data["skin_color"]=Color("#ab8b67")
    AP.update_skin_color(model,data)
    assert(meshes[0].get_active_material(0) is BaseMaterial3D)
    assert((meshes[0].get_active_material(0) as BaseMaterial3D).albedo_texture==matched)
    AP.select_head(data,0)
    AP.apply(model,data)
    assert(body.mesh==original_body and attach.get_node_or_null("Head")==null)
    for i in range(skeleton.get_bone_count()):assert(skeleton.get_bone_name(i)==names[i])
    model.queue_free()
    await process_frame
    var male:Node3D=(load("res://assets/male_no_race_base.glb") as PackedScene).instantiate()
    root.add_child(male)
    await process_frame
    assert(AP._skeleton(male).get_bone_count()==82)
    data["gender"]="Male"
    AP.select_head(data,1)
    AP.apply(male,data)
    assert(male.find_child("Head",true,false)==null)
    male.queue_free()
    print("HEAD_BODY_PALETTE_V228_OK 2048px derived back matched head, untouched original PBR maps, 66/82 bones, reversible Original, skin tint persists")
    quit(0)
