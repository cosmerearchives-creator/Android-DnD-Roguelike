extends CharacterBody3D
## Practice target built in code to match the hub's portal and notice shrine:
## stone footing with a bronze band, oak post and crossbar, padded canvas torso
## with a painted target, and a strapped canvas head. The supplied
## straw_training_dummy.glb stays in assets/hub_v1 as an untouched backup.
## Hits tilt the whole upper body on a spring, flash the padding and shed straw.
const STONE:=Color("#667074")
const BRONZE:=Color("#cfad67")
const OAK:=Color("#5a4128")
const CANVAS:=Color("#b39a6c")
const ROPE:=Color("#6e5536")
const LEATHER:=Color("#3d2b20")
const TARGET_RED:=Color("#a8322b")
const TARGET_CREAM:=Color("#e8dcc0")
const STRAW:=Color("#d8bf6a")
const WOBBLE_SECONDS:=1.4

var hit_count:=0
var last_damage:=0
var pivot:Node3D
var padding:StandardMaterial3D
var wobble_axis:=Vector3.RIGHT
var wobble_amplitude:=0.0
var wobble_elapsed:=WOBBLE_SECONDS

func _ready()->void:
	collision_layer=2
	collision_mask=1
	var visual:=Node3D.new()
	visual.name="CharacterVisual"
	add_child(visual)
	_build(visual)
	var collider:=CollisionShape3D.new()
	var capsule:=CapsuleShape3D.new()
	capsule.radius=0.47
	capsule.height=1.85
	collider.shape=capsule
	collider.position.y=0.925
	add_child(collider)
	set_process(false)

func _mat(color:Color,rough:float=0.85)->StandardMaterial3D:
	var m:=StandardMaterial3D.new()
	m.albedo_color=color
	m.roughness=rough
	return m

func _part(parent:Node3D,name:String,mesh:Mesh,mat:Material,at:Vector3,angles:=Vector3.ZERO)->MeshInstance3D:
	var node:=MeshInstance3D.new()
	node.name=name
	node.mesh=mesh
	node.material_override=mat
	node.position=at
	node.rotation_degrees=angles
	parent.add_child(node)
	return node

func _cyl(radius:float,height:float,sides:int=12,top:float=-1.0)->CylinderMesh:
	var c:=CylinderMesh.new()
	c.bottom_radius=radius
	c.top_radius=radius if top<0.0 else top
	c.height=height
	c.radial_segments=sides
	c.rings=1
	return c

func _ring(outer:float,inner:float)->TorusMesh:
	var t:=TorusMesh.new()
	t.outer_radius=outer
	t.inner_radius=inner
	t.rings=24
	t.ring_segments=6
	return t

func _build(root:Node3D)->void:
	var stone:=_mat(STONE)
	var bronze:=_mat(BRONZE,0.4)
	bronze.metallic=0.6
	var oak:=_mat(OAK)
	var rope:=_mat(ROPE)
	var leather:=_mat(LEATHER,0.7)
	padding=_mat(CANVAS)
	var red:=_mat(TARGET_RED)
	var cream:=_mat(TARGET_CREAM)
	# Footing stays planted; everything above it tilts on the pivot.
	_part(root,"DummyStoneFooting",_cyl(0.52,0.20,8,0.46),stone,Vector3(0,0.10,0))
	_part(root,"DummyBronzeBand",_ring(0.47,0.43),bronze,Vector3(0,0.205,0))
	pivot=Node3D.new()
	pivot.name="DummyWobblePivot"
	pivot.position=Vector3(0,0.21,0)
	root.add_child(pivot)
	_part(pivot,"DummyOakPost",_cyl(0.075,1.30,10,0.065),oak,Vector3(0,0.65,0))
	_part(pivot,"DummyPostCollar",_cyl(0.11,0.06,10),bronze,Vector3(0,0.30,0))
	# Padded canvas torso with rope lashings.
	_part(pivot,"DummyPaddedTorso",_cyl(0.30,0.62,14,0.27),padding,Vector3(0,0.95,0))
	for y in [0.68,0.95,1.22]:
		_part(pivot,"DummyRopeLashing",_ring(0.315 if y<1.0 else 0.29,0.28 if y<1.0 else 0.255),rope,Vector3(0,y,0))
	# Painted target on the front (+Z) of the torso.
	var face:=Node3D.new()
	face.name="DummyTargetFace"
	face.position=Vector3(0,0.98,0.286)
	face.rotation_degrees=Vector3(90,0,0)
	pivot.add_child(face)
	var rings:=[[0.21,cream],[0.155,red],[0.10,cream],[0.048,red]]
	for i in rings.size():
		_part(face,"DummyTargetRing",_cyl(float(rings[i][0]),0.012,20),rings[i][1],Vector3(0,0.006*float(i),0))
	# Oak crossbar with padded fists.
	_part(pivot,"DummyCrossbar",BoxMesh.new(),oak,Vector3(0,1.10,0)).scale=Vector3(1.10,0.075,0.075)
	for side in [-1.0,1.0]:
		_part(pivot,"DummyPaddedFist",_cyl(0.095,0.17,10),padding,Vector3(side*0.58,1.10,0),Vector3(0,0,90))
		_part(pivot,"DummyFistStrap",_ring(0.10,0.085),leather,Vector3(side*0.58,1.10,0),Vector3(0,0,90))
	# Canvas head with a leather strap and bronze rivet.
	var head:=SphereMesh.new()
	head.radius=0.165
	head.height=0.33
	head.radial_segments=14
	head.rings=8
	_part(pivot,"DummyCanvasHead",head,padding,Vector3(0,1.47,0))
	_part(pivot,"DummyHeadStrap",_ring(0.17,0.155),leather,Vector3(0,1.47,0),Vector3(0,0,90))
	var rivet:=SphereMesh.new()
	rivet.radius=0.028
	rivet.height=0.056
	_part(pivot,"DummyBronzeRivet",rivet,bronze,Vector3(0,1.47,0.165))

