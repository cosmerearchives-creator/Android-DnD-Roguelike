@tool
extends Node3D
## The Old Sewers, traced from the concept map. All shapes are written in the
## picture's pixels, so a spot on the picture can be edited directly here.
const PPM:=13.0                       # picture pixels per metre
const CENTRE:=Vector2(835,460)
const WALL_TOP:=2.3
const WATER_BED:=-0.55
const WATER_TOP:=-0.2
const STONE:=preload("res://sewer_stone.gdshader")
const WATER:=preload("res://water_tile.gdshader")
const FALL:=preload("res://sewer_fall.gdshader")
const FLOOR2:=preload("res://sewer_floor2_data.gd")

## Dry stone floor: rectangles [left, top, right, bottom] or outlines.
const FLOORS:=[
	[40,385,145,522],[145,428,430,490],                      # entrance and its passage
	[415,255,472,600],                                       # first crossroads
	[[415,262],[415,228],[455,200],[545,184],[545,252],[480,256]],
	[540,190,680,252],                                       # north walkway
	[[712,60],[878,60],[878,150],[712,150]],                 # pipe room
	[872,128,952,190],[672,130,720,160],
	[1025,244,1155,298],                                     # north-east walkway
	[1105,244,1152,692],                                     # east passage
	[472,430,1190,488],                                      # main passage
	[1150,430,1260,488],                                     # boss chamber door
	[975,638,1152,692],                                      # south-east walkway
	[365,590,505,662],[462,574,515,628],                     # south-west room
	[510,556,622,630],[565,625,625,748],                     # south stairs
	[558,738,718,806],[712,698,786,806],[558,800,642,872],   # south hall
	[700,800,962,852],[642,800,705,822],
	[[1222,365],[1252,305],[1325,245],[1420,228],[1505,228],[1590,252],[1632,320],
		[1636,585],[1575,655],[1462,690],[1440,700],[1370,700],[1340,675],[1290,648],[1232,568],[1222,515]],
]
## Sunken water.
const WATERS:=[
	[348,352,415,428],[318,495,415,592],                     # side pools
	[630,75,680,192],                                        # north channel
	[945,135,1032,300],[1032,215,1055,246],                  # waterfall shaft
	[[1112,195],[1148,163],[1262,160],[1292,196],[1345,218],[1330,262],[1262,222],[1150,224],[1150,246],[1112,246]],
	[[628,385],[668,348],[722,322],[778,322],[828,346],[878,356],[878,430],[628,430]],
	[[686,488],[878,488],[878,512],[1082,512],[1082,546],[880,548],[836,580],[722,580],[686,545]],
	[930,488,1082,512],
	[[912,652],[945,624],[1040,624],[1040,640],[977,642],[977,702],[962,728],[962,802],[912,802]],
	[492,748,560,874],[642,822,704,862],                     # south hall drains
	[1432,148,1498,262],[1375,690,1438,745],                 # boss chamber falls
]
## Iron gratings you walk across: [left, top, right, bottom].
const GRATES:=[
	[537,194,572,250],[1030,248,1054,296],[1112,302,1150,350],[418,550,470,588],
	[604,432,646,486],[715,432,785,486],[802,432,830,486],[960,432,1030,486],
	[1180,432,1242,486],[828,808,856,850],[922,780,956,802],
]
const TORCHES:=[[48,430],[48,495],[160,422],[160,495],[424,396],[462,396],[600,196],[600,246],
	[795,68],[1090,250],[1090,293],[672,436],[672,482],[874,436],[874,482],[1098,494],[1132,494],
	[1114,652],[448,656],[572,674],[612,674],[714,760],[714,794]]
const BRAZIERS:=[[1280,320],[1618,332],[1280,578],[1618,578]]
## Round pillars: [x, y, radius in metres, height].
const PILLARS:=[[1338,356,0.9,4.0],[1580,378,0.8,2.6],[1338,522,0.9,4.0],[1576,522,0.9,4.0],
	[1328,636,0.8,2.8],[1492,640,0.8,2.8],[362,382,0.7,3.0],[352,515,0.6,1.8],[412,640,0.7,2.8],
	[768,728,0.7,3.0],[866,385,0.7,3.0],[830,76,0.9,3.0],[1050,262,0.45,2.4]]
