extends Node3D
## The Forest, level 1: Goblin Hollow. Traced from the concept picture, in the
## picture's pixels (1536 x 1024), so a spot on the picture can be edited here.
## The ground is a height map with three raised levels (high ground), a river
## valley (low ground), stairs/ramps and bridges between them.
const PPM:=13.0                        # picture pixels per metre
const CENTRE:=Vector2(768,512)
const SIZE:=Vector2(1536,1024)
const CELL:=0.5                        # metres per height-map cell
const MARGIN:=4.0                      # metres of ground past the picture edge
const RIVER_BED:=-1.7
const WATER_TOP:=-0.8
const FOLIAGE:=preload("res://procedural_expedition_foliage.gd")
const GROUND:=preload("res://forest_ground.gdshader")
const STONE:=preload("res://procedural_expedition_stone.gdshader")
const BARK:=preload("res://procedural_expedition_bark.gdshader")
const LEAVES:=preload("res://procedural_expedition_leaves.gdshader")
const CAMPFIRE:=preload("res://campfire_site.gd")

## Raised ground: [height in metres, outline]. Later entries win.
const LEVELS:=[
	# North-west high ground: the cave and its path.
	[2.4,[[-60,-60],[690,-60],[690,190],[520,232],[470,330],[400,430],[330,470],[240,482],[140,492],[-60,500]]],
	# Central plateau.
	[1.6,[[540,252],[620,216],[700,240],[722,330],[690,402],[600,426],[530,380]]],
	# North bank above the river.
	[1.0,[[742,-60],[1070,-60],[1070,300],[962,262],[862,204],[762,182]]],
	# North-east ruins plateau.
	[3.0,[[1070,-60],[1600,-60],[1600,332],[1400,352],[1262,372],[1132,332],[1070,302]]],
]
## River centre line [x, y, half width in metres], flowing south to the pool.
const RIVER:=[[724,-60,1.7],[724,60,1.8],[736,150,1.9],[770,222,2.1],[830,272,2.4],[890,322,2.6],
	[960,372,2.8],[1000,452,2.9],[1012,560,3.0],[1022,640,3.2],[1064,720,3.6],[1112,786,4.0]]
const POOL:=[1135,790,150,80]          # centre x, y and radii in pixels
## Stairs and ramps: [x1, y1, x2, y2, width in pixels, height at 1, height at 2].
const RAMPS:=[
	[388,458,432,552,52,2.4,0.0],     # high ground down to the camp road
	[642,418,642,508,64,1.6,0.0],     # central plateau, south side
	[1196,364,1262,456,60,3.0,0.0],   # ruins stairs from the east
	[1010,286,1016,378,60,1.0,0.0],   # north bank down to the road
	[1018,206,1112,200,62,1.0,3.0],   # north bank up to the ruins
]
## Wooden crossings: [x1, y1, h1, x2, y2, h2, width in metres].
const BRIDGES:=[
	[710,176,2.4,790,118,1.0,1.7],    # log over the waterfall head
	[948,288,1.0,876,350,0.0,2.0],    # stair bridge
	[986,642,0.0,1092,642,0.0,2.0],   # south bridge
]
## Dirt trails: lists of picture points.
const TRAILS:=[
	[[290,790],[326,706],[396,640],[432,552]],
	[[190,190],[252,262],[330,334],[392,408],[388,458]],
	[[432,552],[520,584],[640,612],[742,552],[786,474],[850,430],[920,392],[948,350]],
	[[786,474],[806,566],[866,654],[950,690],[986,642]],
	[[1092,642],[1160,616],[1252,548],[1296,470],[1262,456]],
	[[1196,364],[1180,300],[1140,250],[1110,205]],
	[[1010,378],[1000,450]],
	[[642,508],[640,612]],
]
const CAMP:=[300,760]                  # the fire; the way out is the tent beside it
const ENTRANCE:=[330,718]
const WAY_OUT:=[238,708]
const CAVE:=[190,170]                  # the way deeper (nothing there yet)
## Goblins: each spot is [x, y] in picture pixels; the ruins hold a pair.
const GOBLIN_SPOTS:=[
	[[232,252]],
	[[418,334]],
	[[622,322]],
	[[862,470]],
	[[708,724]],
	[[1304,522]],
	[[1236,190],[1278,210]],
]

