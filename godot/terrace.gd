@tool
extends Node3D
## A raised stone platform with stairs. Change the numbers in the Inspector.
## Anything standing on it should be lifted to the same height.
const KIT:=preload("res://generated_house.gd")
const TOPS:={"Stone":1,"Grass":2,"Dirt":0}
@export var size:=Vector2(10,8):
	set(v):
		size=v
		_rebuild()
@export_range(0.4,6.0,0.1) var height:=2.0:
	set(v):
		height=v
		_rebuild()
@export_enum("Stone","Grass","Dirt") var top:="Stone":
	set(v):
		top=v
		_rebuild()
@export var stairs_north:=false:
	set(v):
		stairs_north=v
		_rebuild()
@export var stairs_south:=true:
	set(v):
		stairs_south=v
		_rebuild()
@export var stairs_east:=false:
	set(v):
		stairs_east=v
		_rebuild()
@export var stairs_west:=false:
	set(v):
		stairs_west=v
		_rebuild()
@export_range(1.5,8.0,0.1) var stair_width:=3.6:
	set(v):
		stair_width=v
		_rebuild()
var _made:Node3D

func _ready()->void:
	_rebuild()

func _rebuild()->void:
	if not is_inside_tree():return
	if _made!=null:_made.free()
	_made=Node3D.new()
	add_child(_made,false,Node.INTERNAL_MODE_FRONT)
	var body:=StaticBody3D.new()
	_made.add_child(body)
	var half:=size*0.5
	var rng:=RandomNumberGenerator.new()
	rng.seed=int(size.x*37+size.y*101+height*11)
	# Top surface.
	var surface:=SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	surface.set_normal(Vector3.UP)
	for p in [Vector2(-1,-1),Vector2(1,-1),Vector2(1,1),Vector2(-1,-1),Vector2(1,1),Vector2(-1,1)]:
		surface.set_uv(p*half/1.524)
		surface.add_vertex(Vector3(p.x*half.x,height,p.y*half.y))
	var deck:=MeshInstance3D.new()
	deck.mesh=surface.commit()
	var tiles:MeshLibrary=load("res://placeables/ground_tiles.tres")
	var tile:Mesh=tiles.get_item_mesh(TOPS[top])
	var look:Material=tile.surface_get_material(0).duplicate()
	if look is BaseMaterial3D:
		look.uv1_triplanar=true
		look.uv1_world_triplanar=true
		look.uv1_scale=Vector3.ONE*0.65
		look.cull_mode=BaseMaterial3D.CULL_DISABLED
	deck.material_override=look
	_made.add_child(deck)
	# Stone block retaining walls.
	var st:=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rows:=maxi(1,roundi(height/0.45))
	var row_height:=height/rows
	for side in [[Vector3(0,0,-half.y),Vector3.RIGHT,size.x],[Vector3(0,0,half.y),Vector3.RIGHT,size.x],
			[Vector3(-half.x,0,0),Vector3.BACK,size.y],[Vector3(half.x,0,0),Vector3.BACK,size.y]]:
		var middle:Vector3=side[0]
		var along:Vector3=side[1]
		var length:float=side[2]
		var across:=Vector3(absf(along.z),0,absf(along.x))
		for r in rows:
			var from:=-length*0.5
			var first:=true
			while from<length*0.5-0.01:
				var wide:=rng.randf_range(0.7,1.4)
				if first and r%2==1:wide*=0.5
				first=false
				var to:=minf(from+wide,length*0.5)
				var block:Vector3=along.abs()*(to-from-0.05)+across*rng.randf_range(0.34,0.44)+Vector3.UP*(row_height-0.05)
				KIT._box(st,middle+along*(from+to)*0.5+Vector3.UP*(r+0.5)*row_height,block,KIT._shade(Color("#615c55"),rng,0.14))
				from=to
		# Cap stones around the rim.
		KIT._box(st,middle+Vector3.UP*(height+0.01),along.abs()*(length+0.5)+across*0.52+Vector3.UP*0.1,Color("#767067"))
	_solid(body,Vector3(size.x,height,size.y),Vector3(0,height*0.5,0))
	for entry in [[stairs_north,Vector3(0,0,-1),half.y],[stairs_south,Vector3(0,0,1),half.y],
			[stairs_east,Vector3(1,0,0),half.x],[stairs_west,Vector3(-1,0,0),half.x]]:
		if entry[0]:_stairs(st,body,entry[1],entry[2])
	var walls:=MeshInstance3D.new()
	var mesh:=st.commit()
	var stone:=StandardMaterial3D.new()
	stone.vertex_color_use_as_albedo=true
	stone.vertex_color_is_srgb=true
	stone.roughness=0.95
	mesh.surface_set_material(0,stone)
	walls.mesh=mesh
	_made.add_child(walls)

func _solid(body:StaticBody3D,dimensions:Vector3,at:Vector3)->void:
	var shape:=CollisionShape3D.new()
	var box:=BoxShape3D.new()
	box.size=dimensions
	shape.shape=box
	shape.position=at
	body.add_child(shape)

## Steps going down away from one side, with a smooth ramp to walk on.
func _stairs(st:SurfaceTool,body:StaticBody3D,out:Vector3,edge:float)->void:
	var side:=Vector3(absf(out.z),0,absf(out.x))
	var run:=height*1.7
	var count:=maxi(2,roundi(height/0.22))
	for i in count:
		var h:=height*float(count-i)/count
		var depth:=run/count
		var at:=out*(edge+depth*(i+0.5))+Vector3.UP*h*0.5
		KIT._box(st,at,side*stair_width+out.abs()*(depth+0.02)+Vector3.UP*h,Color("#7d776d") if i%2==0 else Color("#625d55"))
	for s in [-1.0,1.0]:
		var offset:Vector3=side*s*(stair_width*0.5+0.16)
		KIT._beam(st,out*edge+offset+Vector3.UP*(height+0.15),out*(edge+run)+offset+Vector3.UP*0.2,0.3,Color("#55514b"))
	var points:=PackedVector3Array()
	for s in [-1.0,1.0]:
		var offset:Vector3=side*s*stair_width*0.5
		# The ramp tops out just past the rim so feet never catch on it.
		points.append(out*(edge-0.05)+offset+Vector3.UP*(height+0.03))
		points.append(out*(edge+0.3)+offset+Vector3.UP*(height+0.03))
		points.append(out*(edge+run+0.3)+offset)
		points.append(out*(edge-0.05)+offset)
	var shape:=CollisionShape3D.new()
	var wedge:=ConvexPolygonShape3D.new()
	wedge.points=points
	shape.shape=wedge
	body.add_child(shape)