## Pipes: [x1, y1, x2, y2, radius in metres, height above floor].
const PIPES:=[[505,755,505,868,0.45,0.5],[545,745,545,868,0.45,0.5],[490,762,560,762,0.35,1.1],
	[678,68,775,68,0.55,1.2],[710,75,710,130,0.35,0.8],[630,818,640,858,0.45,0.4],
	[1228,368,1258,338,0.4,0.6],[1228,386,1266,354,0.4,0.6],[1222,404,1262,376,0.4,0.6]]
## Waterfalls: [x, y of the outlet, width in metres, height].
const FALLS:=[[1465,168,2.6,3.6],[1405,696,2.4,0.9],[746,352,2.0,2.6],[988,190,2.0,2.4],
	[996,500,1.4,0.7],[760,540,1.2,0.6],[996,640,1.0,0.8]]
const RUBBLE:=[[740,110],[760,125],[775,150],[480,652],[640,386],[1250,610],[1360,660],[1520,655],
	[1385,285],[1545,285],[855,90],[773,770],[660,742],[180,500]]

var _walk:={}      # Vector2i cell -> 0 floor, 1 water
var _wall:={}      # Vector2i cell -> true
var _lights:Array[Vector3]=[]
var _flames:Array[OmniLight3D]=[]
var _solid:ShaderMaterial
var _floor_mat:ShaderMaterial
var _body:StaticBody3D
## Which floor of the Old Sewers to build (set before the node is added).
var floor_number:int=1
var _hero_light:OmniLight3D

static func spot(x:float,y:float,height:float=0.0)->Vector3:
	return Vector3((x-CENTRE.x)/PPM,height,(y-CENTRE.y)/PPM)

## Where the player arrives, and where the way home is.
static func entrance()->Vector3:
	return spot(122,458,0.05)
static func way_out()->Vector3:
	return spot(68,458)

## The same three places for any floor. The descent is the drain at the end.
static func entrance_at(floor_number:int)->Vector3:
	if floor_number==2:return spot(FLOOR2.ENTRANCE.x,FLOOR2.ENTRANCE.y,0.05)
	return entrance()
static func way_out_at(floor_number:int)->Vector3:
	if floor_number==2:return spot(FLOOR2.WAY_OUT.x,FLOOR2.WAY_OUT.y)
	return way_out()
static func descend_at(floor_number:int)->Vector3:
	if floor_number==2:return spot(FLOOR2.DESCEND.x,FLOOR2.DESCEND.y)
	return spot(1452,452)

static func cell_of(point:Vector3)->Vector2i:
	return Vector2i(floori(point.x),floori(point.z))

func is_walkable(point:Vector3)->bool:
	return _walk.has(cell_of(point))

func _ready()->void:
	for child in get_children(true):
		if child.has_meta("sewer_part"):child.free()
	_walk.clear()
	_wall.clear()
	_lights.clear()
	_flames.clear()
	if floor_number==2:
		_trace_rows()
		for t in FLOOR2.TORCHES:_lights.append(spot(t[0],t[1],1.7))
	else:
		_trace()
		for t in TORCHES:_lights.append(spot(t[0],t[1],1.7))
		for b in BRAZIERS:_lights.append(spot(b[0],b[1],1.5))
	_materials()
	_body=StaticBody3D.new()
	_part(_body)
	_build_ground()
	_build_walls()
	_build_water()
	if floor_number==2:_dress_floor_two()
	else:_dress_floor_one()
	# A soft cool light from above so shapes read between the torches.
	var fill:=DirectionalLight3D.new()
	fill.rotation_degrees=Vector3(-62,28,0)
	fill.light_color=Color(0.72,0.80,0.82)
	fill.light_energy=0.55
	_part(fill)
	_hero_light=OmniLight3D.new()
	_hero_light.light_color=Color(1.0,0.85,0.66)
	_hero_light.light_energy=0.9
	_hero_light.omni_range=7.0
	_part(_hero_light)