var _heights:PackedFloat32Array
var _nx:int
var _nz:int
var _x0:float
var _z0:float
var _flames:Array[OmniLight3D]
var _bark:ShaderMaterial
var _leaves:ShaderMaterial
var _stone:ShaderMaterial

static func spot(x:float,y:float,height:float=0.0)->Vector3:
	return Vector3((x-CENTRE.x)/PPM,height,(y-CENTRE.y)/PPM)

static func goblin_count()->int:
	var total:=0
	for place in GOBLIN_SPOTS:total+=(place as Array).size()
	return total

func _ready()->void:
	name="ForestLevel"
	_bark=ShaderMaterial.new();_bark.shader=BARK
	_leaves=ShaderMaterial.new();_leaves.shader=LEAVES
	_stone=ShaderMaterial.new();_stone.shader=STONE
	_build_heights()
	_build_ground()
	_build_water()
	_build_bridges()
	_build_trees()
	_build_props()
	_build_bounds()

## Ground height at a world position (metres).
func height_at(x:float,z:float)->float:
	var fx:float=(x-_x0)/CELL
	var fz:float=(z-_z0)/CELL
	var ix:int=clampi(int(floor(fx)),0,_nx-2)
	var iz:int=clampi(int(floor(fz)),0,_nz-2)
	var tx:float=clampf(fx-ix,0.0,1.0)
	var tz:float=clampf(fz-iz,0.0,1.0)
	var a:float=lerpf(_heights[iz*_nx+ix],_heights[iz*_nx+ix+1],tx)
	var b:float=lerpf(_heights[(iz+1)*_nx+ix],_heights[(iz+1)*_nx+ix+1],tx)
	return lerpf(a,b,tz)

func ground_spot(x:float,y:float,lift:float=0.1)->Vector3:
	var at:=spot(x,y)
	at.y=height_at(at.x,at.z)+lift
	return at

# ---------------------------------------------------------------- height map

static func _inside(point:Vector2,outline:Array)->bool:
	var inside:=false
	var j:int=outline.size()-1
	for i in outline.size():
		var a:Array=outline[i]
		var b:Array=outline[j]
		if (float(a[1])>point.y)!=(float(b[1])>point.y) and point.x<(float(b[0])-float(a[0]))*(point.y-float(a[1]))/(float(b[1])-float(a[1]))+float(a[0]):
			inside=not inside
		j=i
	return inside

static func _segment_distance(p:Vector2,a:Vector2,b:Vector2)->Array:
	var ab:=b-a
	var t:float=clampf((p-a).dot(ab)/maxf(ab.length_squared(),0.0001),0.0,1.0)
	return [p.distance_to(a+ab*t),t]

func _build_heights()->void:
	_x0=-(SIZE.x*0.5)/PPM-MARGIN
	_z0=-(SIZE.y*0.5)/PPM-MARGIN
	_nx=int(ceil((SIZE.x/PPM+MARGIN*2.0)/CELL))+1
	_nz=int(ceil((SIZE.y/PPM+MARGIN*2.0)/CELL))+1
	_heights=PackedFloat32Array()
	_heights.resize(_nx*_nz)
	for iz in _nz:
		for ix in _nx:
			var px:Vector2=Vector2((_x0+ix*CELL)*PPM+CENTRE.x,(_z0+iz*CELL)*PPM+CENTRE.y)
			var h:float=0.0
			for level in LEVELS:
				if _inside(px,level[1]):h=float(level[0])
			# River valley.
			var near:float=INF
			var width:float=2.0
			for i in RIVER.size()-1:
				var a:Array=RIVER[i]
				var b:Array=RIVER[i+1]
				var found:Array=_segment_distance(px,Vector2(a[0],a[1]),Vector2(b[0],b[1]))
				var d:float=float(found[0])/PPM
				if d<near:
					near=d
					width=lerpf(float(a[2]),float(b[2]),float(found[1]))
			var pool:float=pow((px.x-POOL[0])/POOL[2],2.0)+pow((px.y-POOL[1])/POOL[3],2.0)
			if near<width or pool<1.0:h=RIVER_BED
			_heights[iz*_nx+ix]=h
	# Soften cliff edges into steep faces (about 1.5 m wide), then lay the stairs.
	for pass_number in 2:
		var soft:=_heights.duplicate()
		for iz in range(1,_nz-1):
			for ix in range(1,_nx-1):
				var total:float=0.0
				for dz in range(-1,2):
					for dx in range(-1,2):
						total+=_heights[(iz+dz)*_nx+ix+dx]*(2.0 if dx==0 and dz==0 else 1.0)
				soft[iz*_nx+ix]=total/10.0
		_heights=soft
	for ramp in RAMPS:
		_lay_ramp(ramp)
	for bridge in BRIDGES:
		_flatten_bridge_ends(bridge)

