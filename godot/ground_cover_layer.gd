extends Node3D
## Procedurally distributes intact, source-textured miniature woodland assets.
## One MultiMesh draw batch per active variant; no per-object collision/scripts.
const TERRAIN := preload("res://terrain_layer.gd")
const GROUPS := ["plants", "debris", "elements", "woodland_bonus"]
const MAX_BONUS_VARIANTS := 4
const BASE_SEED := 19326
const CHUNK_METERS := 24.0
const CHUNK_RADIUS := 1
const CATEGORY_SCALE := {
	"tall_grass": 3.0, "small_fern": 2.1, "woodland_plant": 2.0,
	"woodland_extra": 1.8, "loose_stone": 1.0,
	"fallen_leaves": .95, "fallen_twig": 1.0,
	"fallen_branch": 1.05, "mushroom": .9,
	"moss_cluster": 1.45, "exposed_root": 1.2, "pinecone": .65
}
const BIOME_PALETTE := {
	"grass": ["tall_grass", "tall_grass", "woodland_plant", "woodland_plant", "small_fern", "woodland_extra", "fallen_leaves", "fallen_twig", "mushroom"],
	"dirt": ["fallen_twig", "fallen_branch", "loose_stone", "exposed_root", "fallen_leaves", "woodland_extra"],
	"leaves": ["fallen_leaves", "fallen_leaves", "fallen_twig", "fallen_branch", "mushroom", "mushroom", "pinecone", "woodland_plant"],
	"moss": ["moss_cluster", "moss_cluster", "small_fern", "woodland_plant", "mushroom", "fallen_branch"],
	"mud": ["exposed_root", "fallen_twig", "loose_stone", "moss_cluster"],
	"rocky": ["loose_stone", "loose_stone", "fallen_branch", "moss_cluster", "pinecone"]
}
var runtime_density := 1.0
# Phone already renders a single 24m scenery chunk; vegetation should keep
# only the same nearby chunk, not rebuild nine distant 40-mesh GPU batches.
var stream_radius:int=CHUNK_RADIUS
var _last_center:=Vector2i(999999,999999)
var batches: Dictionary = {}
var chunk_batches: Dictionary = {}
var chunk_sources: Dictionary = {}
var chunk_positions: Dictionary = {}
var desired_chunks: Dictionary = {}
var cover_streaming_enabled := true
var instance_counts: Dictionary = {}
var usable_variant_count := 0
var _next_group := 0
var _pending_meshes: Array = []
var _pending_model: Node3D
var _pending_index := 0
var _terrain
var _placements: Dictionary = {}
var _finished := false

func skip_all_runtime_groups() -> void:
	# Keep original source files and placement rules available for a normal run.
	_next_group=GROUPS.size()
	_pending_meshes.clear()
	_finished=true
	set_process(false)

func set_density(density:float) -> void:
	runtime_density=clampf(density,0.1,1.0)

func set_mobile_streaming(enabled:bool)->void:
	stream_radius=0 if enabled else CHUNK_RADIUS
	_last_center=Vector2i(999999,999999)
	set_stream_center(Vector3.ZERO)

func _ready() -> void:
	name = "GroundCoverLayer"
	_terrain = get_parent().get_node_or_null("TerrainLayer")
	_generate_placements()
	set_stream_center(Vector3.ZERO)
	set_process(true)

func _hash(x: int, z: int) -> int:
	return absi((x * 73856093 ^ z * 19349663) ^ ((x * 83492791 + z * 912783) >> 11))

func _category(id: String) -> String:
	for prefix in CATEGORY_SCALE:
		if id.begins_with(str(prefix) + "_"):
			return str(prefix)
	return ""

func _generate_placements() -> void:
	var rng := RandomNumberGenerator.new()
	for x in range(TERRAIN.MIN_X,TERRAIN.MAX_X+1):
		for z in range(TERRAIN.MIN_Z,TERRAIN.MAX_Z+1):
			if not _terrain._cell_enabled(x,z): continue
			var kind: String = _terrain._type_at(x,z)
			var palette: Array = BIOME_PALETTE[kind]
			rng.seed = BASE_SEED + _hash(x,z)
			# Clearer near spawn, and sparse across exposed mud/rocky soils.
			var density := 4 if kind in ["grass","leaves","moss"] else 3
			if kind in ["mud","rocky"]: density = 2
			if Vector2(float(x)*TERRAIN.CELL,float(z)*TERRAIN.CELL).length() < 2.4:
				density = mini(density,1)
			for i in range(density):
				var chosen: String = palette[rng.randi_range(0,palette.size()-1)]
				# No checkerboard-edge clutter: favor but do not require tile joins.
				var offset := Vector2(rng.randf_range(-.49,.49),rng.randf_range(-.49,.49))
				if rng.randf() < .38:
					if rng.randf()<.5:
						offset.x = (1.0 if rng.randf()<.5 else -1.0)*rng.randf_range(.36,.49)
					else:
						offset.y = (1.0 if rng.randf()<.5 else -1.0)*rng.randf_range(.36,.49)
				var pos := Vector3((float(x)+offset.x)*TERRAIN.CELL,.025,(float(z)+offset.y)*TERRAIN.CELL)
				var scale := rng.randf_range(.82,1.18)
				var yaw := rng.randf_range(0.0,TAU)
				if not _placements.has(chosen): _placements[chosen] = []
				(_placements[chosen] as Array).append({"position":pos,"scale":scale,"yaw":yaw,"rng":rng.randi()})

