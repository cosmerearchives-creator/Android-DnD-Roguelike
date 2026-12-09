extends Node
## Owns authored scenery plans, residency, bounded instantiation and visibility.
var game:Node3D

const SCENERY_FRAME_BUDGET_USEC := 2500
const SCENERY_MAX_PER_FRAME := 8
const SCENERY_CHUNK_METERS := 24.0
const SCENERY_ACTIVE_RADIUS := 1
const SCENERY_UNLOAD_RADIUS := 2
const SCENERY_UPDATE_METERS := 4.0
const SCENERY_UPDATE_SECONDS := 0.22
var chunk_jobs:Dictionary = {}
var chunk_nodes:Dictionary = {}
var chunk_pending:Array[Dictionary] = []
var chunk_pending_ids:Dictionary = {}
var chunk_ready:Dictionary = {}
var chunk_keep:Dictionary = {}
var chunk_center:=Vector2i(9999,9999)
var chunk_update_left:=0.0
var chunk_last_pos:=Vector3.INF
var scenery_root:Node3D
var mobile_scenery: Array[Node3D] = []
var scenery_jobs: Array[Dictionary] = []
var mobile_landmark_jobs:Array[Dictionary]=[]
var mobile_landmark_nodes:Dictionary={}
var scenery_scene_cache: Dictionary = {}
var scenery_placed := 0

func _ready()->void:
	game=get_parent()

func _place_scenery(job: Dictionary,owner:Node3D=null) -> Node3D:
	if owner==null:owner=scenery_root
	var created: Node3D = null
	if str(job.kind) == "tree":
		var tree= StaticBody3D.new()
		owner.add_child(tree)
		tree.position = job.position
		var path: String = job.path
		if not scenery_scene_cache.has(path):
			scenery_scene_cache[path] = ForestLoading.get_scenery(path)
		var model= (scenery_scene_cache[path] as PackedScene).instantiate() as Node3D
		tree.add_child(model)
		var scale_factor: float = job.scale
		model.scale = Vector3.ONE * scale_factor
		model.rotation.y = job.rotation
		var col= CollisionShape3D.new()
		var cylinder= CylinderShape3D.new()
		cylinder.radius = 0.095 * scale_factor
		cylinder.height = 1.1 * scale_factor
		col.shape = cylinder
		col.position.y = cylinder.height / 2.0
		tree.add_child(col)
		created = tree
	else:
		if not scenery_scene_cache.has("rock"):
			scenery_scene_cache["rock"] = ForestLoading.get_scenery("res://assets/boulder.glb")
		var rock= (scenery_scene_cache["rock"] as PackedScene).instantiate() as Node3D
		owner.add_child(rock)
		rock.position = job.position
		rock.scale = Vector3.ONE * float(job.scale)
		rock.rotation.y = job.rotation
		created = rock
	if created!=null:
		mobile_scenery.append(created)
		# Retain the already-existing phone graphics-preset draw distance.
		# Actual off-chunk geometry/collision is still freed on BOTH platforms.
		if not game.pc_mode and is_instance_valid(game.player):
			var offset=Vector2(created.global_position.x-game.player.global_position.x,created.global_position.z-game.player.global_position.z)
			created.visible=offset.length_squared()<=game.mobile_scenery_limit_m*game.mobile_scenery_limit_m
	return created

func _sync_mobile_landmarks()->void:
	if game.pc_mode or not is_instance_valid(game.player):return
	# Stream the remaining campfire landmark only when approached,
	# without allocating its model or materials at world startup.
	for job in mobile_landmark_jobs:
		var id:String=str(job.kind)
		var pos:Vector3=job.position
		var radius:float=minf(game.mobile_scenery_limit_m,10.0)
		var displacement=Vector2(pos.x-game.player.global_position.x,pos.z-game.player.global_position.z)
		var distance:float=displacement.length()
		var existing:Node3D=mobile_landmark_nodes.get(id) as Node3D
		if distance<=radius and not is_instance_valid(existing):
			game.BOOT_DIAGNOSTICS.note_event("approaching "+id+": streaming original source")
			var spawned=_place_scenery(job,scenery_root)
			if spawned!=null:
				mobile_landmark_nodes[id]=spawned
				game.BOOT_DIAGNOSTICS.note_event(id+" imported and ready")
			return
		if distance>=radius+12.0 and is_instance_valid(existing):
			mobile_scenery.erase(existing)
			scenery_root.remove_child(existing)
			existing.queue_free()
			mobile_landmark_nodes.erase(id)
			game.BOOT_DIAGNOSTICS.note_event(id+" unloaded when distant")

static func _scenery_chunk_at(pos:Vector3)->Vector2i:
	return Vector2i(floori(pos.x/SCENERY_CHUNK_METERS),floori(pos.z/SCENERY_CHUNK_METERS))

