extends GridMap
## A house painted from kit pieces in the Godot editor. In the game, roof tiles
## join into one sloped roof; when the player walks in, the roof hides and the
## walls nearest the camera drop low so the inside stays visible.
const KIT:=preload("res://generated_house.gd")
const S:=1.524       # tile width, matching the ground tiles
const H:=3.0         # height of one level
const T:=0.18        # wall thickness
const LOW:=0.85      # cut-away wall height
const FLOOR:=0
const WALL:=1
const WINDOW:=2
const DOOR:=3
const CORNER:=4
const ROOF:=5        # slate
const ROOF_THATCH:=6
const ROOF_WOOD:=7
const ROOFS:=[ROOF,ROOF_THATCH,ROOF_WOOD]
## Item ids: plaster pieces are the kinds above; the other styles add these.
const LOG:=20
const MASONRY:=30
const LOW_OFFSET:=100 # item id of the cut-away version of a wall piece
const THATCH:=Color("#9c8756",0.5) # alpha 0.5 tells the roof to draw straw
const WOOD_SHINGLE:=Color("#6e4a2c")
const LOG_COLOR:=Color("#6b4527")
const BLOCK:=Color("#a19c92")
const ROOF_RISE:=0.9
## Rows of shingles drawn by height, staggered along each row.
const SHINGLES:="""
shader_type spatial;
render_mode cull_disabled;
varying vec3 spot;
void vertex(){ spot=VERTEX; }
void fragment(){
	bool straw=COLOR.a<0.75;
	float row=spot.y/(straw?0.34:0.17);
	float along=(spot.x+spot.z)/(straw?0.07:0.36)+floor(row)*0.5;
	float gap=max(1.0-step(0.16,fract(row)),straw?0.0:1.0-step(0.07,fract(along)));
	float tone=fract(sin(floor(row)*12.9+floor(along)*78.2)*437.5);
	ALBEDO=pow(COLOR.rgb,vec3(2.2))*mix(0.82+tone*0.28,0.5,gap);
	ROUGHNESS=0.85;
}
"""

var floor_cells:Dictionary={}
var walls:Array[Dictionary]=[]
var roof:MeshInstance3D
var _lowered:Dictionary={}
var _wait:=0.0

static func solid_material()->StandardMaterial3D:
	var m:=StandardMaterial3D.new()
	m.vertex_color_use_as_albedo=true
	m.vertex_color_is_srgb=true
	m.roughness=0.9
	return m

## Square wooden panels look the same whichever way a piece is turned.
static func _floor(st:SurfaceTool)->void:
	KIT._box(st,Vector3(0,0.008,0),Vector3(S,0.02,S),KIT.PLANK.darkened(0.2))
	for x in [-1.0,1.0]:
		for z in [-1.0,1.0]:
			KIT._box(st,Vector3(x*S*0.25,0.016,z*S*0.25),Vector3(S*0.5-0.025,0.02,S*0.5-0.025),KIT.PLANK.lightened(0.04))

## One wall along the north (-Z) edge of the tile. `turn` moves it to another edge.
static func _wall(st:SurfaceTool,kind:int,low:bool,turn:Basis)->void:
	var z:=-S*0.5+T*0.5
	var top:=LOW if low else H
	var part:=func(x0:float,x1:float,y0:float,y1:float,thick:float,color:Color)->void:
		if x1-x0<0.01 or y1-y0<0.01:return
		KIT._box(st,turn*Vector3((x0+x1)*0.5,(y0+y1)*0.5,z),Vector3(x1-x0,y1-y0,thick),color,turn)
	var h:=S*0.5
	if kind==DOOR:
		for side in [-1.0,1.0]:
			part.call(minf(side*0.55,side*h),maxf(side*0.55,side*h),0.0,top-0.05,T,KIT.PLASTER)
			part.call(side*0.56-0.07,side*0.56+0.07,0.0,minf(top,2.4),T+0.07,KIT.TIMBER_DARK)
		if not low:
			part.call(-0.55,0.55,2.35,H-0.05,T,KIT.PLASTER)
			part.call(-0.63,0.63,2.32,2.47,T+0.07,KIT.TIMBER_DARK)
	elif kind==WINDOW and not low:
		part.call(-h,-0.4,0.3,H-0.05,T,KIT.PLASTER)
		part.call(0.4,h,0.3,H-0.05,T,KIT.PLASTER)
		part.call(-0.4,0.4,0.3,1.1,T,KIT.PLASTER)
		part.call(-0.4,0.4,2.1,H-0.05,T,KIT.PLASTER)
		part.call(-0.48,0.48,1.02,1.12,T+0.14,KIT.TIMBER_DARK)
		part.call(-0.48,0.48,2.08,2.18,T+0.07,KIT.TIMBER_DARK)
		for x in [-0.42,0.0,0.42]:
			part.call(x-0.03,x+0.03,1.1,2.1,T*0.5 if x==0.0 else T+0.07,KIT.TIMBER_DARK)
		part.call(-0.4,0.4,1.58,1.64,T*0.5,KIT.TIMBER_DARK)
	else:
		part.call(-h,h,0.3,top-0.05,T,KIT.PLASTER)
	if kind!=DOOR:
		part.call(-h,h,0.0,0.32,T+0.06,KIT.STONE)
		part.call(-h,h,top-0.14,top,T+0.05,KIT.TIMBER)
	elif not low:
		part.call(-h,h,H-0.14,H,T+0.05,KIT.TIMBER)
	for side in [-1.0,1.0]:
		part.call(side*(h-0.06)-0.06,side*(h-0.06)+0.06,0.0,top+0.008,T+0.06,KIT.TIMBER)

