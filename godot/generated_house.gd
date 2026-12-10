extends RefCounted
## Timber-framed cottage built in code: stone footing, plaster walls, dark oak
## framing, shingled roof, chimney, lit windows. Two draw calls, no textures.
## Front (door) faces +Z. Footprint about 6.4 x 6.0 m, ridge about 5 m.
const W:=5.6          # wall width (X)
const D:=5.0          # wall depth (Z)
const BASE:=0.55      # stone footing height
const EAVE:=2.85
const RIDGE:=5.0
const OVERHANG:=0.42

const PLASTER:=Color("#e3d3ae")
const TIMBER:=Color("#5a3820")
const TIMBER_DARK:=Color("#3f2716")
const STONE:=Color("#8a857d")
const MORTAR:=Color("#5f5b56")
const SLATE:=Color("#4d5570")
const PLANK:=Color("#7a4c28")
const IRON:=Color("#2b2d31")
const BRASS:=Color("#d1a652")
const BANNER:=Color("#8e2f25")
const GLASS:=Color("#ffc868")

static func create()->Node3D:
	var house:=Node3D.new()
	var rng:=RandomNumberGenerator.new()
	rng.seed=41207
	var solid:=SurfaceTool.new()
	solid.begin(Mesh.PRIMITIVE_TRIANGLES)
	var lit:=SurfaceTool.new()
	lit.begin(Mesh.PRIMITIVE_TRIANGLES)
	_footing(solid,rng)
	_walls(solid)
	_framing(solid)
	_roof(solid,rng)
	_chimney(solid,rng)
	_door(solid,rng)
	for x in [-1.75,1.75]:
		_window(solid,lit,Transform3D(Basis.IDENTITY,Vector3(x,1.75,D*0.5)),0.78)
	_window(solid,lit,Transform3D(Basis.IDENTITY,Vector3(0,3.55,D*0.5)),0.62)
	for side in [-1.0,1.0]:
		var face:=Basis(Vector3.UP,side*PI*0.5)
		for z in [-1.2,1.2]:
			# The chimney takes the rear half of the +X wall.
			if side>0.0 and z<0.0:continue
			_window(solid,lit,Transform3D(face,Vector3(side*W*0.5,1.75,z)),0.78)
	_window(solid,lit,Transform3D(Basis(Vector3.UP,PI),Vector3(0,1.75,-D*0.5)),0.78)
	_sign(solid)
	_barrel(solid,Vector3(-2.35,0,D*0.5+0.55),0.36,0.86)
	_barrel(solid,Vector3(-1.72,0,D*0.5+0.48),0.29,0.66)
	_box(solid,Vector3(2.35,0.30,D*0.5+0.52),Vector3(0.6,0.6,0.6),PLANK)
	_box(solid,Vector3(2.35,0.62,D*0.5+0.52),Vector3(0.66,0.07,0.66),TIMBER_DARK)
	_box(solid,Vector3(1.75,0.20,D*0.5+0.50),Vector3(0.4,0.4,0.4),TIMBER)
	var paint:=StandardMaterial3D.new()
	paint.vertex_color_use_as_albedo=true
	paint.vertex_color_is_srgb=true
	paint.roughness=0.94
	var glow:=paint.duplicate() as StandardMaterial3D
	glow.emission_enabled=true
	glow.emission=Color("#ff9d2e")
	glow.emission_energy_multiplier=0.75
	for part in [["HouseStructure",solid,paint],["HouseLitWindows",lit,glow]]:
		var mesh:=MeshInstance3D.new()
		mesh.name=part[0]
		var built:ArrayMesh=(part[1] as SurfaceTool).commit()
		built.surface_set_material(0,part[2])
		mesh.mesh=built
		house.add_child(mesh)
	return house

## a, b, c, d run counter-clockwise seen from outside.
static func _quad(st:SurfaceTool,a:Vector3,b:Vector3,c:Vector3,d:Vector3,color:Color)->void:
	var normal:=(b-a).cross(c-a).normalized()
	for p in [a,c,b,a,d,c]:
		st.set_normal(normal)
		st.set_color(color)
		st.add_vertex(p)

static func _tri(st:SurfaceTool,a:Vector3,b:Vector3,c:Vector3,color:Color)->void:
	var normal:=(b-a).cross(c-a).normalized()
	for p in [a,c,b]:
		st.set_normal(normal)
		st.set_color(color)
		st.add_vertex(p)