func _refresh_streamed_scenery(pos:Vector3,force:bool=false)->void:
	var center:Vector2i=_scenery_chunk_at(pos)
	if not force and center==chunk_center:return
	chunk_center=center
	chunk_keep.clear()
	# Keep residency bounded even at a 100m viewing distance. The slider
	# schedules nearby chunks while retaining an extra ring for hysteresis.
	# Instantiation remains time-sliced (2 objects/frame on Android).
	var active_radius:int=game.DRAW_DISTANCE.forest_active_chunk_radius(game.draw_distance_m,not game.pc_mode)
	var keep_radius:int=active_radius+1
	for dz in range(-keep_radius,keep_radius+1):
		for dx in range(-keep_radius,keep_radius+1):
			chunk_keep[center+Vector2i(dx,dz)]=true
	# Remove collision, meshes and their runtime instances, not merely hide them.
	for key in chunk_nodes.keys():
		if not chunk_keep.has(key):
			var node:Node3D=chunk_nodes[key]
			if is_instance_valid(node):
				for obj in node.get_children():mobile_scenery.erase(obj)
				scenery_root.remove_child(node)
				node.queue_free()
			chunk_nodes.erase(key)
			chunk_ready.erase(key)
	for key in chunk_pending_ids.keys():
		if not chunk_keep.has(key):chunk_pending_ids.erase(key)
	for dz in range(-active_radius,active_radius+1):
		for dx in range(-active_radius,active_radius+1):
			var key=center+Vector2i(dx,dz)
			if not chunk_jobs.has(key) or chunk_pending_ids.has(key):continue
			if chunk_nodes.has(key) and int(chunk_ready.get(key,0))>=(chunk_jobs[key] as Array).size():continue
			var distance=absi(dx)+absi(dz)
			chunk_pending.append({"chunk":key,"distance":distance})
			chunk_pending_ids[key]=true
	chunk_pending.sort_custom(func(a:Dictionary,b:Dictionary)->bool:
		return int(a.distance)<int(b.distance))

func _process_chunk_queue()->void:
	var deadline:int=Time.get_ticks_usec()+(SCENERY_FRAME_BUDGET_USEC if game.pc_mode else 1500)
	var spawned=0
	var max_per_frame:int=SCENERY_MAX_PER_FRAME if game.pc_mode else 2
	while chunk_pending.size()>0 and spawned<max_per_frame:
		if Time.get_ticks_usec()>=deadline:break
		var request:Dictionary=chunk_pending.pop_front()
		var key:Vector2i=request.chunk
		if not chunk_pending_ids.has(key):continue
		if not chunk_keep.has(key):
			chunk_pending_ids.erase(key)
			continue
		if not chunk_nodes.has(key):
			var container=Node3D.new()
			container.name="Chunk_%d_%d"%[key.x,key.y]
			scenery_root.add_child(container)
			chunk_nodes[key]=container
			chunk_ready[key]=0
		var job_index:int=int(chunk_ready[key])
		var jobs:Array=chunk_jobs.get(key,[])
		if job_index<jobs.size():
			_place_scenery(jobs[job_index],chunk_nodes[key])
			scenery_placed+=1
			job_index+=1
			chunk_ready[key]=job_index
			spawned+=1
		if job_index<jobs.size():
			chunk_pending.append({"chunk":key,"distance":int(request.distance)})
		else:
			chunk_pending_ids.erase(key)

func _refresh_mobile_scenery(dt:float)->void:
	if game.combat_arena_mode or game.bounty_area_mode or game.hub_mode or game.procedural_expedition_mode:return
	# Despite the legacy name, identical scene streaming is used on PC/Android.
	if not is_instance_valid(game.player):return
	chunk_update_left-=dt
	if chunk_update_left>0.0:return
	chunk_update_left=SCENERY_UPDATE_SECONDS
	_sync_mobile_landmarks()
	if chunk_last_pos!=Vector3.INF and game.player.global_position.distance_squared_to(chunk_last_pos)<SCENERY_UPDATE_METERS*SCENERY_UPDATE_METERS and _scenery_chunk_at(game.player.global_position)==chunk_center:return
	chunk_last_pos=game.player.global_position
	_refresh_streamed_scenery(game.player.global_position)
	if not game.pc_mode:
		var limit_sq:float=game.mobile_scenery_limit_m*game.mobile_scenery_limit_m
		for object in mobile_scenery:
			if not is_instance_valid(object):continue
			var offset=Vector2(object.global_position.x-game.player.global_position.x,object.global_position.z-game.player.global_position.z)
			object.visible=offset.length_squared()<=limit_sq
	_process_chunk_queue()

func prepare_forest()->void:
	scenery_root=Node3D.new()
	scenery_root.name="StreamedSceneryChunks"
	game.add_child(scenery_root)
	# No imported ground-cover geometry, textures, or per-variant batches.
	game._startup_note("six seamless ground materials prepared")
	# Generate the same positions, scales, rotations and proportions as before
	# without creating/rendering/colliding 400+ objects in a single frame.
	for i in range(260):
		var p= Vector3(game.rng.randf_range(-95,95),0,game.rng.randf_range(-95,95))
		if p.length() < 8: continue
		var scale_factor= game.rng.randf_range(1.6,3.6)
		if game.rng.randf() < 0.08: scale_factor *= 1.7
		var path= "res://assets/pine.glb" if game.rng.randf() < 0.55 else "res://assets/broadleaf.glb"
		scenery_jobs.append({"kind":"tree","position":p,"scale":scale_factor,
			"path":path,"rotation":game.rng.randf_range(0,TAU)})
	for i in range(160):
		var p= Vector3(game.rng.randf_range(-95,95),0,game.rng.randf_range(-95,95))
		if p.length() < 3: continue
		scenery_jobs.append({"kind":"rock","position":p,
			"scale":game.rng.randf_range(0.5,2.0),"rotation":game.rng.randf_range(0,TAU)})
	# Preserve all original deterministic world positions but instantiate
	# only local chunk instances, even on desktop.
	if not game.pc_mode and game.DIAG_MODE.skip_scenery(game.diagnostic_mode):
		scenery_jobs.clear()
	for job in scenery_jobs:
		var chunk:Vector2i=_scenery_chunk_at(job.position)
		if not chunk_jobs.has(chunk):chunk_jobs[chunk]=[]
		(chunk_jobs[chunk] as Array).append(job)
	# Legacy diagnostics retain the complete authored placement list.
	# Startup no longer waits for distant chunks to be built.
	_refresh_streamed_scenery(Vector3.ZERO,true)