func _dress_floor_one()->void:
	for g in GRATES:_grate(g)
	_round_drain(spot(441,458),2.0)
	_round_drain(spot(1452,452),3.4)
	_rings(spot(1452,452))
	for t in TORCHES:_torch(spot(t[0],t[1]))
	for b in BRAZIERS:_brazier(spot(b[0],b[1]))
	for p in PILLARS:_pillar(spot(p[0],p[1]),p[2],p[3])
	for p in PIPES:_pipe(spot(p[0],p[1],p[5]),spot(p[2],p[3],p[5]),p[4])
	for f in FALLS:_waterfall(spot(f[0],f[1]),f[2],f[3])
	for r in RUBBLE:_rubble(spot(r[0],r[1]))
	for x in [1365,1566]:_banner(spot(x,252))
	_gate(spot(62,458))

func _dress_floor_two()->void:
	for d in FLOOR2.DRAINS:_round_drain(spot(d[0],d[1]),d[2])
	_rings(spot(FLOOR2.DESCEND.x,FLOOR2.DESCEND.y))
	for t in FLOOR2.TORCHES:_torch(spot(t[0],t[1]))
	# The big chamber glows violet.
	for g in FLOOR2.GLOWS:
		var glow:=OmniLight3D.new()
		glow.position=spot(g[0],g[1],2.6)
		glow.light_color=Color(0.62,0.30,0.95)
		glow.light_energy=1.3
		glow.omni_range=13.0
		_part(glow)
	_gate(spot(FLOOR2.GATE.x,FLOOR2.GATE.y))

func _part(node:Node)->Node:
	node.set_meta("sewer_part",true)
	add_child(node,false,Node.INTERNAL_MODE_BACK)
	return node

func _trace()->void:
	var stamp:=func(shape:Array,kind:int):
		var outline:PackedVector2Array=[]
		if shape[0] is Array:
			for p in shape:outline.append(Vector2(p[0],p[1]))
		else:
			outline=[Vector2(shape[0],shape[1]),Vector2(shape[2],shape[1]),Vector2(shape[2],shape[3]),Vector2(shape[0],shape[3])]
		var low:=outline[0]
		var high:=outline[0]
		for p in outline:
			low=low.min(p)
			high=high.max(p)
		var first:=cell_of(spot(low.x,low.y))
		var last:=cell_of(spot(high.x,high.y))
		for cx in range(first.x,last.x+1):
			for cz in range(first.y,last.y+1):
				var pixel:=Vector2(cx+0.5,cz+0.5)*PPM+CENTRE
				if Geometry2D.is_point_in_polygon(pixel,outline):_walk[Vector2i(cx,cz)]=kind
	for shape in WATERS:stamp.call(shape,1)
	for shape in FLOORS:stamp.call(shape,0)
	for cell in _walk:
		for dx in range(-1,2):
			for dz in range(-1,2):
				var near:Vector2i=cell+Vector2i(dx,dz)
				if not _walk.has(near):_wall[near]=true

## Floor two comes from a grid of cells rather than a list of shapes.
func _trace_rows()->void:
	var rows:PackedStringArray=FLOOR2.ROWS
	for j in rows.size():
		var line:String=rows[j]
		for i in line.length():
			var ch:=line[i]
			if ch=='.':continue
			_walk[Vector2i(FLOOR2.X0+i,FLOOR2.Z0+j)]=1 if ch=='w' else 0
	for cell in _walk:
		for dx in range(-1,2):
			for dz in range(-1,2):
				var near:Vector2i=cell+Vector2i(dx,dz)
				if not _walk.has(near):_wall[near]=true

func _materials()->void:
	_solid=ShaderMaterial.new()
	_solid.shader=STONE
	_solid.set_shader_parameter("see_through",true)
	_floor_mat=ShaderMaterial.new()
	_floor_mat.shader=STONE
	_floor_mat.set_shader_parameter("stone",Color(0.46,0.42,0.34))
	_floor_mat.set_shader_parameter("block",Vector2(0.75,0.75))

## Torch glow reaching a point, 0..1.
func _glow(at:Vector3)->Color:
	var sum:=0.0
	for light in _lights:
		var d:=Vector2(at.x-light.x,at.z-light.z).length()
		if d<7.5:sum+=pow(1.0-d/7.5,2.0)*0.85
	return Color(minf(sum,1.0),0,0)