func _lay_ramp(ramp:Array)->void:
	var a:=Vector2(ramp[0],ramp[1])
	var b:=Vector2(ramp[2],ramp[3])
	var half:float=float(ramp[4])*0.5
	for iz in _nz:
		for ix in _nx:
			var px:Vector2=Vector2((_x0+ix*CELL)*PPM+CENTRE.x,(_z0+iz*CELL)*PPM+CENTRE.y)
			var found:Array=_segment_distance(px,a,b)
			if float(found[0])<=half:
				var along:float=float(found[1])
				var edge:float=smoothstep(half,half*0.7,float(found[0]))
				var target:float=lerpf(float(ramp[5]),float(ramp[6]),along)
				_heights[iz*_nx+ix]=lerpf(_heights[iz*_nx+ix],target,edge)

func _flatten_bridge_ends(bridge:Array)->void:
	# The ground under each end of a crossing meets the deck.
	for end in 2:
		var at:Vector2=Vector2(bridge[0],bridge[1]) if end==0 else Vector2(bridge[3],bridge[4])
		var level:float=float(bridge[2]) if end==0 else float(bridge[5])
		for iz in _nz:
			for ix in _nx:
				var px:Vector2=Vector2((_x0+ix*CELL)*PPM+CENTRE.x,(_z0+iz*CELL)*PPM+CENTRE.y)
				var d:float=px.distance_to(at)/PPM
				if d<2.6:
					var keep:float=smoothstep(1.4,2.6,d)
					_heights[iz*_nx+ix]=lerpf(level,_heights[iz*_nx+ix],keep)

func _trail_amount(px:Vector2)->float:
	var best:float=0.0
	for trail in TRAILS:
		for i in (trail as Array).size()-1:
			var a:Array=trail[i]
			var b:Array=trail[i+1]
			var d:float=float(_segment_distance(px,Vector2(a[0],a[1]),Vector2(b[0],b[1]))[0])/PPM
			best=maxf(best,1.0-smoothstep(1.2,2.6,d))
	var camp:float=Vector2(px.x-CAMP[0],px.y-CAMP[1]).length()/PPM
	best=maxf(best,1.0-smoothstep(3.0,6.5,camp))
	return best

# --------------------------------------------------------------------- ground

