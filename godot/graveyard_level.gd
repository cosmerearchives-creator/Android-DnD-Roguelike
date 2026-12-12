extends Node3D
## The Graveyard, level 1: Restless Grounds. Traced from the concept picture, in the
## picture's pixels (1536 x 1024), so a spot on the picture can be edited here.
## A walled ring with a gate in the south, a plaza and statue in the middle, a stream
## with a stone bridge, a chapel, two mausoleums, a cave, open graves and tombstones.
## Height is terrain only (raised terraces and low ground); it has no combat effect.
const PPM:=13.0                        # picture pixels per metre
const CENTRE:=Vector2(768,512)
const SIZE:=Vector2(1536,1024)
const CELL:=0.5                        # metres per height-map cell
const MARGIN:=4.0                      # metres of ground past the picture edge
const RIVER_BED:=-1.5
const WATER_TOP:=-0.7
const FOLIAGE:=preload("res://procedural_expedition_foliage.gd")
const GROUND:=preload("res://graveyard_ground.gdshader")
const STONE:=preload("res://procedural_expedition_stone.gdshader")
const BARK:=preload("res://procedural_expedition_bark.gdshader")
const LEAVES:=preload("res://procedural_expedition_leaves.gdshader")

## Raised ground: [height in metres, outline]. Later entries win.
const LEVELS:=[
	[0.9,[[30,90],[300,90],[300,330],[250,370],[40,370]]],            # chapel terrace
	[1.4,[[1030,40],[1200,40],[1200,225],[1030,232]]],                # north-east mausoleum
	[1.2,[[1290,100],[1510,100],[1510,300],[1300,300]]],              # cave terrace
	[0.8,[[1330,430],[1490,430],[1490,600],[1330,600]]],              # domed mausoleum
]
## The stream centre line [x, y, half width in metres], flowing south to the wall.
const RIVER:=[[875,-60,1.2],[875,120,1.3],[884,190,1.4],[930,250,1.5],[990,300,1.6],[1040,360,1.6],
	[1050,430,1.6],[1042,520,1.6],[1040,600,1.6],[1015,700,1.6],[992,780,1.5],[982,850,1.5],[978,960,1.5]]
## Stairs and ramps: [x1, y1, x2, y2, width in pixels, height at 1, height at 2].
const RAMPS:=[
	[258,402,214,350,56,0.0,0.9],      # up to the chapel
	[1105,270,1105,222,70,0.0,1.4],    # up to the north-east mausoleum
	[1285,272,1340,236,60,0.0,1.2],    # up to the cave
	[1316,540,1362,540,60,0.0,0.8],    # up to the domed mausoleum
]
## Stone crossings: [x1, y1, h1, x2, y2, h2, width in metres].
const BRIDGES:=[
	[990,414,0.0,1108,404,0.0,2.4],    # the arched bridge by the plaza
	[985,652,0.0,1098,652,0.0,2.4],    # the south bridge
]
## Cobbled paths: lists of picture points.
const TRAILS:=[
	[[745,880],[745,780],[748,650],[745,545]],
	[[650,440],[560,405],[470,352],[380,342],[318,372],[262,402]],
	[[745,335],[740,280],[700,235],[610,200],[545,170],[522,120],[522,86]],
	[[842,440],[940,424],[1030,412],[1108,404],[1180,330],[1250,298],[1285,272]],
	[[1108,404],[1118,330],[1105,270]],
	[[652,520],[575,598],[480,640],[380,654],[300,690],[250,745]],
	[[842,540],[935,610],[985,652],[1098,652],[1200,646],[1290,606],[1316,545]],
	[[745,880],[690,830],[640,780]],
]
## The plaza round the statue.
const PLAZA:=[745,440,95]              # centre x, y and radius in pixels
const ENTRANCE:=[745,845]
const WAY_OUT:=[745,915]               # through the gate
const CAVE:=[1400,196]                 # the way deeper
## Inside the walls: where tombstones stand and the archers may be placed.
const AREA:=[[70,150],[300,105],[520,95],[900,70],[1300,90],[1460,180],[1470,640],[1395,810],[1150,920],[850,925],[640,925],[330,895],[135,800],[55,650]]
## Perimeter wall (picture points); the gate is the gap in the south.
const WALLS:=[
	[[30,640],[45,730],[110,815],[225,880],[360,925],[500,950],[655,945]],
	[[835,945],[990,962],[1150,946],[1290,900],[1410,830],[1480,740],[1492,630]],
	[[30,640],[34,560],[38,470],[52,400]],
	[[1492,630],[1488,540],[1484,450],[1476,380]],
	[[280,165],[440,172]],
	[[952,240],[1000,292]],
	[[1262,330],[1440,360]],
]
const GATE_PILLARS:=[[690,862],[800,862]]
const LANTERNS:=[[690,850],[800,850],[310,425],[215,700],[432,152],[1080,252],[1352,404],[1425,790],[935,420],[620,515]]
const STATUE:=[745,440]
const CHAPEL:=[160,236]
const MAUSOLEUM:=[1110,128]
const DOME:=[1412,512]
const DEAD_TREES:=[[440,372,1.5],[650,640,1.6],[1135,770,1.5],[335,505,1.1],[1235,360,1.0]]
const GRAVES:=[[610,655],[930,585],[1330,775],[392,792]]
const COUNT_TOMBSTONES:=78