func _quad(st:SurfaceTool,a:Vector3,b:Vector3,c:Vector3,d:Vector3,capstone:=false)->void:
	var normal:=(c-a).cross(b-a).normalized()
	for v in [a,b,c,a,c,d]:
		st.set_normal(normal)
		var light:=_glow(v)
		light.g=1.0 if capstone else 0.0
		st.set_color(light)
		st.add_vertex(v)

func _mesh(st:SurfaceTool,material:Material)->MeshInstance3D:
	var node:=MeshInstance3D.new()
	node.mesh=st.commit()
	node.material_override=material
	_part(node)
	return node

## A corner is sunk only when every cell around it is water, so each bank is a
## slope that can be walked down and back up.
func _height(cx:int,cz:int)->float:
	for dx in [-1,0]:
		for dz in [-1,0]:
			var near:=Vector2i(cx+dx,cz+dz)
			if _walk.get(near,-1)==0:return 0.0
	return WATER_BED

func _build_ground()->void:
	var st:=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var faces:PackedVector3Array=[]
	for cell in _walk:
		var x:int=cell.x
		var z:int=cell.y
		var a:=Vector3(x,_height(x,z),z)
		var b:=Vector3(x+1,_height(x+1,z),z)
		var c:=Vector3(x+1,_height(x+1,z+1),z+1)
		var d:=Vector3(x,_height(x,z+1),z+1)
		_quad(st,a,b,c,d)
		faces.append_array([a,b,c,a,c,d])
	_mesh(st,_floor_mat)
	var shape:=ConcavePolygonShape3D.new()
	shape.set_faces(faces)
	shape.backface_collision=true
	var holder:=CollisionShape3D.new()
	holder.shape=shape
	_body.add_child(holder)

func _build_walls()->void:
	var st:=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var sides:={Vector2i(0,-1):[Vector2(0,0),Vector2(1,0)],Vector2i(1,0):[Vector2(1,0),Vector2(1,1)],
		Vector2i(0,1):[Vector2(1,1),Vector2(0,1)],Vector2i(-1,0):[Vector2(0,1),Vector2(0,0)]}
	for cell in _wall:
		var rough:float=0.16*float(absi(hash(cell))%3)
		var top:=WALL_TOP+rough
		var o:=Vector3(cell.x,0,cell.y)
		_quad(st,o+Vector3(0,top,0),o+Vector3(1,top,0),o+Vector3(1,top,1),o+Vector3(0,top,1),true)
		for side in sides:
			var near:Vector2i=cell+side
			var floor_below:=WATER_BED
			if _wall.has(near):
				floor_below=WALL_TOP+0.16*float(absi(hash(near))%3)
				if floor_below>=top:continue
			var a:Vector2=sides[side][0]
			var b:Vector2=sides[side][1]
			var low_a:=o+Vector3(a.x,floor_below,a.y)
			var low_b:=o+Vector3(b.x,floor_below,b.y)
			_quad(st,o+Vector3(a.x,top,a.y),low_a,low_b,o+Vector3(b.x,top,b.y))
	var node:=_mesh(st,_solid)
	node.name="Walls"
	# One box per straight run of wall cells.
	var done:={}
	var cells:Array=_wall.keys()
	cells.sort_custom(func(p:Vector2i,q:Vector2i):return p.y<q.y or (p.y==q.y and p.x<q.x))
	for cell in cells:
		if done.has(cell):continue
		var length:=0
		while _wall.has(cell+Vector2i(length,0)):
			done[cell+Vector2i(length,0)]=true
			length+=1
		var box:=BoxShape3D.new()
		box.size=Vector3(length,5.0,1.0)
		var holder:=CollisionShape3D.new()
		holder.shape=box
		holder.position=Vector3(cell.x+length*0.5,1.5,cell.y+0.5)
		_body.add_child(holder)

