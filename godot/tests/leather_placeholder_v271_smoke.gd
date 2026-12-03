extends SceneTree
const ARMOR=preload("res://placeholder_leather_armor.gd")
func _initialize()->void:call_deferred("_run")
func _run()->void:
 for file in ["female_topology_quad.glb","male_topology_quad.glb","female_no_race_base.glb","male_no_race_base.glb"]:
  var scene=load("res://assets/"+file) as PackedScene
  assert(scene!=null,"Missing supplied model "+file)
  var model:Node3D=scene.instantiate()
  root.add_child(model)
  await process_frame
  var check:Dictionary=ARMOR.validate_skeleton(model)
  assert(check.get("ok",false),"Rig invalid "+file+" "+str(check.get("reason","")))
  var rig:Skeleton3D=check["skeleton"]
  var count:int=rig.get_bone_count()
  var before:Array=[]
  for i in count:
   before.append([rig.get_bone_name(i),rig.get_bone_parent(i),rig.get_bone_rest(i)])
  assert(ARMOR.apply(model,"leather_armor"))
  var visible:int=0
  for child in rig.get_children():
   if child is BoneAttachment3D and child.name.begins_with(ARMOR.ROOT_NAME):
    visible+=1
    assert(child.visible and child.bone_idx>=0)
    var mesh:MeshInstance3D=child.get_child(0) as MeshInstance3D
    assert(mesh!=null and (mesh.mesh is BoxMesh or mesh.mesh is CylinderMesh))
    assert(mesh.cast_shadow==GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)
  assert(visible==7,"Expected seven rigid leather parts, saw "+str(visible))
  assert(ARMOR.apply(model,"leather_armor"))
  var after:int=0
  for child in rig.get_children():
   if child is BoneAttachment3D and child.name.begins_with(ARMOR.ROOT_NAME):after+=1
  assert(after==visible,"Repeated equipment created duplicate meshes")
  assert(ARMOR.apply(model,""))
  for child in rig.get_children():
   if child is BoneAttachment3D and child.name.begins_with(ARMOR.ROOT_NAME):
    assert(not child.visible,"Unequipped placeholder still visible")
  for i in count:
   assert(before[i][0]==rig.get_bone_name(i))
   assert(before[i][1]==rig.get_bone_parent(i))
   assert(before[i][2]==rig.get_bone_rest(i))
  print("ARMOR_RIG_VALIDATED ",file," bones=",count," parts=",visible)
  model.queue_free()
  await process_frame
 print("LEATHER_PLACEHOLDER_V271_OK")
 quit(0)