static func _box(st:SurfaceTool,center:Vector3,size:Vector3,color:Color,basis:Basis=Basis.IDENTITY)->void:
	var h:=size*0.5
	var v:Array[Vector3]=[]
	for z in [-1.0,1.0]:
		for y in [-1.0,1.0]:
			for x in [-1.0,1.0]:
				v.append(center+basis*Vector3(x*h.x,y*h.y,z*h.z))
	_quad(st,v[4],v[5],v[7],v[6],color) # +Z
	_quad(st,v[1],v[0],v[2],v[3],color) # -Z
	_quad(st,v[5],v[1],v[3],v[7],color) # +X
	_quad(st,v[0],v[4],v[6],v[2],color) # -X
	_quad(st,v[6],v[7],v[3],v[2],color) # +Y
	_quad(st,v[0],v[1],v[5],v[4],color) # -Y

## A square beam running between two points.
static func _beam(st:SurfaceTool,from:Vector3,to:Vector3,thick:float,color:Color)->void:
	var along:=to-from
	var y:=along.normalized()
	var side:=y.cross(Vector3.BACK if absf(y.z)<0.9 else Vector3.RIGHT).normalized()
	var basis:=Basis(side,y,side.cross(y))
	_box(st,(from+to)*0.5,Vector3(thick,along.length(),thick),color,basis)

static func _shade(color:Color,rng:RandomNumberGenerator,spread:float)->Color:
	var f:=rng.randf_range(-spread,spread)
	return color.lightened(f) if f>0.0 else color.darkened(-f)

static func _footing(st:SurfaceTool,rng:RandomNumberGenerator)->void:
	_box(st,Vector3(0,BASE*0.5-0.1,0),Vector3(W+0.12,BASE+0.1,D+0.12),MORTAR)
	for face in [[Vector3.BACK,W,D],[Vector3.FORWARD,W,D],[Vector3.RIGHT,D,W],[Vector3.LEFT,D,W]]:
		var out:Vector3=face[0]
		var run:Vector3=Vector3.UP.cross(out)
		var length:float=face[1]
		for row in 2:
			var cursor:float=-length*0.5-0.1
			while cursor<length*0.5+0.05:
				var width:float=minf(rng.randf_range(0.42,0.78),length*0.5+0.12-cursor)
				var at:Vector3=out*(float(face[2])*0.5+0.1)+run*(cursor+width*0.5)+Vector3.UP*(0.14+row*0.27)
				_box(st,at,Vector3(width-0.05,0.23,0.16),_shade(STONE,rng,0.16),Basis(run,Vector3.UP,out))
				cursor+=width

static func _walls(st:SurfaceTool)->void:
	_box(st,Vector3(0,(BASE+EAVE)*0.5,0),Vector3(W,EAVE-BASE,D),PLASTER)
	var hw:=W*0.5
	var z:=D*0.5
	_tri(st,Vector3(-hw,EAVE,z),Vector3(hw,EAVE,z),Vector3(0,RIDGE-0.08,z),PLASTER)
	_tri(st,Vector3(hw,EAVE,-z),Vector3(-hw,EAVE,-z),Vector3(0,RIDGE-0.08,-z),PLASTER)

static func _framing(st:SurfaceTool)->void:
	var hw:=W*0.5+0.02
	var hd:=D*0.5+0.02
	for x in [-hw,hw]:
		for z in [-hd,hd]:
			_box(st,Vector3(x,(BASE+EAVE)*0.5,z),Vector3(0.24,EAVE-BASE,0.24),TIMBER)
	for y in [BASE+0.08,EAVE-0.06]:
		for z in [-hd,hd]:_box(st,Vector3(0,y,z),Vector3(W+0.2,0.18,0.18),TIMBER)
		for x in [-hw,hw]:_box(st,Vector3(x,y,0),Vector3(0.18,0.18,D+0.2),TIMBER)
	for z in [-hd,hd]:
		# Uprights beside the openings and diagonal braces in the corners.
		for x in [-0.95,0.95]:
			_box(st,Vector3(x,(BASE+EAVE)*0.5,z),Vector3(0.15,EAVE-BASE,0.14),TIMBER)
		for side in [-1.0,1.0]:
			_beam(st,Vector3(side*hw,BASE+0.15,z),Vector3(side*2.32,1.28,z),0.12,TIMBER)
			_beam(st,Vector3(side*hw,EAVE-0.15,z),Vector3(side*2.32,2.28,z),0.12,TIMBER)
			# Gable bracing.
			_beam(st,Vector3(side*1.55,EAVE,z),Vector3(side*0.55,3.95,z),0.12,TIMBER)
			_beam(st,Vector3(side*0.55,EAVE,z),Vector3(side*0.55,4.1,z),0.12,TIMBER)
		_box(st,Vector3(0,4.12,z),Vector3(1.45,0.13,0.13),TIMBER)
		_box(st,Vector3(0,4.52,z),Vector3(0.13,0.74,0.13),TIMBER)
	for x in [-hw,hw]:
		_box(st,Vector3(x,(BASE+EAVE)*0.5,0),Vector3(0.14,EAVE-BASE,0.15),TIMBER)