func _build_water()->void:
	var st:=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for cell in _walk:
		# Reach one cell under the banks so there is no gap at the edge.
		var wet:bool=_walk[cell]==1
		if not wet:
			for side in [Vector2i(1,0),Vector2i(-1,0),Vector2i(0,1),Vector2i(0,-1)]:
				if _walk.get(cell+side,-1)==1:wet=true
		if not wet:continue
		var o:=Vector3(cell.x,WATER_TOP,cell.y)
		for v in [Vector3(0,0,0),Vector3(1,0,0),Vector3(1,0,1),Vector3(0,0,0),Vector3(1,0,1),Vector3(0,0,1)]:
			st.set_normal(Vector3.UP)
			st.add_vertex(o+v)
	var material:=ShaderMaterial.new()
	material.shader=WATER
	material.set_shader_parameter("deep",Color(0.06,0.20,0.18))
	material.set_shader_parameter("shallow",Color(0.14,0.34,0.28))
	material.set_shader_parameter("foam",Color(0.35,0.55,0.48))
	_mesh(st,material).name="Water"

func _flat(colour:Color,glow:float=0.0,metal:float=0.0)->StandardMaterial3D:
	var material:=StandardMaterial3D.new()
	material.albedo_color=colour
	material.metallic=metal
	material.roughness=0.55 if metal>0.0 else 0.9
	if glow>0.0:
		material.emission_enabled=true
		material.emission=colour
		material.emission_energy_multiplier=glow
	return material

func _shape(mesh:Mesh,at:Vector3,material:Material,turn:=Vector3.ZERO)->MeshInstance3D:
	var node:=MeshInstance3D.new()
	node.mesh=mesh
	node.material_override=material
	node.position=at
	node.rotation=turn
	_part(node)
	return node

func _box(size:Vector3,at:Vector3,material:Material,turn:=Vector3.ZERO)->MeshInstance3D:
	var mesh:=BoxMesh.new()
	mesh.size=size
	return _shape(mesh,at,material,turn)

func _tube(radius:float,height:float,at:Vector3,material:Material,turn:=Vector3.ZERO,top:=-1.0)->MeshInstance3D:
	var mesh:=CylinderMesh.new()
	mesh.bottom_radius=radius
	mesh.top_radius=radius if top<0.0 else top
	mesh.height=height
	mesh.radial_segments=14
	mesh.rings=1
	return _shape(mesh,at,material,turn)

func _block_circle(at:Vector3,radius:float)->void:
	var shape:=CylinderShape3D.new()
	shape.radius=radius
	shape.height=3.0
	var holder:=CollisionShape3D.new()
	holder.shape=shape
	holder.position=at+Vector3(0,1.5,0)
	_body.add_child(holder)

func _grate(g:Array)->void:
	var iron:=_flat(Color(0.30,0.24,0.16),0.0,0.55)
	var a:=spot(g[0],g[1])
	var b:=spot(g[2],g[3])
	var size:=b-a
	var mid:=(a+b)*0.5
	var x:=0.0
	while x<=size.x+0.01:
		_box(Vector3(0.12,0.08,size.z),Vector3(a.x+x,0.05,mid.z),iron)
		x+=size.x/maxf(1.0,roundf(size.x/0.55))
	var z:=0.0
	while z<=size.z+0.01:
		_box(Vector3(size.x,0.08,0.12),Vector3(mid.x,0.06,a.z+z),iron)
		z+=size.z/maxf(1.0,roundf(size.z/0.55))

func _round_drain(at:Vector3,radius:float)->void:
	var iron:=_flat(Color(0.36,0.28,0.17),0.1,0.5)
	_tube(radius,0.04,at+Vector3(0,0.02,0),_flat(Color(0.02,0.02,0.02)))
	var ring:=TorusMesh.new()
	ring.inner_radius=radius-0.2
	ring.outer_radius=radius+0.1
	_shape(ring,at+Vector3(0,0.03,0),iron).scale.y=0.35
	var inner:=TorusMesh.new()
	inner.inner_radius=radius*0.5-0.07
	inner.outer_radius=radius*0.5+0.07
	_shape(inner,at+Vector3(0,0.05,0),iron).scale.y=0.35
	for i in 6:
		_box(Vector3(radius*2.0,0.07,0.11),at+Vector3(0,0.06,0),iron,Vector3(0,PI*i/6.0,0))

