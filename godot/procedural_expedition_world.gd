extends Node3D
## Eclipsed Wilds: 2,048m square all-original Godot mesh/instancing showcase.
## Terrain, trees, rocks, grasses, river and ruins are generated from code;
## only the existing user-supplied playable character is reused by world.gd.
const DATA=preload("res://procedural_expedition_data.gd")
const QUALITY=preload("res://phone_quality.gd")
const CHUNK:float=64.0
var game:Node3D
var chunks:Dictionary={}
var queue:Array[Vector2i]=[]
var queued:Dictionary={}
var center:Vector2i=Vector2i(999,999)
var pc_high:bool=false
var grass_enabled:bool=true
var load_radius:int=1
var keep_radius:int=2
var terrain_material:ShaderMaterial
var grass_material:ShaderMaterial
var water_material:ShaderMaterial
var stone_material:ShaderMaterial
var bark_material:StandardMaterial3D
var canopy_material:StandardMaterial3D
var rock_material:StandardMaterial3D
var crystal_material:StandardMaterial3D
var trunk_mesh:CylinderMesh
var foliage_mesh:CylinderMesh
var broadleaf_mesh:SphereMesh
var rock_mesh:SphereMesh
var fern_mesh:ArrayMesh
var crystal_mesh:CylinderMesh
var _river:MeshInstance3D
var landmarks:Dictionary={}
var generated_count:int=0
var peak_chunk_count:int=0
var active_grass_instances:int=0
var active_tree_count:int=0

func _ready()->void:
    name="EclipsedWildsProceduralTerrain"
    pc_high=not QUALITY.is_phone()
    grass_enabled=QUALITY.uses_3d_grass_tile()
    load_radius=clampi(ceili(game.draw_distance_m/32.0),2,4) if pc_high else clampi(ceili(game.draw_distance_m/44.0),1,2)
    keep_radius=load_radius+1
    terrain_material=ShaderMaterial.new()
    terrain_material.shader=preload("res://procedural_expedition_terrain.gdshader")
    stone_material=ShaderMaterial.new()
    stone_material.shader=preload("res://procedural_expedition_stone.gdshader")
    water_material=ShaderMaterial.new()
    water_material.shader=preload("res://procedural_expedition_water.gdshader")
    grass_material=ShaderMaterial.new()
    grass_material.shader=preload("res://procedural_expedition_grass.gdshader")
    _make_shared_meshes()
    _configure_sky()
    _make_world_bounds()
    _make_river()
    _create_fixed_landmarks()
    _update_chunk_queue(true)
    print("EXPEDITION_WORLD_READY meters=2048 terrain_source=procedural pc_high=",pc_high,
        " grass=",grass_enabled," active_radius=",load_radius," starter_chunks=",chunks.size())

func _material(color:Color,roughness:float=0.95,emissive:bool=false)->StandardMaterial3D:
    var m:=StandardMaterial3D.new()
    m.albedo_color=color
    m.roughness=roughness
    if emissive:
        m.emission_enabled=true
        m.emission=color
        m.emission_energy_multiplier=1.8
    return m

func _make_shared_meshes()->void:
    bark_material=_material(Color("#51453e"))
    canopy_material=_material(Color.WHITE)
    canopy_material.vertex_color_use_as_albedo=true
    rock_material=_material(Color("#415354"))
    crystal_material=_material(Color("#6bcdd2"),0.22,true)
    trunk_mesh=CylinderMesh.new()
    trunk_mesh.top_radius=0.13
    trunk_mesh.bottom_radius=0.22
    trunk_mesh.height=1.0
    trunk_mesh.radial_segments=7
    foliage_mesh=CylinderMesh.new()
    foliage_mesh.top_radius=0.04
    foliage_mesh.bottom_radius=1.0
    foliage_mesh.height=1.0
    foliage_mesh.radial_segments=8
    broadleaf_mesh=SphereMesh.new()
    broadleaf_mesh.radius=1.0
    broadleaf_mesh.height=2.0
    broadleaf_mesh.radial_segments=12
    broadleaf_mesh.rings=7
    rock_mesh=SphereMesh.new()
    rock_mesh.radius=1.0
    rock_mesh.height=2.0
    rock_mesh.radial_segments=9
    rock_mesh.rings=5
    crystal_mesh=CylinderMesh.new()
    crystal_mesh.top_radius=0.03
    crystal_mesh.bottom_radius=0.52
    crystal_mesh.height=1.0
    crystal_mesh.radial_segments=6
    fern_mesh=_make_blade_mesh()

