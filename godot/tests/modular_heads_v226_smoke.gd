extends SceneTree
## Rigid head prototype regression: validates original skeleton unchanged.
const APPEARANCE=preload("res://character_appearance.gd")
const CREATOR=preload("res://creator_workshop.gd")

func _initialize()->void:
    call_deferred("_test")

func _test()->void:
    assert(CREATOR.CATEGORIES.has("Heads"))
    assert(APPEARANCE.HEADS.size()==2)
    var original_pack:=load("res://assets/female_no_race_base.glb") as PackedScene
    var head_pack:=load(APPEARANCE.HEAD_FILES[1]) as PackedScene
    assert(original_pack!=null and head_pack!=null)
    var character:=original_pack.instantiate() as Node3D
    root.add_child(character)
    await process_frame
    var skeleton:=APPEARANCE._skeleton(character)
    assert(skeleton!=null and skeleton.get_bone_count()==66)
    var names:=PackedStringArray()
    var parents:=PackedInt32Array()
    for i in range(skeleton.get_bone_count()):
        names.append(skeleton.get_bone_name(i))
        parents.append(skeleton.get_bone_parent(i))
    var body:=character.find_child("output_unwrapped",true,false) as MeshInstance3D
    assert(body!=null and body.mesh!=null)
    var original_mesh:Mesh=body.mesh
    var original_indices:PackedInt32Array=original_mesh.surface_get_arrays(0)[Mesh.ARRAY_INDEX]
    var original_bones:PackedInt32Array=original_mesh.surface_get_arrays(0)[Mesh.ARRAY_BONES]
    var original_weights:PackedFloat32Array=original_mesh.surface_get_arrays(0)[Mesh.ARRAY_WEIGHTS]
    var appearance:Dictionary=APPEARANCE.settings().duplicate(true)
    # Legacy modular-head prototype must not inherit a saved race override.
    appearance["race"]=""
    appearance["subrace"]=""
    appearance["head_family"]=""
    appearance["gender"]="Female"
    appearance["skin_pattern"]=0
    appearance["fur_enabled"]=false
    appearance["hair"]=0
    appearance["beard"]=0
    appearance["ears"]=4
    APPEARANCE.select_head(appearance,1)
    APPEARANCE.apply(character,appearance)
    await process_frame
    var attach:=character.find_child("ModularAppearance",true,false) as BoneAttachment3D
    assert(attach!=null and attach.bone_idx==APPEARANCE._head_bone(skeleton))
    var head:=attach.get_node_or_null("Head") as Node3D
    assert(head!=null)
    assert(attach.get_node_or_null("Ears")==null)
    assert(body.mesh!=original_mesh)
    var surface:=body.mesh.surface_get_arrays(0)
    var remaining:PackedInt32Array=surface[Mesh.ARRAY_INDEX]
    assert(remaining.size()>0 and remaining.size()<original_indices.size())
    var bones:PackedInt32Array=surface[Mesh.ARRAY_BONES]
    var weights:PackedFloat32Array=surface[Mesh.ARRAY_WEIGHTS]
    assert(bones==original_bones and weights==original_weights)
    var replacement_mesh:=head_pack.instantiate()
    assert(APPEARANCE._skeleton(replacement_mesh)==null)
    var head_node:=APPEARANCE._ear_instance_mesh(head)
    assert(head_node!=null and head_node.mesh!=null and head_node.mesh.get_surface_count()>0)
    assert(head_node.mesh.surface_get_arrays(0)[Mesh.ARRAY_TEX_UV].size()>0)
    var head_bounds:=head_node.mesh.get_aabb()
    assert(head_bounds.size.x<0.65 and head_bounds.size.y<0.35,"Test head must contain only face, ears and neck—not the source torso or arms")
    assert(head_node.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX].size()<6000,"Full-body replacement was mistakenly imported")
    replacement_mesh.free()
    appearance["head_offset"]=Vector3(0.03,-0.02,0.04)
    appearance["head_rotation"]=Vector3(10,20,30)
    appearance["head_scale"]=1.25
    APPEARANCE.update_head_placement(character,appearance)
    assert(head.position.distance_to(Vector3(0.03,-0.02,0.04))<0.0001)
    assert(head.rotation_degrees.distance_to(Vector3(10,20,30))<0.0001)
    assert(absf(head.scale.x-APPEARANCE.HEAD_SOURCE_SCALES[1]*1.25)<0.0001)
    var old_position:Vector3=head.global_position
    var head_bone:int=APPEARANCE._head_bone(skeleton)
    skeleton.set_bone_pose_rotation(head_bone,Quaternion(Vector3.UP,0.45))
    await process_frame
    assert(head.global_position.distance_to(old_position)>0.001)
    skeleton.reset_bone_pose(head_bone)
    APPEARANCE.select_head(appearance,0)
    APPEARANCE.apply(character,appearance)
    await process_frame
    assert(body.mesh==original_mesh)
    assert(attach.get_node_or_null("Head")==null)
    for i in range(skeleton.get_bone_count()):
        assert(names[i]==skeleton.get_bone_name(i))
        assert(parents[i]==skeleton.get_bone_parent(i))
    character.queue_free()
    await process_frame
    var male:Node3D=(load("res://assets/male_no_race_base.glb") as PackedScene).instantiate()
    root.add_child(male)
    await process_frame
    var male_body:=male.find_child("output_unwrapped",true,false) as MeshInstance3D
    assert(male_body!=null)
    var male_mesh:Mesh=male_body.mesh
    appearance["gender"]="Male"
    APPEARANCE.select_head(appearance,1)
    APPEARANCE.apply(male,appearance)
    var male_attach:=male.find_child("ModularAppearance",true,false) as BoneAttachment3D
    assert(male_attach!=null and male_attach.get_node_or_null("Head")==null)
    assert(male_body.mesh==male_mesh)
    assert(APPEARANCE._skeleton(male).get_bone_count()==82)
    print("MODULAR_HEADS_V226_OK source female 66 bones preserved, original mesh reversible, rigid head bone follows, manual fitting, male safe fallback")
    quit(0)