static func _roof(st:SurfaceTool,rng:RandomNumberGenerator)->void:
	var reach:=W*0.5+OVERHANG
	var rise:=(RIDGE-EAVE)*reach/(W*0.5)
	var slope:=Vector2(reach,rise).length()
	var length:=D+OVERHANG*2.0
	var rows:=9
	var columns:=11
	for side in [-1.0,1.0]:
		var ridge:=Vector3(0,RIDGE+0.06,0)
		var down:=Vector3(side*reach,-rise,0).normalized()
		var up:=Vector3(side*rise,reach,0).normalized()
		var basis:=Basis(down,up,down.cross(up))
		_box(st,ridge+down*slope*0.5,Vector3(slope,0.12,length-0.04),TIMBER_DARK,basis)
		for row in rows:
			var along:float=(row+0.5)*slope/rows
			var stagger:float=0.5 if row%2==1 else 0.0
			for column in columns+1:
				var width:float=length/columns
				var left:float=maxf(-length*0.5,-length*0.5+(column-stagger)*width)
				var right:float=minf(length*0.5,-length*0.5+(column+1-stagger)*width)
				if right-left<0.05:continue
				# Lower rows sit slightly proud so each edge casts a line.
				var at:Vector3=ridge+down*(along+0.04)+up*(0.10+rng.randf_range(0.0,0.012))
				at.z=(left+right)*0.5
				var tilt:Basis=Basis(basis.z.normalized(),side*-0.07)*basis
				_box(st,at,Vector3(slope/rows+0.07,0.07,right-left-0.035),_shade(SLATE,rng,0.14),tilt)
		for end in [-1.0,1.0]:
			var z:float=end*(length*0.5+0.03)
			_beam(st,ridge+Vector3(0,0.05,z),ridge+down*(slope+0.08)+Vector3(0,0.05,z),0.17,TIMBER)
	_box(st,Vector3(0,RIDGE+0.20,0),Vector3(0.26,0.22,length+0.12),TIMBER_DARK)
	for end in [-1.0,1.0]:
		_box(st,Vector3(0,RIDGE+0.46,end*(length*0.5)),Vector3(0.12,0.42,0.12),TIMBER)

static func _chimney(st:SurfaceTool,rng:RandomNumberGenerator)->void:
	var at:=Vector3(W*0.5+0.18,0,-1.15)
	var y:=0.0
	while y<5.15:
		var tall:=rng.randf_range(0.26,0.34)
		var wide:=0.92 if y<2.6 else 0.70
		var split:=rng.randf_range(0.38,0.62)
		_box(st,at+Vector3(0,y+tall*0.5,-wide*(1.0-split)*0.5),Vector3(wide,tall-0.03,wide*split-0.03),_shade(STONE,rng,0.18))
		_box(st,at+Vector3(0,y+tall*0.5,wide*split*0.5),Vector3(wide+0.03,tall-0.03,wide*(1.0-split)-0.03),_shade(STONE,rng,0.18))
		y+=tall
	_box(st,at+Vector3(0,y+0.08,0),Vector3(0.88,0.16,0.88),MORTAR)
	for x in [-0.17,0.17]:
		_box(st,at+Vector3(x,y+0.32,0),Vector3(0.2,0.32,0.2),Color("#9a5338"))

static func _door(st:SurfaceTool,rng:RandomNumberGenerator)->void:
	var z:=D*0.5+0.06
	for plank in 5:
		var x:float=-0.48+plank*0.24
		var top:float=2.22-absf(plank-2)*0.11 # rounded head
		_box(st,Vector3(x,(BASE*0.4+top)*0.5,z),Vector3(0.22,top-BASE*0.4,0.1),_shade(PLANK,rng,0.1))
		_box(st,Vector3(x,top+0.09,z+0.02),Vector3(0.27,0.14,0.16),TIMBER_DARK)
	for x in [-0.70,0.70]:
		_box(st,Vector3(x,1.12,z+0.02),Vector3(0.18,1.9,0.18),TIMBER_DARK)
	for y in [0.75,1.65]:
		_box(st,Vector3(-0.14,y,z+0.06),Vector3(0.86,0.09,0.04),IRON)
	_box(st,Vector3(0.38,1.2,z+0.09),Vector3(0.11,0.11,0.08),BRASS)
	_box(st,Vector3(0,0.10,z+0.30),Vector3(1.7,0.22,0.55),STONE.lightened(0.1))
	_box(st,Vector3(0,0.05,z+0.72),Vector3(2.0,0.12,0.42),STONE)
	# Little shingled porch hood over the door.
	for side in [-1.0,1.0]:
		var tilt:=Basis(Vector3.BACK,side*-0.45)
		_box(st,Vector3(side*0.47,2.62,z+0.28),Vector3(1.06,0.09,0.62),SLATE.darkened(0.08),tilt)
		_beam(st,Vector3(side*0.78,2.0,z),Vector3(side*0.78,2.38,z+0.45),0.10,TIMBER)