func _make_blade_mesh()->ArrayMesh:
    var verts:=PackedVector3Array()
    var norms:=PackedVector3Array()
    var uvs:=PackedVector2Array()
    var cols:=PackedColorArray()
    for petal in 3:
        var angle:float=float(petal)*TAU/3.0
        var d:=Vector3(cos(angle),0.0,sin(angle))
        var left:Vector3=-d*0.051
        var right:Vector3=d*0.051
        var tip:=Vector3(d.z*0.096,0.47,-d.x*0.096)
        for point in [left,right,tip]:
            verts.append(point)
            norms.append(Vector3(d.z,0.45,-d.x).normalized())
            uvs.append(Vector2(0.25 if point==left else 0.75 if point==right else 0.5,1.0 if point==tip else 0.0))
            cols.append(Color(0.4+float(petal)*0.22,0,0))
    var arrays:Array=[]
    arrays.resize(Mesh.ARRAY_MAX)
    arrays[Mesh.ARRAY_VERTEX]=verts
    arrays[Mesh.ARRAY_NORMAL]=norms
    arrays[Mesh.ARRAY_TEX_UV]=uvs
    arrays[Mesh.ARRAY_COLOR]=cols
    var mesh:=ArrayMesh.new()
    mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
    return mesh

func _configure_sky()->void:
    # Compatibility renderer can show a procedurally generated sunrise sky.
    var sky_mat:=ProceduralSkyMaterial.new()
    sky_mat.sky_top_color=Color("#142137")
    sky_mat.sky_horizon_color=Color("#526a7a")
    sky_mat.ground_horizon_color=Color("#435565")
    sky_mat.ground_bottom_color=Color("#202938")
    sky_mat.sun_angle_max=24.0
    var sky:=Sky.new()
    sky.sky_material=sky_mat
    var environment:Environment=game._world_environment.environment
    environment.background_mode=Environment.BG_SKY
    environment.sky=sky
    environment.ambient_light_source=Environment.AMBIENT_SOURCE_SKY
    environment.ambient_light_energy=0.62
    environment.reflected_light_source=Environment.REFLECTION_SOURCE_BG
    environment.tonemap_mode=Environment.TONE_MAPPER_FILMIC
    environment.fog_enabled=true
    environment.fog_light_color=Color("#455b68")
    environment.fog_density=0.0021 if pc_high else 0.0041
    game._sun.rotation_degrees=Vector3(-42,-54,0)
    game._sun.light_color=Color("#f4d4b8")
    game._sun.light_energy=0.96
    game._sun.shadow_enabled=pc_high

func _make_world_bounds()->void:
    # Prevent walking off the generated 2 km terrain, using only four
    # lightweight physics shapes rather than a perimeter of thousands.
    for side in [-1.0,1.0]:
        for axis in ["x","z"]:
            var body:=StaticBody3D.new()
            body.name="WorldBoundary_%s_%d" % [axis,int(side)]
            var collision:=CollisionShape3D.new()
            var shape:=BoxShape3D.new()
            shape.size=Vector3(5.0,160.0,2058.0) if axis=="x" else Vector3(2058.0,160.0,5.0)
            collision.shape=shape
            body.position=Vector3(side*DATA.HALF,0,0) if axis=="x" else Vector3(0,0,side*DATA.HALF)
            body.add_child(collision)
            add_child(body)