# Each imported variant is prepared on its own frame. On Android this avoids
# building four textured model collections and all MultiMesh transforms in one
# render frame; source geometry, textures, and placement seeds are preserved.
# Phone presets deterministically thin runtime instances without asset edits.
func _process(_delta: float) -> void:
	if _pending_meshes.is_empty():
		if is_instance_valid(_pending_model):
			_pending_model.free()
			_pending_model = null
		if _next_group >= GROUPS.size():
			_finished = true
			set_process(false)
			return
		var group: String = GROUPS[_next_group]
		_next_group += 1
		var packed := load("res://assets/ground_cover/%s.glb" % group) as PackedScene
		if packed == null:
			push_error("Ground-cover source cannot be loaded: "+group)
			return
		_pending_model = packed.instantiate() as Node3D
		# Keep the unpacked original out of the rendered scene; only batches render.
		_pending_meshes = _pending_model.find_children("*","MeshInstance3D",true,false)
		_pending_index = 0
	if _pending_index >= _pending_meshes.size():
		_pending_meshes.clear()
		return
	var meshes := _pending_meshes
	var inst := meshes[_pending_index] as MeshInstance3D
	_pending_index += 1
	if inst != null:
		var name_id: String = inst.name
		var category := _category(name_id)
		if category.is_empty():
			_pending_complete_variant()
			return
		if category == "woodland_extra" and int(name_id.get_slice("_",2))>MAX_BONUS_VARIANTS:
			_pending_complete_variant()
			return
		if inst.mesh == null or inst.mesh.get_surface_count() != 1:
			push_error("Ground-cover variant mesh invalid: "+name_id)
			_pending_complete_variant()
			return
		usable_variant_count += 1
		var transforms: Array = _placements.get(category,[])
		# Distribution is category based: spread evenly over all real variants.
		var variant_number := int(name_id.get_slice("_",name_id.get_slice_count("_")-1))-1
		var siblings := 0
		for candidate in meshes:
			if _category((candidate as MeshInstance3D).name)==category:
				siblings += 1
		if category=="woodland_extra":siblings=MAX_BONUS_VARIANTS
		var chosen: Array = []
		for j in transforms.size():
			if j % siblings == variant_number and (runtime_density >= 1.0 or float((j * 131 + variant_number * 67) % 1000) < runtime_density*1000.0):
				chosen.append(transforms[j])
		if chosen.is_empty():
			_pending_complete_variant()
			return
		# A shared source Mesh stays cached while nearby MultiMesh instances are
		# owned by individual chunks. No off-screen ground-cover transform buffer.
		chunk_sources[name_id] = {"mesh":inst.mesh,"category":category}
		instance_counts[name_id] = chosen.size()
		for placement in chosen:
			var chunk:Vector2i=_chunk_at(placement.position)
			if not chunk_positions.has(chunk):chunk_positions[chunk]={}
			var by_variant:Dictionary=chunk_positions[chunk]
			if not by_variant.has(name_id):by_variant[name_id]=[]
			(by_variant[name_id] as Array).append(placement)
		if not cover_streaming_enabled:
			for chunk in chunk_positions.keys():desired_chunks[chunk]=true
		_sync_chunks()
	_pending_complete_variant()

static func _chunk_at(pos:Vector3)->Vector2i:
	return Vector2i(floori(pos.x/CHUNK_METERS),floori(pos.z/CHUNK_METERS))

func set_stream_center(pos:Vector3)->void:
	if not cover_streaming_enabled:return
	var center:Vector2i=_chunk_at(pos)
	# Sub-chunk movement must not rebuild 40 GPU buffers for identical data.
	if center==_last_center:return
	_last_center=center
	var wanted:Dictionary={}
	for dz in range(-stream_radius,stream_radius+1):
		for dx in range(-stream_radius,stream_radius+1):
			wanted[center+Vector2i(dx,dz)]=true
	desired_chunks=wanted
	_sync_chunks()

func _sync_chunks()->void:
	# Merge nearby instances by source variant, preserving one draw call per
	# mesh as in the original system. Distant chunk transforms are not allocated
	# on the GPU. The lightweight placement specifications are deterministic.
	chunk_batches.clear()
	for key in desired_chunks.keys():
		if chunk_positions.has(key):
			var variants:Dictionary={}
			for name_id in chunk_positions[key]:
				variants[name_id]=(chunk_positions[key][name_id] as Array).size()
			chunk_batches[key]=variants
	for name_id in chunk_sources:
		var data:Dictionary=chunk_sources[name_id]
		var selected:Array=[]
		for key in chunk_batches:
			if (chunk_positions[key] as Dictionary).has(name_id):
				selected.append_array(chunk_positions[key][name_id])
		if selected.is_empty():
			if batches.has(name_id):
				var old:MultiMeshInstance3D=batches[name_id]
				if is_instance_valid(old):
					remove_child(old)
					old.queue_free()
				batches.erase(name_id)
			continue
		var multi:=MultiMesh.new()
		multi.transform_format=MultiMesh.TRANSFORM_3D
		multi.mesh=data.mesh
		multi.instance_count=selected.size()
		for i in selected.size():
			var placement:Dictionary=selected[i]
			var scale:float=CATEGORY_SCALE[str(data.category)]*float(placement.scale)
			multi.set_instance_transform(i,Transform3D(Basis(Vector3.UP,float(placement.yaw)).scaled(Vector3.ONE*scale),placement.position))
		if batches.has(name_id) and is_instance_valid(batches[name_id]):
			(batches[name_id] as MultiMeshInstance3D).multimesh=multi
		else:
			var node:=MultiMeshInstance3D.new()
			node.name=name_id.capitalize().replace("_","")+"StreamBatch"
			node.multimesh=multi
			add_child(node)
			batches[name_id]=node

func _pending_complete_variant() -> void:
	if _pending_index >= _pending_meshes.size():
		_pending_meshes.clear()

func is_finished() -> bool:
	return _finished