var _heights:PackedFloat32Array
var _nx:int
var _nz:int
var _x0:float
var _z0:float
var _bark:ShaderMaterial
var _leaves:ShaderMaterial
var _stone:ShaderMaterial
var _slab:StandardMaterial3D
var _roof:StandardMaterial3D
var _iron:StandardMaterial3D
var _wood:StandardMaterial3D
var _lamp:StandardMaterial3D

static func spot(x:float,y:float,height:float=0.0)->Vector3:
	return Vector3((x-CENTRE.x)/PPM,height,(y-CENTRE.y)/PPM)

func _ready()->void:
	name="GraveyardLevel"
	_bark=ShaderMaterial.new();_bark.shader=BARK
	_leaves=ShaderMaterial.new();_leaves.shader=LEAVES
	_stone=ShaderMaterial.new();_stone.shader=STONE
	_slab=StandardMaterial3D.new();_slab.albedo_color=Color(0.3,0.31,0.3);_slab.roughness=0.95
	_roof=StandardMaterial3D.new();_roof.albedo_color=Color(0.13,0.14,0.16);_roof.roughness=0.9
	_iron=StandardMaterial3D.new();_iron.albedo_color=Color(0.05,0.05,0.06);_iron.roughness=0.6;_iron.metallic=0.4
	_wood=StandardMaterial3D.new();_wood.albedo_color=Color(0.16,0.12,0.09);_wood.roughness=1.0
	_lamp=StandardMaterial3D.new();_lamp.albedo_color=Color(1.0,0.7,0.3);_lamp.emission_enabled=true;_lamp.emission=Color(1.0,0.6,0.2);_lamp.emission_energy_multiplier=2.0
	_build_heights()
	_build_ground()
	_build_water()
	_build_bridges()
	_build_walls()
	_build_trees()
	_build_props()
	_build_tombstones()
	_build_bounds()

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

## Where this visit's archers stand: open dry ground inside the walls, well away from
## the gate, from the statue's plaza, and from each other.
func random_archer_spots(rng:RandomNumberGenerator,count:int)->Array:
	var out:Array=[]
	var attempts:=0
	while out.size()<count and attempts<4000:
		attempts+=1
		var px:=Vector2(rng.randf_range(60.0,1480.0),rng.randf_range(90.0,930.0))
		if not _inside(px,AREA):continue
		if px.distance_to(Vector2(ENTRANCE[0],ENTRANCE[1]))/PPM<24.0:continue
		if px.distance_to(Vector2(PLAZA[0],PLAZA[1]))/PPM<float(PLAZA[2])/PPM+2.0:continue
		var world:=spot(px.x,px.y)
		if height_at(world.x,world.z)<-0.3 or _steep_at(world.x,world.z):continue
		if _near_structure(px,2.5):continue
		var apart:=true
		for other in out:
			if px.distance_to(Vector2(other[0],other[1]))/PPM<14.0:apart=false;break
		if apart:out.append([px.x,px.y])
	return out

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
			var near:float=INF
			var width:float=1.5
			for i in RIVER.size()-1:
				var a:Array=RIVER[i]
				var b:Array=RIVER[i+1]
				var found:Array=_segment_distance(px,Vector2(a[0],a[1]),Vector2(b[0],b[1]))
				var d:float=float(found[0])/PPM
				if d<near:
					near=d
					width=lerpf(float(a[2]),float(b[2]),float(found[1]))
			if near<width:h=RIVER_BED
			_heights[iz*_nx+ix]=h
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
				var edge:float=smoothstep(half,half*0.7,float(found[0]))
				var target:float=lerpf(float(ramp[5]),float(ramp[6]),float(found[1]))
				_heights[iz*_nx+ix]=lerpf(_heights[iz*_nx+ix],target,edge)