func _make_river()->void:
    var vertices:=PackedVector3Array()
    var normals:=PackedVector3Array()
    var uv:=PackedVector2Array()
    var indices:=PackedInt32Array()
    var segment_count:int=128
    for i in range(segment_count+1):
        var z:float=-DATA.HALF+float(i)*2.0*DATA.HALF/float(segment_count)
        var x:float=DATA.river_x(z)
        for side in [-1.0,1.0]:
            vertices.append(Vector3(x+side*13.0,-1.5,z))
            normals.append(Vector3.UP)
            uv.append(Vector2(float(i)*0.4,side))
    for i in segment_count:
        var a:int=i*2
        indices.append_array(PackedInt32Array([a,a+2,a+1,a+1,a+2,a+3]))
    var arrays:Array=[]
    arrays.resize(Mesh.ARRAY_MAX)
    arrays[Mesh.ARRAY_VERTEX]=vertices
    arrays[Mesh.ARRAY_NORMAL]=normals
    arrays[Mesh.ARRAY_TEX_UV]=uv
    arrays[Mesh.ARRAY_INDEX]=indices
    var mesh:=ArrayMesh.new()
    mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
    _river=MeshInstance3D.new()
    _river.name="GeneratedSilverRiver"
    _river.mesh=mesh
    _river.material_override=water_material
    _river.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    add_child(_river)

func _create_fixed_landmarks()->void:
    var helper=preload("res://procedural_expedition_landmarks.gd")
    var fixed:Array[Dictionary]=[
        {"name":"ReturnPortal","kind":"portal","pos":Vector2(0.0,0.0)},
        {"name":"SunkenMoonArch","kind":"arch","pos":Vector2(66.0,-86.0)},
        {"name":"RuinedObservatory","kind":"observatory","pos":Vector2(-180.0,-178.0)},
        {"name":"ThornspireCircle","kind":"circle","pos":Vector2(-228.0,222.0)},
        {"name":"MistfallSanctuary","kind":"sanctuary","pos":Vector2(98.0,365.0)}
    ]
    for point in fixed:
        landmarks[str(point.name)]=point
    for id in landmarks.keys():
        if id=="ReturnPortal":
            var entry:Dictionary=landmarks[id]
            var at:Vector2=entry.pos
            var node:Node3D=helper.create(str(entry.kind),pc_high)
            node.name=id
            node.position=Vector3(at.x,DATA.height_at(at.x,at.y),at.y)
            add_child(node)
            entry["node"]=node
            landmarks[id]=entry
    _update_landmarks()

func _update_landmarks()->void:
    if not is_instance_valid(game.player):return
    var helper=preload("res://procedural_expedition_landmarks.gd")
    var player2:=Vector2(game.player.position.x,game.player.position.z)
    var view:float=(330.0 if pc_high else maxf(96.0,game.draw_distance_m+30.0))
    for id in landmarks.keys():
        if id=="ReturnPortal":continue
        var entry:Dictionary=landmarks[id]
        var at:Vector2=entry.pos
        var present:Node3D=entry.get("node",null) as Node3D
        if at.distance_to(player2)<view and not is_instance_valid(present):
            var node:Node3D=helper.create(str(entry.kind),pc_high)
            node.name=id
            node.position=Vector3(at.x,DATA.height_at(at.x,at.y),at.y)
            add_child(node)
            entry["node"]=node
            landmarks[id]=entry
        elif at.distance_to(player2)>view+95.0 and is_instance_valid(present):
            present.queue_free()
            entry.erase("node")
            landmarks[id]=entry

func _chunk_distance(key:Vector2i,origin:Vector2i)->int:
    return absi(key.x-origin.x)+absi(key.y-origin.y)

