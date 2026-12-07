extends Node3D
## One ground surface per tile. Upright blades are vertices in that same mesh.
## Flat and grass batches occupy different tiles; they are never layered.
const QUALITY=preload("res://phone_quality.gd")
const TILE=6.0
const FULL_TUFTS=900
var game:Node3D
var hub:bool=false
var floor_y:float=0.004
var world_half:float=110.0
var density:float=1.0
var radius:int=6
var grass_enabled:bool=true
var material:ShaderMaterial
var grass_mesh:ArrayMesh
var flat_mesh:ArrayMesh
var grass_batch:MultiMeshInstance3D
var flat_batch:MultiMeshInstance3D
var center:=Vector2i(99999,99999)
var player_priority:bool=true

func _ready()->void:
	grass_enabled=QUALITY.uses_3d_grass_tile()
	density=float(QUALITY.values().ground_cover_density) if QUALITY.is_phone() else 1.0
	radius=ceili(float(QUALITY.values().scenery_m)/TILE) if QUALITY.is_phone() else 6
	flat_mesh=build_tile(0)
	grass_mesh=build_tile(roundi(FULL_TUFTS*density)) if grass_enabled else flat_mesh
	if material==null:
		material=ShaderMaterial.new()
		material.shader=preload("res://terrain_ground.gdshader")
	material.set_shader_parameter("hub_ground",hub)
	material.set_shader_parameter("single_grass",preload("res://generated_ground/grass.png"))
	material.set_shader_parameter("ground_limit",world_half)
	grass_batch=_batch("IntegratedGrassTiles",grass_mesh)
	flat_batch=_batch("FlatGroundTiles",flat_mesh)

func _batch(label:String,mesh:Mesh)->MultiMeshInstance3D:
	var node:=MultiMeshInstance3D.new()
	node.name=label
	var multi:=MultiMesh.new()
	multi.transform_format=MultiMesh.TRANSFORM_3D
	multi.mesh=mesh
	node.multimesh=multi
	node.material_override=material
	node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)
	return node

static func build_tile(tufts:int)->ArrayMesh:
	var vertices:=PackedVector3Array()
	var normals:=PackedVector3Array()
	var colors:=PackedColorArray()
	var uv:=PackedVector2Array()
	# Clockwise when viewed from above; identical footprint in every quality tier.
	for p in [Vector3(0,0,0),Vector3(TILE,0,0),Vector3(0,0,TILE),Vector3(TILE,0,0),Vector3(TILE,0,TILE),Vector3(0,0,TILE)]:
		vertices.append(p)
		normals.append(Vector3.UP)
		colors.append(Color(0,0,0,1))
		uv.append(Vector2(p.x,p.z)/1.524)
	var random:=RandomNumberGenerator.new()
	random.seed=918271
	for i in tufts:
		var root:=Vector3(random.randf()*TILE,0,random.randf()*TILE)
		var height:float=random.randf_range(0.16,0.32)
		var angle:float=random.randf()*TAU
		for blade in 3:
			var a:float=angle+float(blade)*TAU/3.0
			var side:=Vector3(cos(a),0,sin(a))*random.randf_range(0.02,0.04)
			var tip:=root+Vector3(-sin(a)*0.08,height*random.randf_range(0.7,1.0),cos(a)*0.08)
			for p in [root-side,root+side,tip]:
				vertices.append(p)
				normals.append(Vector3.UP)
				# Red marks blade geometry, green records height within the blade.
				colors.append(Color(1,(p.y-root.y)/0.32,0,1))
				uv.append(Vector2(root.x,root.z)/1.524)
	var arrays:=[]
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX]=vertices
	arrays[Mesh.ARRAY_NORMAL]=normals
	arrays[Mesh.ARRAY_COLOR]=colors
	arrays[Mesh.ARRAY_TEX_UV]=uv
	var mesh:=ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
	return mesh

func _set_tiles(batch:MultiMeshInstance3D,tiles:Array[Transform3D])->void:
	var multi:MultiMesh=batch.multimesh
	multi.instance_count=tiles.size()
	for i in tiles.size():multi.set_instance_transform(i,tiles[i])

func refresh(at:Vector3)->void:
	var next:=Vector2i(floori(at.x/TILE),floori(at.z/TILE))
	if next==center:return
	center=next
	var grass:Array[Transform3D]=[]
	var flat:Array[Transform3D]=[]
	var edge:int=ceili(world_half/TILE)
	for z in range(-edge,edge):
		for x in range(-edge,edge):
			var transform:=Transform3D(Basis.IDENTITY,Vector3(x*TILE,floor_y,z*TILE))
			if grass_enabled and absi(x-center.x)<=radius and absi(z-center.y)<=radius:
				grass.append(transform)
			else:flat.append(transform)
	_set_tiles(grass_batch,grass)
	_set_tiles(flat_batch,flat)

func _process(_dt:float)->void:
	if not is_instance_valid(game) or not is_instance_valid(game.player):return
	refresh(game.player.global_position)
	_update_player_priority()

func _update_player_priority()->void:
	var camera:Camera3D=game.camera
	var foot:Vector3=game.player.global_position
	var collider:=game.player.get_node_or_null("CollisionShape3D") as CollisionShape3D
	var height:float=1.8
	var width:float=0.55
	if collider!=null and collider.shape is CapsuleShape3D:
		height=collider.shape.height+0.15
		width=maxf(collider.shape.radius+0.18,0.5)
	var middle:Vector3=foot+Vector3.UP*height*0.5
	var enabled:bool=player_priority and not camera.is_position_behind(middle)
	material.set_shader_parameter("character_priority",enabled)
	if not enabled:return
	var size:Vector2=get_viewport().get_visible_rect().size
	var bottom:Vector2=camera.unproject_position(foot-Vector3.UP*0.06)
	var top:Vector2=camera.unproject_position(foot+Vector3.UP*height)
	var side:Vector2=camera.unproject_position(middle+camera.global_basis.x*width)
	var middle_screen:Vector2=camera.unproject_position(middle)
	material.set_shader_parameter("character_view_depth",-(camera.global_transform.affine_inverse()*middle).z)
	material.set_shader_parameter("character_bottom",bottom/size)
	material.set_shader_parameter("character_top",top/size)
	material.set_shader_parameter("character_radius",side.distance_to(middle_screen)/size.y+0.008)
	material.set_shader_parameter("screen_aspect",size.x/size.y)