func _flatten_bridge_ends(bridge:Array)->void:
	for end in 2:
		var at:Vector2=Vector2(bridge[0],bridge[1]) if end==0 else Vector2(bridge[3],bridge[4])
		var level:float=float(bridge[2]) if end==0 else float(bridge[5])
		for iz in _nz:
			for ix in _nx:
				var px:Vector2=Vector2((_x0+ix*CELL)*PPM+CENTRE.x,(_z0+iz*CELL)*PPM+CENTRE.y)
				var d:float=px.distance_to(at)/PPM
				if d<2.6:
					_heights[iz*_nx+ix]=lerpf(level,_heights[iz*_nx+ix],smoothstep(1.4,2.6,d))

func _trail_amount(px:Vector2)->float:
	var best:float=0.0
	for trail in TRAILS:
		for i in (trail as Array).size()-1:
			var a:Array=trail[i]
			var b:Array=trail[i+1]
			var d:float=float(_segment_distance(px,Vector2(a[0],a[1]),Vector2(b[0],b[1]))[0])/PPM
			best=maxf(best,1.0-smoothstep(1.0,1.9,d))
	var plaza:float=Vector2(px.x-PLAZA[0],px.y-PLAZA[1]).length()/PPM
	best=maxf(best,1.0-smoothstep(float(PLAZA[2])/PPM-0.6,float(PLAZA[2])/PPM+0.4,plaza))
	var gate:float=Vector2(px.x-745.0,px.y-905.0).length()/PPM
	best=maxf(best,1.0-smoothstep(3.0,5.0,gate))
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
			var wet:float=clampf(0.55+0.3*clampf(-h/1.5,0.0,1.0),0.0,1.0)
			colours[iz*_nx+ix]=Color(wet,slope,clampf((h+1.5)/4.0,0.0,1.0),_trail_amount(px)*(1.0-slope))
	for iz in _nz-1:
		for ix in _nx-1:
			var corners:=[Vector2i(ix,iz),Vector2i(ix+1,iz),Vector2i(ix,iz+1),Vector2i(ix+1,iz+1)]
			for order in [[0,1,2],[1,3,2]]:
				for k in order:
					var c:Vector2i=corners[k]
					tool.set_color(colours[c.y*_nx+c.x])
					tool.set_uv(Vector2(c.x,c.y))
					tool.add_vertex(Vector3(_x0+c.x*CELL,_heights[c.y*_nx+c.x],_z0+c.y*CELL))
	tool.generate_normals()
	var mesh:=tool.commit()
	var material:=ShaderMaterial.new()
	material.shader=GROUND
	var shown:=MeshInstance3D.new()
	shown.name="GraveyardGround"
	shown.mesh=mesh
	shown.material_override=material
	add_child(shown)
	var body:=StaticBody3D.new()
	body.name="GraveyardGroundBody"
	body.collision_layer=1
	var shape:=CollisionShape3D.new()
	shape.shape=mesh.create_trimesh_shape()
	body.add_child(shape)
	add_child(body)

func _build_water()->void:
	var water:=StandardMaterial3D.new()
	water.albedo_color=Color(0.05,0.17,0.21,0.8)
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
	surface.name="GraveyardStream"
	surface.mesh=tool.commit()
	surface.material_override=water
	surface.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(surface)
	var foam:=StandardMaterial3D.new()
	foam.albedo_color=Color(0.8,0.92,0.95,0.65)
	foam.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
	foam.emission_enabled=true
	foam.emission=Color(0.4,0.5,0.55)
	for fall in [[878,170,2.4],[1048,478,2.6],[1006,720,2.6]]:
		var sheet:=MeshInstance3D.new()
		var quad:=BoxMesh.new()
		quad.size=Vector3(float(fall[2]),1.1,0.1)
		sheet.mesh=quad
		sheet.material_override=foam
		var base:=spot(fall[0],fall[1],WATER_TOP+0.4)
		sheet.position=base
		sheet.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(sheet)