func _update_chunk_queue(force:bool=false)->void:
    if not is_instance_valid(game.player):return
    var next:Vector2i=DATA.chunk_at(game.player.position)
    if not force and next==center:return
    center=next
    for old in chunks.keys():
        var key:Vector2i=old
        if maxi(absi(key.x-center.x),absi(key.y-center.y))>keep_radius:
            var old_node=chunks[old] as Node3D
            if is_instance_valid(old_node):old_node.queue_free()
            chunks.erase(old)
    queue.clear()
    queued.clear()
    for dz in range(-load_radius,load_radius+1):
        for dx in range(-load_radius,load_radius+1):
            var key:Vector2i=center+Vector2i(dx,dz)
            if absf(float(key.x)*CHUNK)>DATA.HALF or absf(float(key.y)*CHUNK)>DATA.HALF:continue
            if chunks.has(key):continue
            queue.append(key)
            queued[key]=true
    queue.sort_custom(func(a:Vector2i,b:Vector2i)->bool:return _chunk_distance(a,center)<_chunk_distance(b,center))
    # A collision tile under the player exists before the first physics frame.
    if not chunks.has(center):
        _create_chunk(center)

func _create_chunk(key:Vector2i)->void:
    if chunks.has(key):return
    var origin:=Vector2(float(key.x)*CHUNK,float(key.y)*CHUNK)
    var step:float=2.0 if pc_high and _chunk_distance(key,center)<=1 else 4.0
    var count:int=roundi(CHUNK/step)
    var verts:=PackedVector3Array()
    var norms:=PackedVector3Array()
    var cols:=PackedColorArray()
    var uv:=PackedVector2Array()
    var indices:=PackedInt32Array()
    for z in range(count+1):
        for x in range(count+1):
            var wx:float=origin.x+float(x)*step
            var wz:float=origin.y+float(z)*step
            var h:float=DATA.height_at(wx,wz)
            var slope:float=DATA.slope_at(wx,wz)
            var normal:Vector3=Vector3(-(DATA.height_at(wx+1.0,wz)-DATA.height_at(wx-1.0,wz))*0.5,
                1.0,-(DATA.height_at(wx,wz+1.0)-DATA.height_at(wx,wz-1.0))*0.5).normalized()
            verts.append(Vector3(float(x)*step,h,float(z)*step))
            norms.append(normal)
            cols.append(Color(DATA.moisture_at(wx,wz),minf(1.0,slope),clampf((h+8.0)/32.0,0.0,1.0)))
            uv.append(Vector2(wx,wz)*0.12)
    for z in count:
        for x in count:
            var a:int=z*(count+1)+x
            var b:int=a+1
            var c:int=a+count+1
            var dd:int=c+1
            # Godot 4 front-facing triangles use this winding for +Y.
            indices.append_array(PackedInt32Array([a,b,c,b,dd,c]))
    var arrays:Array=[]
    arrays.resize(Mesh.ARRAY_MAX)
    arrays[Mesh.ARRAY_VERTEX]=verts
    arrays[Mesh.ARRAY_NORMAL]=norms
    arrays[Mesh.ARRAY_COLOR]=cols
    arrays[Mesh.ARRAY_TEX_UV]=uv
    arrays[Mesh.ARRAY_INDEX]=indices
    var mesh:=ArrayMesh.new()
    mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
    var node:=Node3D.new()
    node.name="ProceduralChunk_%d_%d" % [key.x,key.y]
    node.position=Vector3(origin.x,0.0,origin.y)
    add_child(node)
    var ground:=MeshInstance3D.new()
    ground.name="GeneratedMountainTerrain"
    ground.mesh=mesh
    ground.material_override=terrain_material
    node.add_child(ground)
    var physics:=StaticBody3D.new()
    physics.name="TerrainCollider"
    node.add_child(physics)
    var collision:=CollisionShape3D.new()
    collision.shape=mesh.create_trimesh_shape()
    physics.add_child(collision)
    _populate_chunk(node,key,origin)
    chunks[key]=node
    queued.erase(key)
    generated_count+=1
    peak_chunk_count=maxi(peak_chunk_count,chunks.size())

