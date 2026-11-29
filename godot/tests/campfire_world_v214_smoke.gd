extends SceneTree
func _initialize() -> void:call_deferred("_run")
func _run() -> void:
 var source:PackedScene=load("res://world.tscn")
 assert(source!=null)
 var world:Node3D=source.instantiate()
 root.add_child(world)
 await process_frame
 var count:=0
 var found:=false
 var deadline:=200
 while deadline>0 and not found:
  await process_frame
  deadline-=1
  for child in world.get_children():
   if child.name=="TavernCampfire":
    found=true
    count+=1
 if not found:
  printerr("CAMPFIRE_NOT_PLACED")
  quit(2)
  return
 var camp:=world.get_node("TavernCampfire") as Node3D
 assert(camp.position.distance_to(Vector3(19,0,11.4))<0.001)
 var tavern:=world.get_node_or_null("Tavern") as Node3D
 assert(tavern!=null and tavern.position==Vector3(21,0,0))
 var opening_gap:=camp.position.distance_to(tavern.position)
 assert(opening_gap>10.0)
 print("CAMPFIRE_WORLD_V214_OK tavern ",tavern.position," campfire ",camp.position," distance ",opening_gap)
 quit(0)