func _build_bridges()->void:
	for bridge in BRIDGES:
		var a:=spot(bridge[0],bridge[1],float(bridge[2]))
		var b:=spot(bridge[3],bridge[4],float(bridge[5]))
		var length:float=a.distance_to(b)
		var deck:=StaticBody3D.new()
		deck.name="GraveyardBridge"
		deck.collision_layer=1
		var box:=BoxMesh.new()
		box.size=Vector3(float(bridge[6]),0.3,length)
		var look:=MeshInstance3D.new()
		look.mesh=box
		look.material_override=_stone
		deck.add_child(look)
		var shape:=CollisionShape3D.new()
		var solid:=BoxShape3D.new()
		solid.size=box.size
		shape.shape=solid
		deck.add_child(shape)
		deck.position=(a+b)*0.5-Vector3(0.0,0.15,0.0)
		deck.look_at_from_position(deck.position,deck.position+(b-a),Vector3.UP)
		add_child(deck)
		for side in [-1.0,1.0]:
			var parapet:=MeshInstance3D.new()
			var bar:=BoxMesh.new()
			bar.size=Vector3(0.35,0.7,length)
			parapet.mesh=bar
			parapet.material_override=_stone
			parapet.position=Vector3(side*float(bridge[6])*0.5,0.5,0.0)
			deck.add_child(parapet)

# ------------------------------------------------------------------ scenery

func _wall_piece(a:Vector2,b:Vector2,tall:float,thick:float,material:Material)->void:
	var wa:=spot(a.x,a.y)
	var wb:=spot(b.x,b.y)
	wa.y=height_at(wa.x,wa.z)
	wb.y=height_at(wb.x,wb.z)
	var length:float=Vector2(wb.x-wa.x,wb.z-wa.z).length()
	if length<0.05:return
	var piece:=StaticBody3D.new()
	piece.collision_layer=4
	var box:=BoxMesh.new()
	box.size=Vector3(thick,tall,length)
	var look:=MeshInstance3D.new()
	look.mesh=box
	look.material_override=material
	piece.add_child(look)
	var shape:=CollisionShape3D.new()
	var solid:=BoxShape3D.new()
	solid.size=box.size
	shape.shape=solid
	piece.add_child(shape)
	var middle:=(wa+wb)*0.5
	piece.position=Vector3(middle.x,minf(wa.y,wb.y)+tall*0.5-0.1,middle.z)
	piece.look_at_from_position(piece.position,piece.position+Vector3(wb.x-wa.x,0.0,wb.z-wa.z),Vector3.UP)
	add_child(piece)

func _build_walls()->void:
	for line in WALLS:
		for i in (line as Array).size()-1:
			var a:Array=line[i]
			var b:Array=line[i+1]
			_wall_piece(Vector2(a[0],a[1]),Vector2(b[0],b[1]),1.8,0.9,_stone)
	# Iron fence either side of the gate, between the pillars and the wall ends.
	_wall_piece(Vector2(655,945),Vector2(690,862),1.9,0.12,_iron)
	_wall_piece(Vector2(835,945),Vector2(800,862),1.9,0.12,_iron)
	for at in GATE_PILLARS:
		_pillar(_ground_at(at[0],at[1]),3.6,0.0,1.3)
	# The north gate by the top path stays shut.
	for dx in [-1.0,1.0]:
		_pillar(_ground_at(522.0+dx*34.0,70.0),3.2,0.0,1.1)
	var lintel:=BoxMesh.new()
	lintel.size=Vector3(5.6,0.7,1.1)
	var top:=MeshInstance3D.new()
	top.mesh=lintel
	top.material_override=_stone
	var north:=_ground_at(522.0,70.0)
	top.position=north+Vector3(0.0,3.4,0.0)
	add_child(top)
	_wall_piece(Vector2(490,70),Vector2(554,70),2.4,0.1,_iron)

func _ground_at(x:float,y:float)->Vector3:
	var world:=spot(x,y)
	world.y=height_at(world.x,world.z)
	return world