func _build_ground()->void:
	var tool:=SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var colours:Array[Color]=[]
	colours.resize(_nx*_nz)
	for iz in _nz:
		for ix in _nx:
			var h:float=_heights[iz*_nx+ix]
			var left:float=_heights[iz*_nx+maxi(ix-1,0)]
			var right:float=_heights[iz*_nx+mini(ix+1,_nx-1)]
			var up:float=_heights[maxi(iz-1,0)*_nx+ix]
			var down:float=_heights[mini(iz+1,_nz-1)*_nx+ix]
			var slope:float=clampf(Vector2(right-left,down-up).length()/(2.0*CELL)/1.2,0.0,1.0)
			var px:Vector2=Vector2((_x0+ix*CELL)*PPM+CENTRE.x,(_z0+iz*CELL)*PPM+CENTRE.y)
			var wet:float=clampf(0.62+0.3*clampf(-h/1.7,0.0,1.0),0.0,1.0)
			colours[iz*_nx+ix]=Color(wet,slope,clampf((h+1.7)/5.0,0.0,1.0),_trail_amount(px)*(1.0-slope))
	for iz in _nz-1:
		for ix in _nx-1:
			var corners:=[Vector2i(ix,iz),Vector2i(ix+1,iz),Vector2i(ix,iz+1),Vector2i(ix+1,iz+1)]
			for order in [[0,1,2],[1,3,2]]:
				for k in order:
					var c:Vector2i=corners[k]
					var h:float=_heights[c.y*_nx+c.x]
					tool.set_color(colours[c.y*_nx+c.x])
					tool.set_uv(Vector2(c.x,c.y))
					tool.add_vertex(Vector3(_x0+c.x*CELL,h,_z0+c.y*CELL))
	tool.generate_normals()
	var mesh:=tool.commit()
	var material:=ShaderMaterial.new()
	material.shader=GROUND
	var shown:=MeshInstance3D.new()
	shown.name="ForestGround"
	shown.mesh=mesh
	shown.material_override=material
	add_child(shown)
	var body:=StaticBody3D.new()
	body.name="ForestGroundBody"
	body.collision_layer=1
	var shape:=CollisionShape3D.new()
	shape.shape=mesh.create_trimesh_shape()
	body.add_child(shape)
	add_child(body)

func _build_water()->void:
	var water:=StandardMaterial3D.new()
	water.albedo_color=Color(0.07,0.27,0.33,0.78)
	water.roughness=0.08
	water.metallic=0.1
	water.cull_mode=BaseMaterial3D.CULL_DISABLED
	water.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
	var tool:=SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in RIVER.size()-1:
		var a:Array=RIVER[i]
		var b:Array=RIVER[i+1]
		var pa:=spot(a[0],a[1],WATER_TOP)
		var pb:=spot(b[0],b[1],WATER_TOP)
		var along:Vector3=(pb-pa).normalized()
		var side:Vector3=Vector3(-along.z,0.0,along.x)
		var wa:float=float(a[2])+0.5
		var wb:float=float(b[2])+0.5
		for v in [pa+side*wa,pb+side*wb,pa-side*wa,pb+side*wb,pb-side*wb,pa-side*wa]:
			tool.set_normal(Vector3.UP)
			tool.add_vertex(v)
	var surface:=MeshInstance3D.new()
	surface.name="ForestRiver"
	surface.mesh=tool.commit()
	surface.material_override=water
	surface.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(surface)
	var pool:=MeshInstance3D.new()
	pool.name="ForestPool"
	var disc:=CylinderMesh.new()
	disc.top_radius=1.0
	disc.bottom_radius=1.0
	disc.height=0.02
	pool.mesh=disc
	pool.material_override=water
	pool.position=spot(POOL[0],POOL[1],WATER_TOP)
	pool.scale=Vector3(float(POOL[2])/PPM,1.0,float(POOL[3])/PPM)
	add_child(pool)
	# Waterfalls where the river steps down.
	var foam:=StandardMaterial3D.new()
	foam.albedo_color=Color(0.85,0.95,1.0,0.7)
	foam.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
	foam.emission_enabled=true
	foam.emission=Color(0.5,0.65,0.7)
	for fall in [[724,52,2.6],[836,276,2.8],[1010,596,3.4],[1070,732,3.8]]:
		var sheet:=MeshInstance3D.new()
		var quad:=BoxMesh.new()
		quad.size=Vector3(float(fall[2]),1.5,0.12)
		sheet.mesh=quad
		sheet.material_override=foam
		var base:=spot(fall[0],fall[1],WATER_TOP+0.55)
		sheet.position=base
		sheet.look_at_from_position(base,base+Vector3(0.0,0.0,1.0),Vector3.UP)
		sheet.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(sheet)

