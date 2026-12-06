extends SceneTree
const SCREEN=preload("res://origin_character_select.tscn")
func _initialize()->void:call_deferred("_run")
func _fail(reason:String)->void:
 printerr("ORIGIN_SHARED_ROSTER_FAIL ",reason)
 quit(1)
func _run()->void:
 root.size=Vector2i(1600,900)
 var ui:=SCREEN.instantiate()
 root.add_child(ui)
 current_scene=ui
 await process_frame
 if ui.stage_figures.size()!=6 or ui.bench_instances.size()!=5 or not ui.action_button.disabled or ui.selected_origin:
  _fail("overview not built with five figures, four benches and no selection")
  return
 if ui.render_area.anchor_left!=0.0 or ui.render_area.anchor_right!=1.0 or ui.render_area.anchor_bottom!=1.0:
  _fail("3D scene does not cover entire viewport")
  return
 if ui.stage.find_child("OriginalGrassTextureGround",true,false)==null:
  _fail("grass is missing")
  return
 var expected_bones:=[82,66,28,28,28,28]
 for i in 6:
  var figure:Node3D=ui.stage_figures[i]
  var skeleton:=figure.find_child("Skeleton3D",true,false) as Skeleton3D
  var player:=figure.find_child("AnimationPlayer",true,false) as AnimationPlayer
  if skeleton==null or skeleton.get_bone_count()!=expected_bones[i] or not ui.stage_seats[i]["ok"]:
   _fail("source skeleton/mapping missing "+str(i))
   return
  if player.current_animation!="origin_seating/Sit_and_Doze_Off":
   _fail("character not sitting at startup "+str(i))
   return
  var seating:Dictionary=ui.stage_seats[i]["seat_alignment"]
  var expected_gap:float=0.185 if i==3 else 0.065
  if not bool(seating.get("ok",false)) or absf(float(seating["pelvis_gap"])-expected_gap)>0.001:
   _fail("pelvis not calibrated to stone bench "+str(i)+" "+str(seating))
   return
 var gnome_bench_position:Vector3=ui.stage_seats[3]["seat_position"]
 var gnome_bench_rotation:float=float(ui.stage_seats[3]["seat_rotation"])
 ui._select(3)
 var bench_yaw:float=float(ui.stage_seats[3]["seat_rotation"])
 var local_forward:=Vector3(sin(bench_yaw),0,cos(bench_yaw))
 var seat_right:=Vector3(cos(bench_yaw),0,-sin(bench_yaw))
 var expected_hop:Vector3=gnome_bench_position+local_forward*0.60-seat_right*0.22
 if ui.model.position.distance_to(gnome_bench_position)>0.001:
  _fail("Gnome moved before 75-percent animation milestone")
  return
 var stand_length:float=(ui.model.find_child("AnimationPlayer",true,false) as AnimationPlayer).get_animation("origin_seating/Sit_to_standTransition_Female_2").length
 await create_timer(stand_length*0.50).timeout
 if ui.model.position.distance_to(gnome_bench_position)>0.001:
  _fail("Gnome moved before halfway through stand animation")
  return
 await create_timer(stand_length*0.31).timeout
 if ui.model.position.distance_to(Vector3(expected_hop.x,ui.model.position.y,expected_hop.z))>0.001:
  _fail("Gnome did not hop near 75-percent stand animation milestone")
  return
 if absf(ui.model.rotation.y-gnome_bench_rotation)>0.001:
  _fail("selected Gnome incorrectly rotated away from her original bench direction")
  return
 var edge_shift:Vector3=ui.stage_seats[3]["seat_alignment"]["edge_shift"]
 if edge_shift.distance_to(local_forward*0.23)>0.001:
  _fail("seated Gnome not shifted toward front bench edge")
  return
 var gnome_rig:=ui.model.find_child("Skeleton3D",true,false) as Skeleton3D
 var left_foot:int=gnome_rig.find_bone("mixamorig_LeftFoot")
 var right_foot:int=gnome_rig.find_bone("mixamorig_RightFoot")
 if left_foot<0 or right_foot<0:
  _fail("source foot bones missing")
  return
 var lowest_foot:float=minf((gnome_rig.global_transform*gnome_rig.get_bone_global_pose(left_foot).origin).y,(gnome_rig.global_transform*gnome_rig.get_bone_global_pose(right_foot).origin).y)
 if absf(lowest_foot+0.025)>0.003:
  _fail("Gnome boots not snapped to grass surface "+str(lowest_foot))
  return
 if ui.model!=ui.stage_figures[3] or not ui.character_standing.get(3,false) or ui.action_button.disabled:
  _fail("selected Gnome did not stand")
  return
 if ui.camera_animation==null:
  _fail("camera focus tween not created")
  return
 for i in 6:
  if i==3:continue
  var player:=ui.stage_figures[i].find_child("AnimationPlayer",true,false) as AnimationPlayer
  if player.current_animation!="origin_seating/Sit_and_Doze_Off":
   _fail("other characters stopped sitting "+str(i))
   return
 await create_timer(2.7).timeout
 var gnome_player:=ui.stage_figures[3].find_child("AnimationPlayer",true,false) as AnimationPlayer
 print("GNOME_POST_STAND animation=",gnome_player.current_animation," playing=",gnome_player.is_playing()," elapsed=",gnome_player.current_animation_position)
 if not gnome_player.current_animation.begins_with("origin_retarget/"):
  _fail("Gnome stand transition did not finish into an original idle")
  return
 if ui.stage_figures[3].position.distance_to(Vector3(expected_hop.x,ui.stage_figures[3].position.y,expected_hop.z))>0.001:
  _fail("Gnome moved from her bench's hop-down location after stand transition")
  return
 var finished_foot:float=minf((gnome_rig.global_transform*gnome_rig.get_bone_global_pose(left_foot).origin).y,(gnome_rig.global_transform*gnome_rig.get_bone_global_pose(right_foot).origin).y)
 if absf(finished_foot+0.025)>0.04:
  _fail("Finished Gnome stand idle floats above grass "+str(finished_foot))
  return
 ui._select(4)
 if ui.model!=ui.stage_figures[4] or not ui.character_standing.get(4,false):
  _fail("second character select failed")
  return
 var previous_player:=ui.stage_figures[3].find_child("AnimationPlayer",true,false) as AnimationPlayer
 if ui.character_standing.get(3,false) or previous_player.current_animation!="origin_seating/Stand_to_Sit_Transition_M":
  _fail("previous selected Gnome did not return to sitting")
  return
 if ui.stage_figures[3].position.distance_to(gnome_bench_position)>0.001 or absf(ui.stage_figures[3].rotation.y-gnome_bench_rotation)>0.001:
  _fail("previous Gnome failed to snap exactly back to her stone seat")
  return
 if ui.stage_seats[3]["seat_position"]==ui.stage_seats[4]["seat_position"]:
  _fail("shared bench occupants overlap")
  return
 await create_timer(4.95).timeout
 if previous_player.current_animation!="origin_seating/Sit_and_Doze_Off":
  _fail("Gnome sit-down transition did not resume seated idle "+previous_player.current_animation)
  return
 ui._select(3)
 ui._show_step("Background")
 if not ui.background_view.visible or ui.stage_figures.size()!=6:
  _fail("character creation removed 3D roster")
  return
 print("ORIGIN_SHARED_ROSTER_OK six original rigs sitting, fullscreen grass, persistent selection, standing and camera focus")
 quit(0)