extends SceneTree
const AP = preload("res://character_appearance.gd")
func _initialize()->void:call_deferred("_run")
func _run()->void:
 for gender in ["female","male"]:
  var scene=load("res://assets/%s_topology_quad.glb" % gender) as PackedScene
  assert(scene!=null)
  var character=scene.instantiate()
  root.add_child(character)
  await process_frame
  var rig=AP._skeleton(character)
  assert(rig!=null)
  print("RIG ", gender, " count ",rig.get_bone_count()," path ",rig.get_path())
  for name in ["mixamorig_Hips","mixamorig_Spine","mixamorig_Spine1","mixamorig_Spine2","mixamorig_LeftArm","mixamorig_RightArm","mixamorig_LeftForeArm","mixamorig_RightForeArm"]:
   var idx=rig.find_bone(name)
   print("BONE ",name," id ",idx," pos ",rig.get_bone_global_rest(idx).origin if idx>=0 else Vector3.ZERO," parent ",rig.get_bone_parent(idx) if idx>=0 else -1)
  character.queue_free()
  await process_frame
 print("ARMOR_RIG_AUDIT_PASS")
 quit(0)