func _build_bridges()->void:
	var wood:=StandardMaterial3D.new()
	wood.albedo_color=Color(0.33,0.21,0.11)
	wood.roughness=0.95
	for bridge in BRIDGES:
		var a:=spot(bridge[0],bridge[1],float(bridge[2]))
		var b:=spot(bridge[3],bridge[4],float(bridge[5]))
		var middle:=(a+b)*0.5
		var length:float=a.distance_to(b)
		var deck:=StaticBody3D.new()
		deck.name="ForestBridge"
		deck.collision_layer=1
		var box:=BoxMesh.new()
		box.size=Vector3(float(bridge[6]),0.18,length)
		var look:=MeshInstance3D.new()
		look.mesh=box
		look.material_override=wood
		deck.add_child(look)
		var shape:=CollisionShape3D.new()
		var solid:=BoxShape3D.new()
		solid.size=box.size
		shape.shape=solid
		deck.add_child(shape)
		deck.position=middle-Vector3(0.0,0.09,0.0)
		deck.look_at_from_position(deck.position,deck.position+(b-a),Vector3.UP)
		add_child(deck)
		for side in [-1.0,1.0]:
			var rail:=MeshInstance3D.new()
			var bar:=BoxMesh.new()
			bar.size=Vector3(0.1,0.1,length)
			rail.mesh=bar
			rail.material_override=wood
			rail.position=Vector3(side*float(bridge[6])*0.5,0.8,0.0)
			deck.add_child(rail)

# ------------------------------------------------------------------ scenery

func _near_open_ground(point:Vector2,margin_m:float)->bool:
	# Trees stay off the trails, camp, stairs, bridges and water.
	if _trail_amount(point)>0.2:return true
	for ramp in RAMPS:
		var d:float=float(_segment_distance(point,Vector2(ramp[0],ramp[1]),Vector2(ramp[2],ramp[3]))[0])/PPM
		if d<float(ramp[4])/PPM*0.5+margin_m:return true
	for bridge in BRIDGES:
		var d2:float=float(_segment_distance(point,Vector2(bridge[0],bridge[1]),Vector2(bridge[3],bridge[4]))[0])/PPM
		if d2<margin_m+2.0:return true
	for at in [CAVE,WAY_OUT,ENTRANCE]:
		if point.distance_to(Vector2(at[0],at[1]))/PPM<5.0:return true
	for place in GOBLIN_SPOTS:
		for g in place:
			if point.distance_to(Vector2(g[0],g[1]))/PPM<3.0:return true
	if point.distance_to(Vector2(1240,190))/PPM<4.5:return true
	return false

func _build_trees()->void:
	var rng:=RandomNumberGenerator.new()
	rng.seed=20261211
	var meshes:Array[ArrayMesh]=[FOLIAGE.broadleaf(_bark,_leaves,0),FOLIAGE.broadleaf(_bark,_leaves,1),FOLIAGE.broadleaf(_bark,_leaves,2)]
	var weights:=[0.62,0.26,0.12]
	var made:int=0
	var attempts:int=0
	while made<150 and attempts<4000:
		attempts+=1
		var px:=Vector2(rng.randf_range(-40.0,SIZE.x+40.0),rng.randf_range(-40.0,SIZE.y+40.0))
		# Thick woods round the rim, scattered stands inside.
		var rim:float=minf(minf(px.x,SIZE.x-px.x),minf(px.y,SIZE.y-px.y))
		if rim>150.0 and rng.randf()>0.16:continue
		if _near_open_ground(px,1.6):continue
		var world:=spot(px.x,px.y)
		var ground:float=height_at(world.x,world.z)
		if ground<-0.3 or _steep_at(world.x,world.z):continue
		var pick:int=0
		var roll:float=rng.randf()
		if roll>weights[0]:pick=1 if roll<weights[0]+weights[1] else 2
		var tree:=MeshInstance3D.new()
		tree.mesh=meshes[pick]
		tree.position=Vector3(world.x,ground-0.05,world.z)
		tree.rotation.y=rng.randf()*TAU
		var scale:float=rng.randf_range(0.95,1.45)
		tree.scale=Vector3(scale,scale*rng.randf_range(0.95,1.15),scale)
		add_child(tree)
		var trunk:=StaticBody3D.new()
		trunk.collision_layer=4
		trunk.position=tree.position
		var cylinder:=CylinderShape3D.new()
		cylinder.radius=0.42*scale
		cylinder.height=4.0
		var shape:=CollisionShape3D.new()
		shape.shape=cylinder
		shape.position.y=2.0
		trunk.add_child(shape)
		add_child(trunk)
		made+=1