func _near_structure(point:Vector2,margin_m:float)->bool:
	if _trail_amount(point)>0.15:return true
	for ramp in RAMPS:
		if float(_segment_distance(point,Vector2(ramp[0],ramp[1]),Vector2(ramp[2],ramp[3]))[0])/PPM<float(ramp[4])/PPM*0.5+margin_m:return true
	for bridge in BRIDGES:
		if float(_segment_distance(point,Vector2(bridge[0],bridge[1]),Vector2(bridge[3],bridge[4]))[0])/PPM<margin_m+2.0:return true
	for line in WALLS:
		for i in (line as Array).size()-1:
			var a:Array=line[i]
			var b:Array=line[i+1]
			if float(_segment_distance(point,Vector2(a[0],a[1]),Vector2(b[0],b[1]))[0])/PPM<margin_m:return true
	for at in [[CHAPEL[0],CHAPEL[1],7.0],[MAUSOLEUM[0],MAUSOLEUM[1],6.0],[DOME[0],DOME[1],5.0],[CAVE[0],CAVE[1],5.0],[STATUE[0],STATUE[1],6.0]]:
		if point.distance_to(Vector2(at[0],at[1]))/PPM<float(at[2])+margin_m:return true
	for tree in DEAD_TREES:
		if point.distance_to(Vector2(tree[0],tree[1]))/PPM<2.5:return true
	for grave in GRAVES:
		if point.distance_to(Vector2(grave[0],grave[1]))/PPM<3.0:return true
	return false

func _build_trees()->void:
	var rng:=RandomNumberGenerator.new()
	rng.seed=20261212
	var meshes:Array[ArrayMesh]=[FOLIAGE.broadleaf(_bark,_leaves,0),FOLIAGE.broadleaf(_bark,_leaves,1),FOLIAGE.broadleaf(_bark,_leaves,2)]
	var made:int=0
	var attempts:int=0
	while made<130 and attempts<4000:
		attempts+=1
		var px:=Vector2(rng.randf_range(-60.0,SIZE.x+60.0),rng.randf_range(-60.0,SIZE.y+60.0))
		# Woods surround the walls; nothing grows inside them (the dead trees are placed).
		if _inside(px,AREA) or _inside(px,_grow(AREA,70.0)):continue
		var world:=spot(px.x,px.y)
		var ground:float=height_at(world.x,world.z)
		if ground<-0.3:continue
		var tree:=MeshInstance3D.new()
		tree.mesh=meshes[rng.randi_range(0,2)]
		tree.position=Vector3(world.x,ground-0.05,world.z)
		tree.rotation.y=rng.randf()*TAU
		var scale:float=rng.randf_range(1.0,1.5)
		tree.scale=Vector3(scale,scale*rng.randf_range(0.95,1.15),scale)
		add_child(tree)
		made+=1
	for dead in DEAD_TREES:
		_dead_tree(_ground_at(dead[0],dead[1]),float(dead[2]),rng)

## The area outline pushed outward from its centre, a cheap margin for the woods.
func _grow(outline:Array,amount:float)->Array:
	var middle:=Vector2(768,512)
	var out:Array=[]
	for p in outline:
		var v:=Vector2(p[0],p[1])
		out.append([v.x+(v-middle).normalized().x*amount,v.y+(v-middle).normalized().y*amount])
	return out

func _steep_at(x:float,z:float)->bool:
	var here:float=height_at(x,z)
	for d in [Vector2(1.2,0),Vector2(-1.2,0),Vector2(0,1.2),Vector2(0,-1.2)]:
		if absf(height_at(x+d.x,z+d.y)-here)>0.7:return true
	return false

func _solid(world:Vector3,size:Vector3,offset_y:float)->void:
	var body:=StaticBody3D.new()
	body.collision_layer=4
	body.position=world
	var shape:=CollisionShape3D.new()
	var box:=BoxShape3D.new()
	box.size=size
	shape.shape=box
	shape.position.y=offset_y
	body.add_child(shape)
	add_child(body)

func _pillar(world:Vector3,height:float,tilt:float,width:float=0.9)->void:
	var block:=BoxMesh.new()
	block.size=Vector3(width,height,width)
	var stone:=MeshInstance3D.new()
	stone.mesh=block
	stone.material_override=_stone
	stone.position=world+Vector3(0.0,height*0.5,0.0)
	stone.rotation=Vector3(tilt*0.2,tilt*3.0,tilt*0.15)
	add_child(stone)
	_solid(world,Vector3(width,height,width),height*0.5)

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
	_solid(world,Vector3(size*1.5,size*0.9,size*1.5),size*0.4)