func _make_instanced(node:Node3D,which:String,mesh:Mesh,material:Material,
        transforms:Array[Transform3D],colors:Array[Color]=[],wind_data:Array[Color]=[])->void:
    if transforms.is_empty():return
    var mm:=MultiMesh.new()
    mm.transform_format=MultiMesh.TRANSFORM_3D
    mm.use_colors=not colors.is_empty()
    mm.use_custom_data=not wind_data.is_empty()
    mm.mesh=mesh
    mm.instance_count=transforms.size()
    for i in transforms.size():
        mm.set_instance_transform(i,transforms[i])
        if not colors.is_empty():mm.set_instance_color(i,colors[i])
        if not wind_data.is_empty():mm.set_instance_custom_data(i,wind_data[i])
    var instance:=MultiMeshInstance3D.new()
    instance.name=which
    instance.multimesh=mm
    instance.material_override=material
    instance.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF if which=="WindGrass" else GeometryInstance3D.SHADOW_CASTING_SETTING_ON
    node.add_child(instance)

func _populate_chunk(node:Node3D,key:Vector2i,origin:Vector2)->void:
    var rng:=RandomNumberGenerator.new()
    rng.seed=int(abs(key.x*202499+key.y*95561+DATA.SEED))
    var trunks:Array[Transform3D]=[]
    var canopy:Array[Transform3D]=[]
    var leaf_colors:Array[Color]=[]
    var broadleaf:Array[Transform3D]=[]
    var broad_colors:Array[Color]=[]
    var rocks:Array[Transform3D]=[]
    var crystals:Array[Transform3D]=[]
    var grass:Array[Transform3D]=[]
    var wind:Array[Color]=[]
    var amount:int=40 if pc_high else 16
    for i in amount:
        var px:float=origin.x+rng.randf_range(0.5,CHUNK-0.5)
        var pz:float=origin.y+rng.randf_range(0.5,CHUNK-0.5)
        if rng.randf()>DATA.tree_probability(px,pz):continue
        var tree_height:float=rng.randf_range(5.6,11.0)
        var base_y:float=DATA.height_at(px,pz)
        var thickness:float=rng.randf_range(0.8,1.35)
        var trunk_scale:=Vector3(thickness,tree_height*0.74,thickness)
        trunks.append(Transform3D(Basis.IDENTITY.scaled(trunk_scale),
            Vector3(px-origin.x,base_y+tree_height*0.37,pz-origin.y)))
        var species:float=rng.randf()
        var green:Color=Color("#284a41").lerp(Color("#5e8a6c"),rng.randf())
        if species>0.70:
            var autumn:Color=Color("#956c56").lerp(Color("#a9a372"),rng.randf())
            if species>0.90:autumn=Color("#3d6c71").lerp(Color("#78a3a1"),rng.randf())
            for head in 3:
                var offset:float=float(head)-1.0
                var sphere_width:float=tree_height*(0.25 if head==0 else 0.21)
                var basis:=Basis(Vector3.UP,rng.randf()*TAU).scaled(
                    Vector3(sphere_width,tree_height*0.20,sphere_width))
                broadleaf.append(Transform3D(basis,Vector3(px-origin.x+offset*tree_height*0.12,
                    base_y+tree_height*(0.80+0.025*float(head)),pz-origin.y+tree_height*0.09*offset)))
                broad_colors.append(autumn.lightened(float(head)*0.035))
        else:
            for tier in 3:
                var s:float=1.0-float(tier)*0.20
                var radius:float=tree_height*0.28*s
                var vertical:float=tree_height*0.41*s
                var basis:=Basis(Vector3.UP,rng.randf()*TAU).scaled(Vector3(radius,vertical,radius))
                canopy.append(Transform3D(basis,Vector3(px-origin.x,
                    base_y+tree_height*(0.59+float(tier)*0.15),pz-origin.y)))
                leaf_colors.append(green.lightened(float(tier)*0.045))
    var rock_attempts:int=45 if pc_high else 16
    for i in rock_attempts:
        var px:float=origin.x+rng.randf_range(0.0,CHUNK)
        var pz:float=origin.y+rng.randf_range(0.0,CHUNK)
        if Vector2(px,pz).length()<20.0:continue
        var scale:float=rng.randf_range(0.35,2.4)
        if rng.randf()<0.72:
            rocks.append(Transform3D(Basis(Vector3.UP,rng.randf()*TAU).scaled(
                Vector3(scale,scale*rng.randf_range(0.35,0.8),scale*1.17)),
                Vector3(px-origin.x,DATA.height_at(px,pz)+scale*0.13,pz-origin.y)))
        elif rng.randf()<0.2:
            crystals.append(Transform3D(Basis(Vector3.UP,rng.randf()*TAU).scaled(
                Vector3(scale*0.45,scale*2.4,scale*0.45)),
                Vector3(px-origin.x,DATA.height_at(px,pz)+scale*1.2,pz-origin.y)))
    if grass_enabled:
        var quantity:int=2500 if pc_high else (650 if QUALITY.current() in [QUALITY.QUALITY,QUALITY.BALANCED] else 340)
        for i in quantity:
            var px:float=origin.x+rng.randf_range(0,CHUNK)
            var pz:float=origin.y+rng.randf_range(0,CHUNK)
            if DATA.is_water(px,pz) or DATA.slope_at(px,pz)>0.7:continue
            if Vector2(px,pz).length()<8.5:continue
            var width:float=rng.randf_range(0.6,1.5)
            var tall:float=rng.randf_range(0.6,1.1)
            grass.append(Transform3D(Basis(Vector3.UP,rng.randf()*TAU).scaled(
                Vector3(width,tall,width)),Vector3(px-origin.x,DATA.height_at(px,pz)+0.04,pz-origin.y)))
            wind.append(Color(rng.randf(),rng.randf(),0.0,1.0))
    _make_instanced(node,"ForestTrunks",trunk_mesh,bark_material,trunks)
    _make_instanced(node,"LayeredTreeCrowns",foliage_mesh,canopy_material,canopy,leaf_colors)
    _make_instanced(node,"GeneratedSilverleafCrowns",broadleaf_mesh,canopy_material,broadleaf,broad_colors)
    _make_instanced(node,"GeneratedBasaltOutcrops",rock_mesh,stone_material,rocks)
    _make_instanced(node,"RunicCrystalClusters",crystal_mesh,crystal_material,crystals)
    if grass_enabled:_make_instanced(node,"WindGrass",fern_mesh,grass_material,grass,[],wind)
    active_grass_instances+=grass.size()
    active_tree_count+=trunks.size()

func _process(_dt:float)->void:
    if not is_instance_valid(game) or not is_instance_valid(game.player):return
    var current:Vector2i=DATA.chunk_at(game.player.global_position)
    if current!=center:
        _update_chunk_queue()
        _update_landmarks()
    var budget:int=2 if pc_high else 1
    for i in budget:
        if queue.is_empty():break
        var key:Vector2i=queue.pop_front()
        if not chunks.has(key):_create_chunk(key)
    # Show the terrain queue's progress in the loading overlay without
    # blocking the first playable frame on the entire 2 km continent.
    if ForestLoading.visible and game.procedural_expedition_mode:
        var completed:int=chunks.size()
        var needed:int=(load_radius*2+1)*(load_radius*2+1)
        ForestLoading.report(0.90+0.09*clampf(float(completed)/float(needed),0.0,1.0),
            "Growing Eclipsed Wilds... %d / %d nearby sectors" % [completed,needed])

func report()->Dictionary:
    return {"world_side_m":2048,"resident_chunks":chunks.size(),"created_chunks":generated_count,
        "peak_resident":peak_chunk_count,"grass_enabled":grass_enabled,
        "tree_instances_added":active_tree_count,"grass_instances_added":active_grass_instances,
        "mobile":not pc_high}
