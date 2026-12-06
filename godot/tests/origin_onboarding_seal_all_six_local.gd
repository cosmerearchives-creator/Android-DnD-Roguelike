extends SceneTree
const SCREEN=preload("res://origin_character_select.tscn")
func _initialize()->void:call_deferred("_run")
func _fail(note:String)->void:
 printerr("ONBOARDING_SEALED_FAIL ",note)
 quit(1)
func _test_all()->void:
 root.size=Vector2i(1600,900)
 var ui:=SCREEN.instantiate()
 root.add_child(ui)
 current_scene=ui
 await process_frame
 if ui.stage_figures.size()!=6 or ui.bench_instances.size()!=5:
  _fail("missing source roster or benches")
  return
 var bone_counts:=[82,66,28,28,28,28]
 for i in 6:
  var figure:Node3D=ui.stage_figures[i]
  var rig:=figure.find_child("Skeleton3D",true,false) as Skeleton3D
  if rig==null or rig.get_bone_count()!=bone_counts[i]:
   _fail("source rig changed for "+str(i))
   return
  var seat:Vector3=ui.stage_seats[i]["seat_position"]
  var yaw:float=float(ui.stage_seats[i]["seat_rotation"])
  ui._select(i)
  if figure.position.distance_to(seat)>0.002:
   _fail("actor prematurely left seat "+str(i))
   return
  var ap:=figure.find_child("AnimationPlayer",true,false) as AnimationPlayer
  var length:float=ap.get_animation("origin_seating/Sit_to_standTransition_Female_2").length
  await create_timer(length*0.56).timeout
  if figure.position.distance_to(seat)>0.002:
   _fail("actor moved before the 75 percent jump "+str(i))
   return
  await create_timer(length*0.26).timeout
  var forward:=Vector3(sin(yaw),0,cos(yaw))
  var right:=Vector3(cos(yaw),0,-sin(yaw))
  var expected:=seat+forward*(0.60 if i==3 else 1.05)+(right*-0.22 if i==3 else Vector3.ZERO)
  if figure.position.distance_to(Vector3(expected.x,figure.position.y,expected.z))>0.002:
   _fail("actor hopped away from its own bench "+str(i)+" got "+str(figure.position)+" expected "+str(expected))
   return
  if absf(figure.rotation.y-yaw)>0.001:
   _fail("actor rotated off original facing "+str(i))
   return
  await create_timer(length*0.28).timeout
  if not ap.current_animation.begins_with("origin_retarget/"):
   _fail("actor did not transition to idle "+str(i)+" anim "+ap.current_animation)
   return
  var locked:Vector3=ui.character_ground_positions.get(i,Vector3(INF,INF,INF))
  if figure.position.distance_to(locked)>0.002:
   _fail("actor not locked after stand "+str(i))
   return
  ui._show_step("Race")
  ui._show_step("Subrace")
  ui._show_step("Class")
  ui._show_step("Cantrips")
  ui._show_step("Spells")
  ui._show_step("Background")
  ui._show_step("Abilities")
  await create_timer(0.25).timeout
  if figure.position.distance_to(locked)>0.002:
   _fail("actor moved across onboard steps "+str(i))
   return
  ui._show_step("Origin")
  print("ONBOARDING_ACTOR_OK ",i," world=",figure.position," seat=",seat," yaw=",yaw)
  if i<5:
   ui._select(i+1)
   if ui.character_ground_positions.has(i) or figure.position.distance_to(seat)>0.002:
    _fail("previous actor did not return to its own seat "+str(i))
    return
   await create_timer(length*0.26).timeout
   if ui.character_ground_positions.has(i) or figure.position.distance_to(seat)>0.002:
    _fail("stale timer moved old actor "+str(i))
    return
   ui._reseat_origin(i+1)
   await create_timer(0.10).timeout
 print("ONBOARDING_SEALED_ALL_SIX_OK")
 quit(0)
func _run()->void:
 await _test_all()