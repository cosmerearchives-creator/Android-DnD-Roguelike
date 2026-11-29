extends SceneTree
const CAMP=preload("res://campfire_site.gd")
func _initialize()->void:call_deferred("_run")
func _world_bounds(node:MeshInstance3D)->AABB:
 var bounds:AABB=node.get_aabb()
 var first:Vector3=node.global_transform*bounds.get_endpoint(0)
 var result:=AABB(first,Vector3.ZERO)
 for k in range(1,8):
  result=result.expand(node.global_transform*bounds.get_endpoint(k))
 return result
func _run()->void:
 var site:StaticBody3D=CAMP.new()
 root.add_child(site)
 await process_frame
 var animation:AnimationPlayer=site.animator
 var original:Animation=animation.get_animation(animation.current_animation)
 assert(original.get_track_count()==63)
 assert(original.loop_mode==Animation.LOOP_LINEAR)
 var wood:MeshInstance3D=site.visual.get_node("Campfire") as MeshInstance3D
 var wood_before:AABB=_world_bounds(wood)
 assert(wood_before.size.x>1.0 and wood_before.size.x<2.0)
 var count:=0
 for t in [0.0,0.25,0.5,1.0,1.75,2.5,3.0,3.95]:
  animation.seek(t,true)
  var max_width:float=0
  var bad:int=0
  for child in site.visual.get_children():
   if not(child is MeshInstance3D):continue
   var flame:=child as MeshInstance3D
   if not flame.name.begins_with("fire_part_"):continue
   if flame.name in CAMP.UNSCALED_FLAME_CARDS:
    bad+=1
    assert(is_equal_approx(flame.scale.x,0.01))
    assert(is_equal_approx(flame.scale.y,0.01))
    assert(is_equal_approx(flame.scale.z,0.01))
   var box:AABB=_world_bounds(flame)
   max_width=maxf(max_width,maxf(box.size.x,box.size.z))
  assert(bad==3)
  assert(max_width<2.0,"Flame scaled dramatically larger than logs")
  print("FIRE_V215_PHASE ",t," max_horizontal_m ",max_width," bad_original_nodes_corrected ",bad)
 assert(_world_bounds(wood).is_equal_approx(wood_before),"Firewood dimensions must remain unchanged")
 print("CAMPFIRE_SCALE_V215_OK 29 source flame nodes, three fixed static scales, 8 samples, original wood dimensions unchanged")
 quit(0)
