extends SceneTree
var failures:Array[String]=[]
func _initialize()->void:call_deferred("run")
func check(value:bool,reason:String)->void:
	if not value and reason not in failures:failures.append(reason)
func drain(world:Node3D,maximum:int)->void:
	for i in 500:
		if world.chunk_pending.is_empty():return
		var before:int=world.scenery_placed
		world._process_chunk_queue()
		check(world.scenery_placed-before<=maximum,"per-call instantiation budget")
	check(world.chunk_pending.is_empty(),"queue drained within bound")
func transform_record(world:Node3D)->Array:
	var records:Array=[]
	var keys:Array=world.chunk_nodes.keys()
	keys.sort()
	for key in keys:
		for object in world.chunk_nodes[key].get_children():
			var geometry:Node3D=object.get_child(0) if object is StaticBody3D else object
			records.append([key,object.transform,geometry.transform])
	return records
func run()->void:
	var world:Node3D=load("res://world.tscn").instantiate()
	root.add_child(world)
	world.set_process(false)
	world.set_physics_process(false)
	world.enemies.set_process(false)
	world.enemies.set_physics_process(false)
	var planned:PackedByteArray=var_to_bytes(world.scenery_jobs)
	check(world.scenery_jobs.size()>=400 and world.scenery_jobs.size()<=420,"authored placement plan")
	check(world.scenery_jobs==world.scenery_stream.scenery_jobs and world.chunk_jobs==world.scenery_stream.chunk_jobs,"single module owns plan and chunk index")
	check(world.scenery_root.get_parent()==world,"scene root ownership unchanged")
	check(world.mobile_landmark_jobs.is_empty(),"removed landmarks stay absent")
	drain(world,8)
	world._process(0.0)
	check(world.scenery_finished and world._gameplay_started_once and world.scenery_scene_cache.is_empty(),"desktop startup gates and cache release")
	check(world.chunk_nodes.size()>0 and world.chunk_nodes.size()<=49,"desktop initial residency")
	var original:Array=transform_record(world)
	var origin_chunk:Node3D=world.chunk_nodes.get(Vector2i.ZERO)
	var count:int=world.scenery_placed
	world.player.global_position=Vector3(250,0,0)
	world._refresh_streamed_scenery(world.player.global_position,true)
	drain(world,8)
	await process_frame
	check(not world.chunk_nodes.has(Vector2i.ZERO) and not is_instance_valid(origin_chunk),"distant chunk geometry and collision freed")
	check(world.chunk_nodes.size()<=81,"desktop keep radius")
	world.player.global_position=Vector3.ZERO
	world._refresh_streamed_scenery(Vector3.ZERO,true)
	drain(world,8)
	check(transform_record(world)==original,"reload preserves geometry transforms")
	check(world.scenery_placed>count and var_to_bytes(world.scenery_jobs)==planned,"plan stable through unload/reload")
	var before_ids:int=world.chunk_pending_ids.size()
	world._refresh_streamed_scenery(Vector3.ZERO)
	check(world.chunk_pending_ids.size()==before_ids,"same chunk does not duplicate requests")
	world.pc_mode=false
	# Restore a low-memory 20m preference for the one-chunk regression.
	world.draw_distance_m=20.0
	world.mobile_scenery_limit_m=20.0
	# A PC world switching to the low budget may retain an older chunk ring.
	# Cross an empty distant location first to verify fresh low-budget residency.
	world.player.global_position=Vector3(-220,0,-220)
	world._refresh_streamed_scenery(world.player.global_position,true)
	await process_frame
	world.player.global_position=Vector3(-80,0,-80)
	world._refresh_streamed_scenery(world.player.global_position,true)
	drain(world,2)
	await process_frame
	check(world.chunk_keep.size()==9 and world.chunk_nodes.size()==1,"mobile active/retained radii")
	world.scenery_stream.chunk_update_left=0
	world._refresh_mobile_scenery(1.0)
	for object in world.mobile_scenery:
		if not is_instance_valid(object):continue
		var distance:float=Vector2(object.position.x-world.player.position.x,object.position.z-world.player.position.z).length()
		check(object.visible==(distance<=20.0),"phone visibility range")
	check(world._scenery_chunk_at(Vector3(-0.1,0,-24.1))==Vector2i(-1,-2),"negative-coordinate chunk mapping")
	check(var_to_bytes(world.scenery_jobs)==planned,"mobile refresh retains authored plan")
	print("SCENERY_STREAM_REFACTOR_RESULT failures=",failures," planned=",world.scenery_jobs.size()," desktop_reload_transforms=",original.size())
	world.queue_free()
	await process_frame
	quit(0 if failures.is_empty() else 1)