func _flame_light(at:Vector3,energy:float,reach:float)->void:
	var light:=OmniLight3D.new()
	light.position=at
	light.light_color=Color(1.0,0.62,0.26)
	light.light_energy=energy
	light.omni_range=reach
	add_child(light)

func _dead_tree(world:Vector3,scale:float,rng:RandomNumberGenerator)->void:
	var trunk:=MeshInstance3D.new()
	var cone:=CylinderMesh.new()
	cone.top_radius=0.14
	cone.bottom_radius=0.42
	cone.height=3.4
	trunk.mesh=cone
	trunk.material_override=_wood
	trunk.position=world+Vector3(0.0,1.7*scale,0.0)
	trunk.scale=Vector3(scale,scale,scale)
	add_child(trunk)
	for i in 7:
		var branch:=MeshInstance3D.new()
		var stick:=CylinderMesh.new()
		stick.top_radius=0.03
		stick.bottom_radius=0.07
		stick.height=rng.randf_range(1.0,1.8)
		branch.mesh=stick
		branch.material_override=_wood
		var spin:float=float(i)/7.0*TAU+rng.randf()*0.5
		var lean:float=rng.randf_range(0.7,1.2)
		var base:=world+Vector3(0.0,(2.2+rng.randf_range(0.0,1.2))*scale,0.0)
		branch.scale=Vector3(scale,scale,scale)
		branch.position=base
		branch.rotation=Vector3(0.0,spin,0.0)
		branch.rotate_object_local(Vector3.RIGHT,lean)
		branch.translate_object_local(Vector3(0.0,stick.height*0.5*scale,0.0))
		add_child(branch)
	_solid(world,Vector3(0.9*scale,4.0*scale,0.9*scale),2.0*scale)

func _building(at:Vector3,size:Vector3,yaw:float,roof_height:float,front_door:bool)->Node3D:
	var root:=Node3D.new()
	root.position=at
	root.rotation.y=yaw
	add_child(root)
	var body:=MeshInstance3D.new()
	var box:=BoxMesh.new()
	box.size=size
	body.mesh=box
	body.material_override=_stone
	body.position.y=size.y*0.5
	root.add_child(body)
	var roof:=MeshInstance3D.new()
	var prism:=PrismMesh.new()
	prism.size=Vector3(size.x+0.7,roof_height,size.z+0.7)
	roof.mesh=prism
	roof.material_override=_roof
	roof.position.y=size.y+roof_height*0.5
	root.add_child(roof)
	if front_door:
		var dark:=StandardMaterial3D.new()
		dark.albedo_color=Color(0.02,0.02,0.025)
		var door:=MeshInstance3D.new()
		var panel:=BoxMesh.new()
		panel.size=Vector3(1.4,2.5,0.2)
		door.mesh=panel
		door.material_override=dark
		door.position=Vector3(0.0,1.25,size.z*0.5+0.02)
		root.add_child(door)
	# Collision on the world, so the rotated block is solid.
	var solid:=StaticBody3D.new()
	solid.collision_layer=4
	var shape:=CollisionShape3D.new()
	var shape_box:=BoxShape3D.new()
	shape_box.size=size
	shape.shape=shape_box
	shape.position.y=size.y*0.5
	solid.add_child(shape)
	root.add_child(solid)
	return root