func _steep_at(x:float,z:float)->bool:
	var here:float=height_at(x,z)
	for d in [Vector2(1.2,0),Vector2(-1.2,0),Vector2(0,1.2),Vector2(0,-1.2)]:
		if absf(height_at(x+d.x,z+d.y)-here)>0.7:return true
	return false

func _rock(world:Vector3,size:float,rng:RandomNumberGenerator)->void:
	var sphere:=SphereMesh.new()
	sphere.radius=1.0
	sphere.height=1.5
	sphere.radial_segments=9
	sphere.rings=5
	var stone:=MeshInstance3D.new()
	stone.mesh=sphere
	stone.material_override=_stone
	stone.position=world+Vector3(0.0,size*0.3,0.0)
	stone.scale=Vector3(size*rng.randf_range(0.9,1.4),size*rng.randf_range(0.6,0.9),size*rng.randf_range(0.9,1.3))
	stone.rotation.y=rng.randf()*TAU
	add_child(stone)
	var body:=StaticBody3D.new()
	body.collision_layer=4
	body.position=world
	var shape:=CollisionShape3D.new()
	var ball:=SphereShape3D.new()
	ball.radius=size*0.9
	shape.shape=ball
	shape.position.y=size*0.3
	body.add_child(shape)
	add_child(body)

func _pillar(world:Vector3,height:float,tilt:float)->void:
	var block:=BoxMesh.new()
	block.size=Vector3(0.9,height,0.9)
	var stone:=MeshInstance3D.new()
	stone.mesh=block
	stone.material_override=_stone
	stone.position=world+Vector3(0.0,height*0.5,0.0)
	stone.rotation=Vector3(tilt*0.2,tilt*3.0,tilt*0.15)
	add_child(stone)
	var body:=StaticBody3D.new()
	body.collision_layer=4
	body.position=stone.position
	var shape:=CollisionShape3D.new()
	var solid:=BoxShape3D.new()
	solid.size=block.size
	shape.shape=solid
	body.add_child(shape)
	add_child(body)

func _flame_light(at:Vector3,energy:float,reach:float)->void:
	var light:=OmniLight3D.new()
	light.position=at
	light.light_color=Color(1.0,0.58,0.22)
	light.light_energy=energy
	light.omni_range=reach
	add_child(light)
	_flames.append(light)

