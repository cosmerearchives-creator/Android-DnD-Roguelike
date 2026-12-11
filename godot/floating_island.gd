@tool
extends Node3D
## Turns the hub into a floating island: grass on top, rocky cliffs hanging
## below, a starry sky, and an invisible rail so nobody walks off.
const KIT:=preload("res://generated_house.gd")
const GRASS:=preload("res://shared_hub_grass_material.gd")
@export var centre:=Vector2(0,-11)
@export var radius:=Vector2(74,70)
var _sky_set:=false

## The island's edge in the direction `angle`.
func edge(angle:float)->Vector2:
	var c:=cos(angle)
	var s:=sin(angle)
	var wobble:=1.0+0.035*sin(angle*7.0+1.3)+0.025*sin(angle*13.0)
	return centre+Vector2(signf(c)*pow(absf(c),0.62)*radius.x,signf(s)*pow(absf(s),0.62)*radius.y)*wobble

func _ready()->void:
	var rng:=RandomNumberGenerator.new()
	rng.seed=7
	var steps:=72
	var rim:Array[Vector2]=[]
	for i in steps:rim.append(edge(TAU*i/steps))
	# Grass top.
	var top:=SurfaceTool.new()
	top.begin(Mesh.PRIMITIVE_TRIANGLES)
	top.set_normal(Vector3.UP)
	var span:=radius*2.2
	for i in steps:
		for p in [centre,rim[i],rim[(i+1)%steps]]:
			top.set_uv((p-centre)/span+Vector2(0.5,0.5))
			top.add_vertex(Vector3(p.x,-0.05,p.y))
	var grass:=MeshInstance3D.new()
	grass.mesh=top.commit()
	var turf:Material=GRASS.make(span)
	if turf is BaseMaterial3D:turf.cull_mode=BaseMaterial3D.CULL_DISABLED
	grass.material_override=turf
	add_child(grass,false,Node.INTERNAL_MODE_FRONT)
	# Hanging rock, in rings that shrink as they go down.
	var rings:Array=[]
	for level in [[1.0,0.0,0.0],[1.005,-1.6,0.8],[0.985,-11.0,4.0],[0.9,-20.0,8.0],[0.6,-30.0,10.0],[0.22,-42.0,8.0]]:
		var ring:Array[Vector3]=[]
		for i in steps:
			var p:Vector2=centre+(rim[i]-centre)*(level[0]+(rng.randf_range(-0.035,0.025) if level[1]<0.0 else 0.0))
			var drop:float=level[1]-rng.randf()*level[2]*(1.6 if i%5==0 else 0.7)
			ring.append(Vector3(p.x,drop if level[1]<0.0 else -0.06,p.y))
		rings.append(ring)
	var rock:=SurfaceTool.new()
	rock.begin(Mesh.PRIMITIVE_TRIANGLES)
	var colours:=[Color("#3f4a2a"),Color("#4d464c"),Color("#40394a"),Color("#382c4b"),Color("#4a2d75")]
	for r in rings.size()-1:
		for i in steps:
			var j:=(i+1)%steps
			var a:Vector3=rings[r][i]
			var b:Vector3=rings[r][j]
			var c:Vector3=rings[r+1][j]
			var d:Vector3=rings[r+1][i]
			KIT._tri(rock,a,b,c,KIT._shade(colours[r],rng,0.2))
			KIT._tri(rock,a,c,d,KIT._shade(colours[r],rng,0.2))
	var point:=Vector3(centre.x,-56,centre.y)
	for i in steps:KIT._tri(rock,rings[-1][i],rings[-1][(i+1)%steps],point,KIT._shade(Color("#6b3aab"),rng,0.2))
	# A few loose rocks drifting nearby.
	for n in 16:
		var angle:=rng.randf()*TAU
		var p:Vector2=centre+(edge(angle)-centre)*rng.randf_range(1.12,1.35)
		var at:=Vector3(p.x,rng.randf_range(-24,-3),p.y)
		var size:=rng.randf_range(1.2,3.6)
		KIT._box(rock,at,Vector3(size,size*0.8,size),KIT._shade(Color("#453d50"),rng,0.15),Basis.from_euler(Vector3(rng.randf(),rng.randf()*3,rng.randf())))
	var mesh:=rock.commit()
	var stone:=StandardMaterial3D.new()
	stone.vertex_color_use_as_albedo=true
	stone.vertex_color_is_srgb=true
	stone.roughness=0.95
	stone.cull_mode=BaseMaterial3D.CULL_DISABLED
	mesh.surface_set_material(0,stone)
	var cliffs:=MeshInstance3D.new()
	cliffs.mesh=mesh
	add_child(cliffs,false,Node.INTERNAL_MODE_FRONT)
	if Engine.is_editor_hint():
		set_process(false)
		return
	var rail:=StaticBody3D.new()
	add_child(rail)
	for i in steps:
		var a:Vector2=centre+(rim[i]-centre)*0.975
		var b:Vector2=centre+(rim[(i+1)%steps]-centre)*0.975
		var shape:=CollisionShape3D.new()
		var box:=BoxShape3D.new()
		box.size=Vector3(a.distance_to(b)+0.6,8,0.5)
		shape.shape=box
		shape.position=Vector3((a.x+b.x)*0.5,4,(a.y+b.y)*0.5)
		shape.rotation.y=-(b-a).angle()
		rail.add_child(shape)

## In the game, swap the endless grass for open space around the island.
func _process(_delta:float)->void:
	var node:Node=get_parent()
	while node!=null and not node.get("player") is Node3D:node=node.get_parent()
	if node==null:return
	var tiles:Node=node.get_node_or_null("GroundTileStream")
	if tiles!=null:tiles.set("visible",false)
	var hub:Node=get_parent()
	while hub!=null and not hub.has_node("GeneratedGrassGround"):hub=hub.get_parent()
	if hub!=null:
		(hub.get_node("GeneratedGrassGround") as Node3D).hide()
		# The old far-off boundary fence would float in the sky.
		var fence:Node3D=hub.get_node_or_null("BoundaryFence_400TilesPerSide")
		if fence!=null:fence.hide()
	var env:WorldEnvironment=node.get("_world_environment")
	if env==null:return
	if not _sky_set:
		_sky_set=true
		env.environment.sky=space_sky()
		env.environment.background_mode=Environment.BG_SKY
	if tiles!=null:set_process(false)

static func space_sky()->Sky:
	var shader:=Shader.new()
	shader.code="""shader_type sky;
float hash(vec3 p){return fract(sin(dot(p,vec3(12.9898,78.233,37.719)))*43758.5453);}
void sky(){
	vec3 d=normalize(EYEDIR);
	float cloud=0.5+0.5*sin(d.x*3.1+sin(d.z*4.3)*1.7+d.y*2.2);
	cloud*=0.5+0.5*sin(d.z*5.7-d.x*2.3+sin(d.y*6.1));
	vec3 col=mix(vec3(0.025,0.02,0.07),vec3(0.16,0.06,0.30),cloud);
	vec3 cell=floor(d*420.0);
	if(hash(cell)>0.9965) col+=vec3(0.7,0.75,1.0)*hash(cell+1.0);
	COLOR=col;
}"""
	var material:=ShaderMaterial.new()
	material.shader=shader
	var sky:=Sky.new()
	sky.sky_material=material
	return sky