## Rings of darker paving around the boss chamber's drain.
func _rings(at:Vector3)->void:
	for radius in [4.4,7.0,9.8]:
		var ring:=TorusMesh.new()
		ring.inner_radius=radius-0.12
		ring.outer_radius=radius+0.12
		ring.rings=64
		_shape(ring,at+Vector3(0,0.01,0),_flat(Color(0.20,0.17,0.12))).scale.y=0.08

func _flame(at:Vector3,size:float,energy:float,reach:float)->void:
	var drop:=SphereMesh.new()
	drop.radius=size
	drop.height=size*3.2
	drop.radial_segments=8
	drop.rings=4
	_shape(drop,at,_flat(Color(1.0,0.55,0.12),3.0))
	var light:=OmniLight3D.new()
	light.position=at+Vector3(0,0.3,0)
	light.light_color=Color(1.0,0.58,0.22)
	light.light_energy=energy
	light.omni_range=reach
	light.set_meta("energy",energy)
	_part(light)
	_flames.append(light)

func _torch(at:Vector3)->void:
	var wood:=_flat(Color(0.16,0.09,0.04))
	_tube(0.09,1.3,at+Vector3(0,0.65,0),wood)
	_tube(0.2,0.18,at+Vector3(0,1.35,0),_flat(Color(0.12,0.10,0.08),0.0,0.8),Vector3.ZERO,0.26)
	_flame(at+Vector3(0,1.62,0),0.13,1.4,6.0)
	_block_circle(at,0.18)

func _brazier(at:Vector3)->void:
	var iron:=_flat(Color(0.16,0.11,0.06),0.0,0.8)
	_tube(0.45,0.8,at+Vector3(0,0.4,0),iron,Vector3.ZERO,0.25)
	_tube(0.4,0.45,at+Vector3(0,1.0,0),iron,Vector3.ZERO,0.85)
	_flame(at+Vector3(0,1.5,0),0.32,2.4,10.0)
	_block_circle(at,0.85)

func _stone_part(mesh:CylinderMesh,at:Vector3)->void:
	var st:=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var arrays:=mesh.get_mesh_arrays()
	var points:PackedVector3Array=arrays[Mesh.ARRAY_VERTEX]
	var normals:PackedVector3Array=arrays[Mesh.ARRAY_NORMAL]
	for i in arrays[Mesh.ARRAY_INDEX]:
		st.set_normal(normals[i])
		var light:=_glow(at+points[i])
		light.g=1.0 if normals[i].y>0.9 else 0.0
		st.set_color(light)
		st.add_vertex(points[i])
	_mesh(st,_solid).position=at

func _pillar(at:Vector3,radius:float,height:float)->void:
	for piece in [[radius*1.35,0.45,0.22],[radius,height,height*0.5],[radius*1.3,0.4,height+0.1]]:
		var mesh:=CylinderMesh.new()
		mesh.top_radius=piece[0]
		mesh.bottom_radius=piece[0]
		mesh.height=piece[1]
		mesh.radial_segments=10
		_stone_part(mesh,at+Vector3(0,piece[2],0))
	_block_circle(at,radius*1.2)

func _pipe(a:Vector3,b:Vector3,radius:float)->void:
	var rust:=_flat(Color(0.42,0.29,0.18),0.0,0.5)
	var along:=b-a
	var node:=_tube(radius,along.length(),(a+b)*0.5,rust)
	var turn:=Basis(Quaternion(Vector3.UP,along.normalized()))
	node.basis=turn
	for end in [a,b,(a+b)*0.5]:
		_tube(radius*1.25,0.22,end,rust).basis=turn
	var box:=BoxShape3D.new()
	box.size=Vector3(radius*2.0,along.length(),a.y+radius)
	var holder:=CollisionShape3D.new()
	holder.shape=box
	holder.transform=Transform3D(Basis(Quaternion(Vector3.UP,along.normalized())),Vector3((a.x+b.x)*0.5,(a.y+radius)*0.5,(a.z+b.z)*0.5))
	_body.add_child(holder)