func _build_props()->void:
	var rng:=RandomNumberGenerator.new()
	rng.seed=1212
	# The statue and its plaza.
	var statue_at:=_ground_at(STATUE[0],STATUE[1])
	var base:=MeshInstance3D.new()
	var pedestal:=BoxMesh.new()
	pedestal.size=Vector3(2.2,1.5,2.2)
	base.mesh=pedestal
	base.material_override=_stone
	base.position=statue_at+Vector3(0.0,0.75,0.0)
	add_child(base)
	var figure:=MeshInstance3D.new()
	var robe:=CapsuleMesh.new()
	robe.radius=0.5
	robe.height=2.8
	figure.mesh=robe
	figure.material_override=_slab
	figure.position=statue_at+Vector3(0.0,2.9,0.0)
	add_child(figure)
	for side in [-1.0,1.0]:
		var wing:=MeshInstance3D.new()
		var feather:=BoxMesh.new()
		feather.size=Vector3(0.12,2.6,1.3)
		wing.mesh=feather
		wing.material_override=_slab
		wing.position=statue_at+Vector3(side*0.75,3.2,-0.25)
		wing.rotation=Vector3(0.0,0.0,-side*0.35)
		add_child(wing)
	_solid(statue_at,Vector3(2.2,4.5,2.2),2.25)
	_flame_light(statue_at+Vector3(0.0,1.7,1.5),1.4,9.0)
	# The chapel (north-west) and the two mausoleums.
	var chapel:=_building(_ground_at(CHAPEL[0],CHAPEL[1]),Vector3(6.4,4.2,8.2),PI/4.0,2.8,true)
	var steeple:=MeshInstance3D.new()
	var spire:=BoxMesh.new()
	spire.size=Vector3(0.25,1.4,0.25)
	steeple.mesh=spire
	steeple.material_override=_stone
	steeple.position=Vector3(0.0,4.2+2.8+0.5,0.0)
	chapel.add_child(steeple)
	var arms:=MeshInstance3D.new()
	var bar:=BoxMesh.new()
	bar.size=Vector3(0.9,0.22,0.22)
	arms.mesh=bar
	arms.material_override=_stone
	arms.position=Vector3(0.0,4.2+2.8+0.8,0.0)
	chapel.add_child(arms)
	_flame_light(chapel.position+Vector3(2.6,1.5,2.8),1.6,7.0)
	var mausoleum:=_building(_ground_at(MAUSOLEUM[0],MAUSOLEUM[1]),Vector3(6.0,3.6,5.6),0.0,2.0,true)
	for step in 3:
		var stair:=MeshInstance3D.new()
		var slab:=BoxMesh.new()
		slab.size=Vector3(3.2,0.22,0.6)
		stair.mesh=slab
		stair.material_override=_stone
		stair.position=Vector3(0.0,0.11+step*0.0,3.4+step*0.55-1.0)
		mausoleum.add_child(stair)
	_flame_light(mausoleum.position+Vector3(0.0,1.8,3.6),1.4,7.0)
	var dome:=_building(_ground_at(DOME[0],DOME[1]),Vector3(5.0,3.0,5.0),-PI/2.0,0.01,true)
	var cap:=MeshInstance3D.new()
	var ball:=SphereMesh.new()
	ball.radius=2.8
	ball.height=3.6
	cap.mesh=ball
	cap.material_override=_roof
	cap.position=Vector3(0.0,3.0,0.0)
	dome.add_child(cap)
	# The cave: a rock mouth with a torch.
	var cave_at:=_ground_at(CAVE[0],CAVE[1])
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
	# A torch-lit way out through the gate.
	var out_at:=_ground_at(WAY_OUT[0],WAY_OUT[1])
	_flame_light(out_at+Vector3(0.0,2.2,-1.0),1.2,7.0)
	# Lanterns on posts; only the gate pair give light, the rest are lit lamps.
	var lit:=0
	for at in LANTERNS:
		var post_at:=_ground_at(at[0],at[1])
		var post:=MeshInstance3D.new()
		var stick:=CylinderMesh.new()
		stick.top_radius=0.06
		stick.bottom_radius=0.08
		stick.height=1.5
		post.mesh=stick
		post.material_override=_iron
		post.position=post_at+Vector3(0.0,0.75,0.0)
		add_child(post)
		var lamp:=MeshInstance3D.new()
		var glass:=BoxMesh.new()
		glass.size=Vector3(0.28,0.36,0.28)
		lamp.mesh=glass
		lamp.material_override=_lamp
		lamp.position=post_at+Vector3(0.0,1.65,0.0)
		add_child(lamp)
		if lit<2:
			_flame_light(lamp.position,0.9,6.0)
			lit+=1
	# Open graves: a dark pit with a mound of earth beside it.
	var pit:=StandardMaterial3D.new()
	pit.albedo_color=Color(0.02,0.015,0.012)
	var earth:=StandardMaterial3D.new()
	earth.albedo_color=Color(0.2,0.14,0.09)
	earth.roughness=1.0
	for grave in GRAVES:
		var g:=_ground_at(grave[0],grave[1])
		var hole_mesh:=MeshInstance3D.new()
		var cut:=BoxMesh.new()
		cut.size=Vector3(1.0,0.06,2.1)
		hole_mesh.mesh=cut
		hole_mesh.material_override=pit
		hole_mesh.position=g+Vector3(0.0,0.04,0.0)
		hole_mesh.rotation.y=rng.randf_range(-0.4,0.4)
		add_child(hole_mesh)
		var mound:=MeshInstance3D.new()
		var heap:=SphereMesh.new()
		heap.radius=0.8
		heap.height=0.8
		mound.mesh=heap
		mound.material_override=earth
		mound.position=g+Vector3(1.4,0.1,0.2)
		add_child(mound)
	# Ruined arches and a stone coffin in the south-west.
	for at in [[262,590,3.4],[314,590,3.0],[236,650,2.0]]:
		_pillar(_ground_at(at[0],at[1]),float(at[2]),rng.randf_range(-0.08,0.08))
	var arch_top:=MeshInstance3D.new()
	var arch:=BoxMesh.new()
	arch.size=Vector3(4.6,0.6,0.9)
	arch_top.mesh=arch
	arch_top.material_override=_stone
	var arch_at:=_ground_at(288,590)
	arch_top.position=arch_at+Vector3(0.0,3.4,0.0)
	add_child(arch_top)
	var coffin:=MeshInstance3D.new()
	var slab_mesh:=BoxMesh.new()
	slab_mesh.size=Vector3(1.0,0.5,2.2)
	coffin.mesh=slab_mesh
	coffin.material_override=_stone
	var coffin_at:=_ground_at(335,780)
	coffin.position=coffin_at+Vector3(0.0,0.25,0.0)
	coffin.rotation.y=0.5
	add_child(coffin)
	_solid(coffin_at,Vector3(1.2,0.6,2.4),0.3)
	# Rocks where the stream falls.
	for at in [[900,230,1.0],[1060,360,0.8],[1030,500,0.9],[1000,720,1.0],[1090,150,1.2]]:
		var world:=_ground_at(at[0],at[1])
		if world.y>-0.3:_rock(world,float(at[2]),rng)