static func _window(st:SurfaceTool,lit:SurfaceTool,at:Transform3D,size:float)->void:
	var basis:=at.basis
	var o:=at.origin
	var tall:=size*1.08
	_box(lit,o+basis*Vector3(0,0,0.05),Vector3(size,tall,0.05),GLASS,basis)
	for y in [-1.0,1.0]:
		_box(st,o+basis*Vector3(0,y*(tall*0.5+0.05),0.09),Vector3(size+0.2,0.11,0.14),TIMBER_DARK,basis)
	for x in [-1.0,1.0]:
		_box(st,o+basis*Vector3(x*(size*0.5+0.045),0,0.09),Vector3(0.09,tall,0.14),TIMBER_DARK,basis)
		# Open shutters.
		_box(st,o+basis*Vector3(x*(size*0.5+0.25),0,0.08),Vector3(0.26,tall,0.07),Color("#3d5a4a"),basis)
		for y in [-0.28,0.28]:
			_box(st,o+basis*Vector3(x*(size*0.5+0.25),y*tall,0.125),Vector3(0.28,0.06,0.03),IRON,basis)
	_box(st,o+basis*Vector3(0,0,0.095),Vector3(0.05,tall,0.04),TIMBER_DARK,basis)
	_box(st,o+basis*Vector3(0,0,0.095),Vector3(size,0.05,0.04),TIMBER_DARK,basis)
	_box(st,o+basis*Vector3(0,-tall*0.5-0.13,0.14),Vector3(size+0.3,0.08,0.24),STONE,basis)

## Smith's shield hanging beside the door: red field, dark anvil.
static func _sign(st:SurfaceTool)->void:
	var at:=Vector3(1.12,2.35,D*0.5+0.17)
	_box(st,at,Vector3(0.52,0.46,0.07),BANNER)
	_tri(st,at+Vector3(-0.26,-0.23,0.035),at+Vector3(0,-0.48,0.035),at+Vector3(0.26,-0.23,0.035),BANNER)
	_box(st,at+Vector3(0,0.26,0.01),Vector3(0.62,0.07,0.1),BRASS)
	_box(st,at+Vector3(0,0.06,0.05),Vector3(0.34,0.09,0.04),PLASTER)
	_box(st,at+Vector3(0,-0.03,0.05),Vector3(0.14,0.10,0.04),PLASTER)
	_box(st,at+Vector3(0,-0.11,0.05),Vector3(0.24,0.07,0.04),PLASTER)

static func _barrel(st:SurfaceTool,at:Vector3,radius:float,height:float)->void:
	var sides:=10
	var bands:=[[0.0,0.84],[0.3,1.0],[0.7,1.0],[1.0,0.84]]
	for band in 3:
		var y0:float=bands[band][0]*height
		var y1:float=bands[band+1][0]*height
		var r0:float=bands[band][1]*radius
		var r1:float=bands[band+1][1]*radius
		for i in sides:
			var a:=TAU*i/sides
			var b:=TAU*(i+1)/sides
			var color:=PLANK if i%2==0 else PLANK.darkened(0.12)
			_quad(st,at+Vector3(cos(b)*r0,y0,sin(b)*r0),at+Vector3(cos(a)*r0,y0,sin(a)*r0),
				at+Vector3(cos(a)*r1,y1,sin(a)*r1),at+Vector3(cos(b)*r1,y1,sin(b)*r1),color)
	for i in sides:
		var a:=TAU*i/sides
		var b:=TAU*(i+1)/sides
		_tri(st,at+Vector3(0,height,0),at+Vector3(cos(b)*radius*0.84,height,sin(b)*radius*0.84),
			at+Vector3(cos(a)*radius*0.84,height,sin(a)*radius*0.84),TIMBER)
		for y in [0.2,0.8]:
			var mid:=(a+b)*0.5
			_box(st,at+Vector3(cos(mid),0,sin(mid))*radius*0.97+Vector3.UP*height*y,
				Vector3(0.04,0.06,TAU*radius/sides+0.02),IRON,Basis(Vector3.UP,-mid))
