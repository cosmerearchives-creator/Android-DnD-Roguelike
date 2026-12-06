extends SceneTree
const SCREEN=preload("res://origin_character_select.tscn")
func _initialize()->void:call_deferred("_run")
func fail(reason:String)->void:
 printerr("SEA_ELF_INTEGRATION_FAIL ",reason)
 quit(1)
func _run()->void:
 root.size=Vector2i(1600,900)
 var ui:=SCREEN.instantiate()
 root.add_child(ui)
 current_scene=ui
 await process_frame
 if ui.ROSTER.size()!=6 or ui.stage_figures.size()!=6 or ui.bench_instances.size()!=5 or ui.portrait_grid.get_child_count()!=6:
  fail("six origins, five benches or six portraits missing");return
 if ui.ROSTER[5]["id"]!="unknown_sea_elf" or ui.ROSTER[5]["name"]!="Unknown Sea Elf":
  fail("identity mismatch");return
 var figure:Node3D=ui.stage_figures[5]
 var sk:=figure.find_child("Skeleton3D",true,false) as Skeleton3D
 var ap:=figure.find_child("AnimationPlayer",true,false) as AnimationPlayer
 if sk==null or sk.get_bone_count()!=28 or ap.current_animation!="origin_seating/Sit_and_Doze_Off":
  fail("full original skeleton or sitting animation missing");return
 if ui.stage_seats[5].get("seat_alignment",{}).get("ok",false)!=true:
  fail("bench alignment failed");return
 var report:Dictionary=ui.stage_seats[5]["idle_retarget_report"]
 if not bool(report.get("ok",false)):
  fail("rest-aware mapping not complete");return
 for entry in report.get("reports",[]):
  if not entry["unmapped_track_bones"].is_empty() or entry["mapped_bones"]!=24:
   fail("missing source animated bone map "+str(entry));return
 var bench5:Node3D=ui.bench_instances[4]
 if figure.position.distance_to(ui.stage_seats[5]["seat_position"])>0.001 or bench5.position.z>=-2.8:
  fail("sea elf not placed on dedicated fifth bench");return
 ui._select(5)
 var clip_length:float=ap.get_animation("origin_seating/Sit_to_standTransition_Female_2").length
 var seat:Vector3=ui.stage_seats[5]["seat_position"]
 await create_timer(clip_length*0.54).timeout
 if figure.position.distance_to(seat)>0.003:
  fail("premature movement");return
 await create_timer(clip_length*0.29).timeout
 var yaw:float=ui.stage_seats[5]["seat_rotation"]
 var expected:Vector3=seat+Vector3(sin(yaw),0,cos(yaw))*1.05
 if figure.position.distance_to(Vector3(expected.x,figure.position.y,expected.z))>0.02:
  fail("sea elf moved to central location instead of own bench");return
 await create_timer(clip_length*0.28).timeout
 var locked:Vector3=ui.character_ground_positions.get(5,Vector3(INF,INF,INF))
 if figure.position.distance_to(locked)>0.01 or not ap.current_animation.begins_with("origin_retarget/"):
  fail("not locked standing at bench-relative spot");return
 ui._show_step("Race")
 ui._show_step("Subrace")
 ui._show_step("Class")
 await process_frame
 if figure.position.distance_to(locked)>0.01:
  fail("moved off own bench during creation flow");return
 ui._show_step("Origin")
 ui._select(3)
 if figure.position.distance_to(seat)>0.01:
  fail("sea elf failed to return to assigned bench");return
 print("SEA_ELF_INTEGRATION_OK 6 origins, 5 benches, 28 bones, full retarget, 75% hop, own location, re-seat")
 quit(0)