func _waterfall(at:Vector3,width:float,height:float)->void:
	var sheet:=QuadMesh.new()
	sheet.size=Vector2(width,height-WATER_TOP)
	var material:=ShaderMaterial.new()
	material.shader=FALL
	_shape(sheet,at+Vector3(0,(height+WATER_TOP)*0.5,0),material)
	var dark:=_flat(Color(0.015,0.015,0.012))
	var stone:=_flat(Color(0.22,0.19,0.15))
	_tube(width*0.62,0.7,at+Vector3(0,height,-0.45),stone,Vector3(PI/2,0,0))
	_tube(width*0.5,0.74,at+Vector3(0,height,-0.43),dark,Vector3(PI/2,0,0))
	var foam:=_flat(Color(0.68,0.82,0.80),0.25)
	for i in 9:
		var puff:=SphereMesh.new()
		puff.radius=0.18+0.05*(i%3)
		puff.height=puff.radius
		_shape(puff,at+Vector3((i-4)*width/9.0,WATER_TOP,0.15+0.2*(i%2)),foam)

func _rubble(at:Vector3)->void:
	var rng:=RandomNumberGenerator.new()
	rng.seed=hash(at)
	for i in 6:
		var size:=rng.randf_range(0.18,0.5)
		var shade:=rng.randf_range(0.13,0.24)
		_box(Vector3(size,size*0.7,size*0.85),at+Vector3(rng.randf_range(-0.8,0.8),size*0.3,rng.randf_range(-0.6,0.6)),
			_flat(Color(shade,shade*0.9,shade*0.72)),Vector3(rng.randf(),rng.randf_range(0.0,TAU),rng.randf()*0.4))

func _banner(at:Vector3)->void:
	var red:=_flat(Color(0.42,0.04,0.03),0.18)
	var gold:=_flat(Color(0.75,0.55,0.15),0.25,0.4)
	_box(Vector3(1.8,3.0,0.08),at+Vector3(0,2.4,0),red)
	_box(Vector3(2.2,0.14,0.14),at+Vector3(0,3.95,0),gold)
	for lean in [-0.7,0.7]:
		_box(Vector3(0.14,1.3,0.06),at+Vector3(0,2.5,0.06),gold,Vector3(0,0,lean))

## The barred gate you came in through.
func _gate(at:Vector3)->void:
	var iron:=_flat(Color(0.10,0.08,0.06),0.0,0.75)
	var stone:=_flat(Color(0.24,0.21,0.17))
	_box(Vector3(0.1,3.0,4.0),at+Vector3(-1.05,1.5,0),_flat(Color(0.012,0.01,0.008)))
	for i in 9:
		_box(Vector3(0.12,2.9,0.12),at+Vector3(-0.9,1.45,(i-4)*0.46),iron)
	for y in [0.7,2.2]:
		_box(Vector3(0.16,0.12,4.0),at+Vector3(-0.88,y,0),iron)
	for z in [-2.25,2.25]:
		_box(Vector3(0.6,3.2,0.55),at+Vector3(-0.8,1.6,z),stone)
	_box(Vector3(0.6,0.5,5.05),at+Vector3(-0.8,3.3,0),stone)

func _process(_delta:float)->void:
	if Engine.is_editor_hint():return
	var game:Node=get_parent()
	var hero:=game.get("player") as Node3D
	if hero==null:return
	var chest:=hero.global_position+Vector3(0,0.8,0)
	_solid.set_shader_parameter("player_at",chest)
	_hero_light.position=chest+Vector3(0,1.8,0)
	# Only the nearest flames cast real light, which keeps phones fast; the rest
	# is already painted onto the stone.
	var now:=Time.get_ticks_msec()*0.001
	for i in _flames.size():
		var light:=_flames[i]
		light.visible=light.global_position.distance_to(chest)<17.0
		light.light_energy=float(light.get_meta("energy"))*(1.0+0.12*sin(now*11.0+i*2.3)+0.06*sin(now*23.0+i))
	# Underground: no sky and no sun, whatever the hour.
	for node in game.find_children("*","DirectionalLight3D",true,false):
		if not node.has_meta("sewer_part"):(node as DirectionalLight3D).visible=false
	for node in game.find_children("*","WorldEnvironment",true,false):
		var env:=(node as WorldEnvironment).environment
		if env==null:continue
		env.background_mode=Environment.BG_COLOR
		env.background_color=Color.BLACK
		env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
		env.ambient_light_color=Color(0.52,0.55,0.52)
		env.ambient_light_energy=0.85
		env.fog_enabled=false
