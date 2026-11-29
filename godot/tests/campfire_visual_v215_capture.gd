extends SceneTree
func _initialize()->void:call_deferred("_run")
func _run()->void:
 root.size=Vector2i(1673,940)
 var world=(load("res://world.tscn") as PackedScene).instantiate()
 root.add_child(world)
 var found:=false
 for i in range(240):
  await process_frame
  if world.get_node_or_null("TavernCampfire")!=null:
   found=true
   break
 assert(found,"Campfire not found in world")
 world.set_process(false)
 world.set_physics_process(false)
 var camera:Camera3D=world.camera
 assert(camera!=null)
 camera.projection=Camera3D.PROJECTION_PERSPECTIVE
 camera.fov=60.0
 camera.position=Vector3(17.0,2.6,15.0)
 camera.look_at(Vector3(19.0,0.65,11.4),Vector3.UP)
 camera.current=true
 for i in range(100):await process_frame
 await RenderingServer.frame_post_draw
 var target="G:/ChatGPT Projects/Forests of Hell/Creator Review/v215_campfire_world.png"
 var result:Error=root.get_texture().get_image().save_png(target)
 print("CAMPFIRE_WORLD_CAPTURE_V215 status ",result," path ",target)
 quit(0 if result==OK else 2)