func _build_props()->void:
	var rng:=RandomNumberGenerator.new()
	rng.seed=1211
	# Boulders and rock piles on the open ground.
	for at in [[395,262,1.1],[330,246,0.9],[1002,172,0.8],[1250,300,0.9],[1328,308,0.8],[590,470,1.3],[640,505,0.7],
			[1308,600,0.9],[880,660,1.0],[720,820,1.5],[790,792,1.1],[1196,880,1.7],[1250,840,1.2],[470,200,0.8],
			[1124,128,0.9],[560,708,0.9],[286,430,0.9],[270,560,0.8],[1380,642,0.9],[1100,440,0.7]]:
		var world:=spot(at[0],at[1])
		world.y=height_at(world.x,world.z)
		if world.y<-0.3:continue
		_rock(world,float(at[2]),rng)
	# Ruins on the north-east plateau.
	for at in [[1150,100,2.6],[1190,76,3.4],[1345,134,3.0],[1368,214,2.2],[1352,262,1.4],[1186,262,1.8],[1126,200,1.2]]:
		var world:=spot(at[0],at[1])
		world.y=height_at(world.x,world.z)
		_pillar(world,float(at[2]),rng.randf_range(-0.12,0.12))
	var lintel:=BoxMesh.new()
	lintel.size=Vector3(4.4,0.8,1.0)
	var arch_top:=MeshInstance3D.new()
	arch_top.mesh=lintel
	arch_top.material_override=_stone
	var arch_at:=spot(1272,72)
	arch_top.position=Vector3(arch_at.x,height_at(arch_at.x,arch_at.z)+4.0,arch_at.z)
	add_child(arch_top)
	for dx in [-1.8,1.8]:
		_pillar(Vector3(arch_at.x+dx,height_at(arch_at.x,arch_at.z),arch_at.z),3.7,0.0)
	var circle:=CylinderMesh.new()
	circle.top_radius=2.6
	circle.bottom_radius=2.6
	circle.height=0.12
	var plate:=MeshInstance3D.new()
	plate.mesh=circle
	plate.material_override=_stone
	var plate_at:=spot(1240,190)
	plate.position=Vector3(plate_at.x,height_at(plate_at.x,plate_at.z)+0.05,plate_at.z)
	add_child(plate)
	# Camp ruins by the fire.
	for at in [[150,620,3.4],[196,584,2.6],[236,790,1.6],[364,812,2.0],[400,820,1.3],[250,850,1.1]]:
		var world:=spot(at[0],at[1])
		world.y=height_at(world.x,world.z)
		_pillar(world,float(at[2]),rng.randf_range(-0.1,0.1))
	var fire:=CAMPFIRE.new()
	fire.name="ForestCampfire"
	var fire_at:=spot(CAMP[0],CAMP[1])
	fire.position=Vector3(fire_at.x,height_at(fire_at.x,fire_at.z),fire_at.z)
	add_child(fire)
	var cloth:=StandardMaterial3D.new()
	cloth.albedo_color=Color(0.45,0.34,0.2)
	cloth.roughness=1.0
	var tent:=MeshInstance3D.new()
	var cone:=CylinderMesh.new()
	cone.top_radius=0.05
	cone.bottom_radius=1.8
	cone.height=2.3
	cone.radial_segments=4
	tent.mesh=cone
	tent.material_override=cloth
	var tent_at:=spot(WAY_OUT[0]-36,WAY_OUT[1]-18)
	tent.position=Vector3(tent_at.x,height_at(tent_at.x,tent_at.z)+1.15,tent_at.z)
	tent.rotation.y=0.6
	add_child(tent)
	# The cave: a rock mouth with a torch either side.
	var cave_at:=spot(CAVE[0],CAVE[1])
	cave_at.y=height_at(cave_at.x,cave_at.z)
	var dark:=StandardMaterial3D.new()
	dark.albedo_color=Color(0.01,0.01,0.012)
	var mouth:=MeshInstance3D.new()
	var hole:=BoxMesh.new()
	hole.size=Vector3(2.4,2.6,0.3)
	mouth.mesh=hole
	mouth.material_override=dark
	mouth.position=cave_at+Vector3(0.0,1.3,-1.6)
	add_child(mouth)
	for dx in [-2.0,2.0]:
		_rock(cave_at+Vector3(dx,0.0,-1.6),1.5,rng)
	_rock(cave_at+Vector3(0.0,2.0,-1.9),1.6,rng)
	_flame_light(cave_at+Vector3(-1.6,1.6,0.2),1.6,7.0)
	# A torch-lit way out beside the tent.
	var out_at:=spot(WAY_OUT[0],WAY_OUT[1])
	out_at.y=height_at(out_at.x,out_at.z)
	var post:=MeshInstance3D.new()
	var stick:=CylinderMesh.new()
	stick.top_radius=0.07
	stick.bottom_radius=0.09
	stick.height=1.6
	post.mesh=stick
	post.material_override=cloth
	post.position=out_at+Vector3(0.0,0.8,0.0)
	add_child(post)
	_flame_light(out_at+Vector3(0.0,1.8,0.0),1.2,6.0)

func _build_bounds()->void:
	# An invisible wall all the way round, where the dense woods end.
	var body:=StaticBody3D.new()
	body.name="ForestBounds"
	body.collision_layer=1|4
	var half:=Vector2(SIZE.x*0.5/PPM+MARGIN-1.0,SIZE.y*0.5/PPM+MARGIN-1.0)
	for wall in [[Vector3(0,3,-half.y),Vector3(half.x*2.0,8,1)],[Vector3(0,3,half.y),Vector3(half.x*2.0,8,1)],
			[Vector3(-half.x,3,0),Vector3(1,8,half.y*2.0)],[Vector3(half.x,3,0),Vector3(1,8,half.y*2.0)]]:
		var shape:=CollisionShape3D.new()
		var box:=BoxShape3D.new()
		box.size=wall[1]
		shape.shape=box
		shape.position=wall[0]
		body.add_child(shape)
	add_child(body)