func react_to_hit(from:Vector3,damage:int)->void:
	hit_count+=1
	last_damage=damage
	var away:Vector3=global_position-from
	away.y=0.0
	if away.length_squared()<0.0001:away=Vector3.FORWARD
	# Tilt about the horizontal axis perpendicular to the blow, in local space.
	wobble_axis=(global_basis.inverse()*Vector3.UP.cross(away.normalized())).normalized()
	wobble_amplitude=clampf(0.10+float(damage)*0.008+wobble_amplitude*0.25,0.10,0.26)
	wobble_elapsed=0.0
	set_process(true)
	_flash()
	_shed_straw(away.normalized())

func _process(delta:float)->void:
	wobble_elapsed+=delta
	if wobble_elapsed>=WOBBLE_SECONDS:
		pivot.transform.basis=Basis.IDENTITY
		wobble_amplitude=0.0
		set_process(false)
		return
	var angle:float=wobble_amplitude*sin(wobble_elapsed*16.0)*exp(-wobble_elapsed*4.2)
	pivot.transform.basis=Basis(wobble_axis,angle)

func _flash()->void:
	if padding==null:return
	padding.emission_enabled=true
	padding.emission=Color("#ffe2b0")
	padding.emission_energy_multiplier=1.2
	var tween:=create_tween()
	tween.tween_property(padding,"emission_energy_multiplier",0.0,0.25)
	tween.tween_callback(func():padding.emission_enabled=false)

func _shed_straw(away:Vector3)->void:
	var straw:=StandardMaterial3D.new()
	straw.albedo_color=STRAW
	straw.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
	var stalk:=BoxMesh.new()
	stalk.size=Vector3(0.012,0.012,0.11)
	var origin:Vector3=pivot.position+Vector3(0,1.0,0)
	for i in 7:
		var bit:=MeshInstance3D.new()
		bit.mesh=stalk
		bit.material_override=straw
		bit.position=origin
		bit.rotation=Vector3(randf()*TAU,randf()*TAU,0)
		$CharacterVisual.add_child(bit)
		var spread:=(global_basis.inverse()*away)*randf_range(0.25,0.55)+Vector3(randf_range(-0.3,0.3),randf_range(0.1,0.35),randf_range(-0.3,0.3))
		var tween:=create_tween()
		tween.tween_property(bit,"position",origin+spread,0.22).set_ease(Tween.EASE_OUT)
		tween.tween_property(bit,"position",origin+spread*1.2-Vector3(0,0.9,0),0.45).set_ease(Tween.EASE_IN)
		tween.parallel().tween_property(bit,"rotation",bit.rotation+Vector3(3.0,2.0,0),0.45)
		tween.parallel().tween_property(straw,"albedo_color:a",0.0,0.45)
		tween.tween_callback(bit.queue_free)