## Which shape a piece is (floor, wall, window, doorway, corner or roof).
static func kind_of(item:int)->int:
	var id:=item%LOW_OFFSET
	if id>=MASONRY:return id-MASONRY
	if id>=LOG:return id-LOG
	return id

static func roof_color(item:int)->Color:
	if item==ROOF_THATCH:return THATCH
	if item==ROOF_WOOD:return WOOD_SHINGLE
	return KIT.SLATE

## A stretch of wall `ya`..`yb` high, built log by log or stone by stone,
## leaving the doorway or window opening clear.
static func _courses(part:Callable,stone:bool,top:float,open:Rect2,rng:RandomNumberGenerator)->void:
	var h:=S*0.5
	var step:=0.3 if stone else 0.27
	var cuts:Array[float]=[0.0,top]
	var y:=step
	while y<top-0.06:
		cuts.append(y)
		y+=step
	if open.has_area():
		for edge in [open.position.y,open.end.y]:
			if edge>0.01 and edge<top-0.01:cuts.append(edge)
	cuts.sort()
	for row in cuts.size()-1:
		var ya:float=cuts[row]
		var yb:float=cuts[row+1]
		if yb-ya<0.03:continue
		var spans:Array=[[-h,h]]
		if open.has_area() and (ya+yb)*0.5>open.position.y and (ya+yb)*0.5<open.end.y:
			spans=[[-h,open.position.x],[open.end.x,h]]
		for span in spans:
			var x0:float=span[0]
			var x1:float=span[1]
			if stone:
				part.call(x0,x1,ya,yb,T-0.03,KIT.MORTAR.lightened(0.08))
				var x:float=x0
				var next:float=x0+(0.24 if row%2==1 else rng.randf_range(0.36,0.56))
				while x<x1-0.01:
					next=minf(next,x1)
					if x1-next<0.14:next=x1
					part.call(x+0.012,next-0.012,ya+0.012,yb-0.012,T+rng.randf_range(0.04,0.09),KIT._shade(BLOCK,rng,0.16))
					x=next
					next=x+rng.randf_range(0.34,0.58)
			else:
				var color:Color=KIT._shade(LOG_COLOR,rng,0.13)
				var tall:=yb-ya
				part.call(x0,x1,ya+0.01,yb-0.01,T-0.02,color.darkened(0.12))
				part.call(x0,x1,ya+tall*0.2,yb-tall*0.2,T+0.09,color)