func _build_tombstones()->void:
	var rng:=RandomNumberGenerator.new()
	rng.seed=5051212
	var plain:=BoxMesh.new()
	plain.size=Vector3(0.75,1.2,0.2)
	var tall:=BoxMesh.new()
	tall.size=Vector3(0.6,1.7,0.2)
	var top:=CylinderMesh.new()
	top.top_radius=0.375
	top.bottom_radius=0.375
	top.height=0.2
	var upright:=BoxMesh.new()
	upright.size=Vector3(0.16,1.2,0.16)
	var cross_arm:=BoxMesh.new()
	cross_arm.size=Vector3(0.7,0.16,0.16)
	var made:=0
	var attempts:=0
	while made<COUNT_TOMBSTONES and attempts<3000:
		attempts+=1
		var px:=Vector2(rng.randf_range(60.0,1480.0),rng.randf_range(90.0,930.0))
		if not _inside(px,AREA) or _near_structure(px,1.2):continue
		var world:=spot(px.x,px.y)
		world.y=height_at(world.x,world.z)
		if world.y<-0.3 or _steep_at(world.x,world.z):continue
		var yaw:float=rng.randf_range(-0.5,0.5)+(PI if rng.randf()<0.5 else 0.0)*0.0
		var kind:int=rng.randi_range(0,2)
		var stone:=Node3D.new()
		stone.position=world
		stone.rotation=Vector3(rng.randf_range(-0.07,0.07),yaw,rng.randf_range(-0.09,0.09))
		add_child(stone)
		if kind==2:
			var post:=MeshInstance3D.new()
			post.mesh=upright
			post.material_override=_slab
			post.position.y=0.6
			stone.add_child(post)
			var arm:=MeshInstance3D.new()
			arm.mesh=cross_arm
			arm.material_override=_slab
			arm.position.y=0.95
			stone.add_child(arm)
		else:
			var face:=MeshInstance3D.new()
			face.mesh=plain if kind==0 else tall
			face.material_override=_slab
			face.position.y=0.6 if kind==0 else 0.85
			stone.add_child(face)
			if kind==0:
				var cap:=MeshInstance3D.new()
				cap.mesh=top
				cap.material_override=_slab
				cap.rotation.x=PI/2.0
				cap.position.y=1.2
				stone.add_child(cap)
		_solid(world,Vector3(0.7,1.2,0.3),0.6)
		made+=1

func _build_bounds()->void:
	var body:=StaticBody3D.new()
	body.name="GraveyardBounds"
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