## Medieval walls: stacked logs, or mortared stone blocks.
static func _old_wall(st:SurfaceTool,kind:int,low:bool,turn:Basis,stone:bool,rng:RandomNumberGenerator)->void:
	var z:=-S*0.5+T*0.5
	var top:=LOW if low else H
	var part:=func(x0:float,x1:float,y0:float,y1:float,thick:float,color:Color)->void:
		if x1-x0<0.01 or y1-y0<0.01:return
		KIT._box(st,turn*Vector3((x0+x1)*0.5,(y0+y1)*0.5,z),Vector3(x1-x0,y1-y0,thick),color,turn)
	var open:=Rect2()
	if kind==DOOR:open=Rect2(-0.55,0.0,1.1,2.35)
	elif kind==WINDOW and not low:open=Rect2(-0.34,1.15,0.68,0.9)
	_courses(part,stone,top,open,rng)
	var trim:Color=BLOCK.lightened(0.16) if stone else KIT.TIMBER_DARK
	if kind==DOOR:
		for side in [-1.0,1.0]:
			part.call(side*0.6-0.09,side*0.6+0.09,0.0,minf(top,2.35),T+0.14,trim)
		if not low:
			part.call(-0.72,0.72,2.35,2.58,T+0.15,trim)
			if stone:part.call(-0.17,0.17,2.55,2.74,T+0.17,trim)
			# Corner pieces that round off the top of the doorway.
			for side in [-1.0,1.0]:
				part.call(minf(side*0.52,side*0.34),maxf(side*0.52,side*0.34),2.17,2.36,T+0.08,trim)
	elif kind==WINDOW and not low:
		part.call(-0.46,0.46,1.05,1.16,T+0.2,trim)
		part.call(-0.46,0.46,2.04,2.18,T+0.14,trim)
		for side in [-1.0,1.0]:
			part.call(side*0.37-0.05,side*0.37+0.05,1.16,2.04,T+0.12,trim)
		if stone:
			part.call(-0.025,0.025,1.16,2.04,0.06,KIT.IRON)
			part.call(-0.34,0.34,1.6,1.65,0.06,KIT.IRON)
		else:
			part.call(-0.03,0.03,1.16,2.04,0.07,trim)
			# Plank shutters standing open on both sides.
			for side in [-1.0,1.0]:
				part.call(side*0.57-0.13,side*0.57+0.13,1.15,2.05,T+0.17,KIT.PLANK.darkened(0.1))
				for y in [1.35,1.85]:part.call(side*0.57-0.14,side*0.57+0.14,y-0.03,y+0.03,T+0.2,KIT.IRON)

static func _old_corner(st:SurfaceTool,low:bool,stone:bool,rng:RandomNumberGenerator)->void:
	_old_wall(st,WALL,low,Basis.IDENTITY,stone,rng)
	_old_wall(st,WALL,low,Basis(Vector3.UP,PI*0.5),stone,rng)
	var top:=LOW if low else H
	var at:=-S*0.5+T*0.5
	var step:=0.3 if stone else 0.27
	var y:=0.0
	var row:=0
	while y<top-0.05:
		var tall:=minf(step,top+0.02-y)
		if stone:
			# Big cornerstones, alternating which way they run.
			var size:=Vector3(0.52,tall-0.025,0.34) if row%2==0 else Vector3(0.34,tall-0.025,0.52)
			var shift:=Vector3(0.08,0,0) if row%2==0 else Vector3(0,0,0.08)
			KIT._box(st,Vector3(at,y+tall*0.5,at)+shift,size,KIT._shade(BLOCK.lightened(0.1),rng,0.1))
		else:
			# Log ends crossing past each other.
			var size:=Vector3(0.52,tall*0.72,0.22) if row%2==0 else Vector3(0.22,tall*0.72,0.52)
			var shift:=Vector3(-0.09,0,0) if row%2==0 else Vector3(0,0,-0.09)
			var color:Color=KIT._shade(LOG_COLOR,rng,0.12)
			KIT._box(st,Vector3(at,y+tall*0.5,at)+shift,size,color)
			var cap:=Vector3(0.025,tall*0.52,0.15) if row%2==0 else Vector3(0.15,tall*0.52,0.025)
			KIT._box(st,Vector3(at,y+tall*0.5,at)+shift*3.95,cap,LOG_COLOR.lightened(0.3))
		y+=step
		row+=1

static func _old_floor(st:SurfaceTool,stone:bool)->void:
	var base:Color=KIT.MORTAR if stone else LOG_COLOR.darkened(0.45)
	var top:Color=BLOCK.darkened(0.18) if stone else LOG_COLOR.darkened(0.06)
	KIT._box(st,Vector3(0,0.008,0),Vector3(S,0.02,S),base)
	for x in [-1.0,1.0]:
		for z in [-1.0,1.0]:
			var gap:=0.06 if stone else 0.025
			KIT._box(st,Vector3(x*S*0.25,0.016,z*S*0.25),Vector3(S*0.5-gap,0.02,S*0.5-gap),top)

static func piece_mesh(item:int,low:bool=false)->ArrayMesh:
	var st:=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var kind:=kind_of(item)
	var rng:=RandomNumberGenerator.new()
	rng.seed=3000+item%LOW_OFFSET
	var stone:=item%LOW_OFFSET>=MASONRY
	if item in ROOFS:
		# Shown in the editor only; the game replaces it with the sloped roof.
		var color:=roof_color(item)
		color.a=1.0
		for i in 4:
			KIT._box(st,Vector3(0,0.06,-S*0.5+(i+0.5)*S/4.0),Vector3(S-0.04,0.12,S/4.0-0.03),color.lightened(0.08*(i%2)))
	elif item%LOW_OFFSET>=LOG:
		_old_floor(st,stone)
		if kind in [WALL,WINDOW,DOOR]:_old_wall(st,kind,low,Basis.IDENTITY,stone,rng)
		elif kind==CORNER:_old_corner(st,low,stone,rng)
	else:
		_floor(st)
		if kind in [WALL,WINDOW,DOOR]:_wall(st,kind,low,Basis.IDENTITY)
		elif kind==CORNER:
			_wall(st,WALL,low,Basis.IDENTITY)
			_wall(st,WALL,low,Basis(Vector3.UP,PI*0.5))
			var tall:=(LOW if low else H)+0.02
			KIT._box(st,Vector3(-S*0.5+0.11,tall*0.5,-S*0.5+0.11),Vector3(0.24,tall,0.24),KIT.TIMBER)
	var mesh:=st.commit()
	var material:=solid_material()
	if stone and not item in ROOFS:
		# Grain on the stonework.
		material.albedo_texture=preload("res://generated_ground/rocky.png")
		material.albedo_color=Color(1.45,1.45,1.45)
		material.uv1_triplanar=true
	mesh.surface_set_material(0,material)
	return mesh

## Collision boxes, in the form MeshLibrary expects: shape, transform, ...
static func piece_shapes(kind:int)->Array:
	var result:Array=[]
	var add:=func(size:Vector3,at:Vector3)->void:
		var box:=BoxShape3D.new()
		box.size=size
		result.append(box)
		result.append(Transform3D(Basis.IDENTITY,at))
	var edge:=-S*0.5+T*0.5
	if kind in [WALL,WINDOW,CORNER]:add.call(Vector3(S,H,T),Vector3(0,H*0.5,edge))
	if kind==CORNER:add.call(Vector3(T,H,S),Vector3(edge,H*0.5,0))
	if kind==DOOR:
		var side:=S*0.5-0.57
		for x in [-1.0,1.0]:add.call(Vector3(side,H,T),Vector3(x*(S*0.5-side*0.5),H*0.5,edge))
		add.call(Vector3(1.14,H-2.35,T),Vector3(0,(H+2.35)*0.5,edge))
	return result

func _ready()->void:
	mesh_library=mesh_library.duplicate()
	var used:Dictionary={}
	for cell in get_used_cells():used[get_cell_item(cell)]=true
	for item in used:
		if item in ROOFS or kind_of(item)==FLOOR:continue
		var id:int=item+LOW_OFFSET
		mesh_library.create_item(id)
		mesh_library.set_item_mesh(id,piece_mesh(id,true))
		mesh_library.set_item_shapes(id,piece_shapes(kind_of(item)))
	var roof_cells:Array[Vector3i]=[]
	for cell in get_used_cells():
		var item:=get_cell_item(cell)
		if item in ROOFS:
			roof_cells.append(cell)
			continue
		if cell.y==0:floor_cells[Vector2i(cell.x,cell.z)]=true
		if kind_of(item)!=FLOOR:
			walls.append({"cell":cell,"item":item,"turn":get_cell_item_orientation(cell)})
	_build_roof(roof_cells)
	for cell in roof_cells:set_cell_item(cell,INVALID_CELL_ITEM)


func _build_roof(cells:Array[Vector3i])->void:
	if cells.is_empty():return
	var levels:Dictionary={}
	for cell in cells:
		var level:int=maxi(cell.y,1)
		if not levels.has(level):levels[level]={}
		levels[level][Vector2i(cell.x,cell.z)]=get_cell_item(cell)
	var st:=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rng:=RandomNumberGenerator.new()
	rng.seed=5512
	for level in levels:_roof_level(st,levels[level],float(level)*H+0.02,rng)
	var mesh:=st.commit()
	var shader:=Shader.new()
	shader.code=SHINGLES
	var material:=ShaderMaterial.new()
	material.shader=shader
	mesh.surface_set_material(0,material)
	roof=MeshInstance3D.new()
	roof.name="Roof"
	roof.mesh=mesh
	add_child(roof)

## A hip roof over any painted shape: every grid corner rises by how far it is
## from the edge, and edge corners reach out a little as eaves.
func _roof_level(st:SurfaceTool,area:Dictionary,base:float,rng:RandomNumberGenerator)->void:
	var depth:Dictionary={}
	var spread:Dictionary={}
	var queue:Array[Vector2i]=[]
	var corners:Dictionary={}
	for cell in area:
		for step in [Vector2i(0,0),Vector2i(1,0),Vector2i(0,1),Vector2i(1,1)]:corners[cell+step]=true
	for corner in corners:
		var out:=Vector2.ZERO
		for step in [Vector2i(-1,-1),Vector2i(0,-1),Vector2i(-1,0),Vector2i(0,0)]:
			if not area.has(corner+step):out+=Vector2(step)+Vector2(0.5,0.5)
		var edge:bool=false
		for step in [Vector2i(-1,-1),Vector2i(0,-1),Vector2i(-1,0),Vector2i(0,0)]:
			if not area.has(corner+step):edge=true
		if edge:
			depth[corner]=0
			spread[corner]=Vector2(signf(out.x),signf(out.y))*0.32
			queue.append(corner)
	var next:=0
	while next<queue.size():
		var corner:Vector2i=queue[next]
		next+=1
		for dx in [-1,0,1]:
			for dz in [-1,0,1]:
				var near:Vector2i=corner+Vector2i(dx,dz)
				if corners.has(near) and not depth.has(near):
					depth[near]=int(depth[corner])+1
					queue.append(near)
	var point:=func(corner:Vector2i)->Vector3:
		var rise:int=mini(int(depth[corner]),3)
		var push:Vector2=spread.get(corner,Vector2.ZERO)
		return Vector3(corner.x*S+push.x,base+rise*ROOF_RISE-(0.16 if rise==0 else 0.0),corner.y*S+push.y)
	var face:=func(a:Vector3,b:Vector3,c:Vector3,material:Color)->void:
		var color:Color=material.lightened(rng.randf_range(0.0,0.1))
		color.a=material.a
		if (b-a).cross(c-a).y<0.0:KIT._tri(st,a,c,b,color)
		else:KIT._tri(st,a,b,c,color)
	for cell in area:
		var a:Vector3=point.call(cell)
		var b:Vector3=point.call(cell+Vector2i(1,0))
		var c:Vector3=point.call(cell+Vector2i(1,1))
		var d:Vector3=point.call(cell+Vector2i(0,1))
		var cover:=roof_color(area[cell])
		if absf(a.y-c.y)>=absf(b.y-d.y):
			face.call(a,b,c,cover)
			face.call(a,c,d,cover)
		else:
			face.call(a,b,d,cover)
			face.call(b,c,d,cover)
		# Timber trim along every outside edge.
		for side in [[Vector2i(0,-1),a,b],[Vector2i(1,0),b,c],[Vector2i(0,1),c,d],[Vector2i(-1,0),d,a]]:
			if not area.has(cell+side[0]):KIT._beam(st,side[1],side[2],0.13,KIT.TIMBER)

func _find_player()->Node:
	var node:Node=get_parent()
	while node!=null:
		if node.get("player") is Node3D:return node
		node=node.get_parent()
	return null

func _process(delta:float)->void:
	_wait-=delta
	if _wait>0.0:return
	_wait=0.1
	var game:=_find_player()
	var camera:=get_viewport().get_camera_3d()
	if game==null or camera==null:return
	var player:Node3D=game.get("player")
	var local:=to_local(player.global_position)
	var inside:bool=local.y<H and floor_cells.has(Vector2i(floori(local.x/S),floori(local.z/S)))
	# First person needs no cut-away: the walls and ceiling should be there.
	var cut:bool=inside and game.get("first_person")!=true
	var toward:=to_local(camera.global_position)-local
	toward.y=0.0
	toward=toward.normalized()
	if is_instance_valid(roof):roof.visible=not cut
	for wall in walls:
		var cell:Vector3i=wall.cell
		var want:int=wall.item
		if cut:
			if cell.y>0:
				want=INVALID_CELL_ITEM
			else:
				var turn:=get_basis_with_orthogonal_index(wall.turn)
				var faces:bool=(turn*Vector3.FORWARD).dot(toward)>0.3
				if kind_of(wall.item)==CORNER:faces=faces or (turn*Vector3.LEFT).dot(toward)>0.3
				if faces:want=wall.item+LOW_OFFSET
		if int(_lowered.get(cell,wall.item))!=want:
			_lowered[cell]=want
			set_cell_item(cell,want,wall.turn)
