extends Node3D
## Eclipsed Wilds: 2,048m square all-original Godot mesh/instancing showcase.
## Terrain, trees, rocks, grasses, river and ruins are generated from code;
## only the existing user-supplied playable character is reused by world.gd.
const DATA=preload("res://procedural_expedition_data.gd")
const QUALITY=preload("res://phone_quality.gd")
const TERRAIN_OPTIONS=preload("res://expedition_terrain_settings.gd")
const FOLIAGE=preload("res://procedural_expedition_foliage.gd")
const CHUNK:float=64.0
## Camera-oriented rendering only. Terrain and scenery resources remain loaded
## while the camera turns; no rebuilds or physics changes.
const SCENERY_BATCH_GRID:int=2
const SCENERY_VISIBILITY_INTERVAL:float=0.12
const SCENERY_EDGE_PADDING:float=8.0
const SCENERY_NEAR_ALWAYS_VISIBLE:float=20.0
const SCENERY_TREE_RANGE:float=175.0
const SCENERY_ROCK_RANGE:float=125.0
const SCENERY_GRASS_RANGE:float=60.0
## Phones only: tree render cells whose centre is nearer than this use the
## lighter phone tree; farther cells use the distant stand-in. The margin
## stops a cell flickering between the two at the boundary.
const TREE_LOD_DISTANCE:float=64.0
const TREE_LOD_MARGIN:float=6.0
# Tree and rock colliders sit on their own physics layer (layer 3)
# so they block movement only. Line-of-sight, light and spell cover rays
# leave this layer out; player and enemy bodies add it to their masks.
const SCENERY_COLLISION_LAYER:int=4
# Movement colliders exist only in the 3x3 sectors around the player.
const SCENERY_COLLISION_RADIUS:int=1
# Rocks whose top is lower than this above the ground are stepped through.
const SCENERY_MIN_BLOCK_HEIGHT:float=0.5
# Shapes sit slightly inside the visual: brushing bark is fine, being
# stopped short of a rock is not.
const SCENERY_TRUNK_INSET:float=0.92
const SCENERY_HULL_INSET_M:float=0.06
const SCENERY_TRUNK_COLLISION_HEIGHT:float=4.0
# Trunk radius about 1 m up the authored FOLIAGE models at scale 1 (they
# taper from 0.31 and 0.39 at the base), and each trunk's authored length.
const PINE_TRUNK_RADIUS:float=0.28
const BROADLEAF_TRUNK_RADIUS:float=0.34
const PINE_TRUNK_LENGTH:float=10.5
const BROADLEAF_TRUNK_LENGTH:float=6.1
var game:Node3D
var chunks:Dictionary={}
var queue:Array[Vector2i]=[]
var queued:Dictionary={}
# Sectors being generated on worker threads: key -> {task, holder}.
var pending:Dictionary={}
const MAX_PENDING_PHONE:int=2
const MAX_PENDING_PC:int=3
var center:Vector2i=Vector2i(999,999)
var pc_high:bool=false
var grass_enabled:bool=true
var load_radius:int=1
var keep_radius:int=2
var terrain_material:ShaderMaterial
var grass_material:ShaderMaterial
var leaves_material:ShaderMaterial
var bark_shader_material:ShaderMaterial
var flower_material:ShaderMaterial
var large_pine_mesh:ArrayMesh
var silver_pine_mesh:ArrayMesh
var broadleaf_model:ArrayMesh
var autumn_model:ArrayMesh
var ashen_model:ArrayMesh
## Phone-only tree meshes: [near, far] per species, keyed by scenery name.
var phone_tree_lods:Dictionary={}
var undergrowth_mesh:ArrayMesh
var flower_mesh:ArrayMesh
var water_material:ShaderMaterial
var stone_material:ShaderMaterial
var bark_material:StandardMaterial3D
var canopy_material:StandardMaterial3D
var rock_material:StandardMaterial3D
var trunk_mesh:CylinderMesh
var foliage_mesh:CylinderMesh
var broadleaf_mesh:SphereMesh
var rock_mesh:Mesh
var fern_mesh:ArrayMesh
var _river:MeshInstance3D
var landmarks:Dictionary={}
var generated_count:int=0
var peak_chunk_count:int=0
## Keep portal entry behind the loading screen until a complete local
## landing ring exists; distant sectors continue to stream normally.
const SPAWN_PRELOAD_RADIUS:int=1
const SPAWN_READY_WARMUP_FRAMES:int=3
var spawn_preload_ready:bool=false
var spawn_preload_built:int=0
var spawn_warmup_frames:int=0
var spawn_ready_at_usec:int=0
var active_grass_instances:int=0
var active_tree_count:int=0
var scenery_batches:Array[Dictionary]=[]
var scenery_visibility_elapsed:float=0.0
var scenery_batches_visible:int=0
var scenery_batches_total:int=0
var boulder_hull_points:PackedVector3Array
var scenery_collider_queue:Array[Vector2i]=[]
var scenery_shapes_active:int=0

func _ready()->void:
    name="EclipsedWildsProceduralTerrain"
    # Desktop-first deliberately applies the same detailed materials,
    # geometry and vegetation to Android. The player can disable 3D grass.
    pc_high=true
    grass_enabled=QUALITY.uses_3d_grass_tile()
    # Preserve bounded streaming, not low-poly phone art. The smaller Android
    # resident radius controls peak memory without downgrading each chunk.
    load_radius=TERRAIN_OPTIONS.radius_from_chunks(TERRAIN_OPTIONS.current_chunks()) if QUALITY.is_phone() else 4
    keep_radius=load_radius
    terrain_material=ShaderMaterial.new()
    terrain_material.shader=preload("res://procedural_expedition_terrain.gdshader")
    stone_material=ShaderMaterial.new()
    stone_material.shader=preload("res://procedural_expedition_stone.gdshader")
    water_material=ShaderMaterial.new()
    water_material.shader=preload("res://procedural_expedition_water.gdshader")
    grass_material=ShaderMaterial.new()
    grass_material.shader=preload("res://procedural_expedition_grass.gdshader")
    leaves_material=ShaderMaterial.new()
    leaves_material.shader=preload("res://procedural_expedition_leaves.gdshader")
    bark_shader_material=ShaderMaterial.new()
    bark_shader_material.shader=preload("res://procedural_expedition_bark.gdshader")
    flower_material=ShaderMaterial.new()
    flower_material.shader=preload("res://procedural_expedition_flowers.gdshader")
    _make_shared_meshes()
    _configure_sky()
    _make_world_bounds()
    _make_distant_mountain_relief()
    _make_river()
    _create_fixed_landmarks()
    _update_chunk_queue(true)
    # Never hide scenery during the initial landing preflight. The first
    # camera visibility update runs only once gameplay is active.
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
    # Detail models are authored once, then GPU-instanced through MultiMesh.
    large_pine_mesh=FOLIAGE.pine(bark_shader_material,leaves_material,0)
    silver_pine_mesh=FOLIAGE.pine(bark_shader_material,leaves_material,1)
    broadleaf_model=FOLIAGE.broadleaf(bark_shader_material,leaves_material,0)
    autumn_model=FOLIAGE.broadleaf(bark_shader_material,leaves_material,1)
    ashen_model=FOLIAGE.broadleaf(bark_shader_material,leaves_material,2)
    if QUALITY.is_phone():
        # Phones draw a lighter tree up close and a ~50-triangle stand-in
        # beyond TREE_LOD_DISTANCE. Desktop keeps the full trees above.
        var b:Material=bark_shader_material
        var l:Material=leaves_material
        phone_tree_lods={
            "DetailedDarkwoodPines":[FOLIAGE.pine(b,l,0,1),FOLIAGE.pine_far(b,l,0)],
            "SilverneedlePines":[FOLIAGE.pine(b,l,1,1),FOLIAGE.pine_far(b,l,1)],
            "AncientBroadleafTrees":[FOLIAGE.broadleaf(b,l,0,1),FOLIAGE.broadleaf_far(b,l,0)],
            "AmberCanopyTrees":[FOLIAGE.broadleaf(b,l,1,1),FOLIAGE.broadleaf_far(b,l,1)],
            "GhostwoodTrees":[FOLIAGE.broadleaf(b,l,2,1),FOLIAGE.broadleaf_far(b,l,2)],
        }
    undergrowth_mesh=FOLIAGE.fern(leaves_material)
    flower_mesh=FOLIAGE.wildflowers(flower_material)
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
    rock_mesh=_make_boulder_mesh()
    fern_mesh=_make_blade_mesh()
    boulder_hull_points=_unique_points(rock_mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX])

func _unique_points(source:PackedVector3Array)->PackedVector3Array:
    # Sphere seams repeat vertices; the hull only needs each point once.
    var seen:Dictionary={}
    var result:=PackedVector3Array()
    for v in source:
        var key:=Vector3i(roundi(v.x*1000.0),roundi(v.y*1000.0),roundi(v.z*1000.0))
        if seen.has(key):continue
        seen[key]=true
        result.append(v)
    return result

func _make_boulder_mesh()->ArrayMesh:
    # Real jagged silhouette instead of default smooth gray spheres. Shared
    # shape is generated once; large groups are rendered via MultiMesh.
    var sphere:=SphereMesh.new()
    sphere.radius=1.0
    sphere.height=2.0
    sphere.radial_segments=13
    sphere.rings=8
    var arrays:Array=sphere.surface_get_arrays(0)
    var vertices:PackedVector3Array=arrays[Mesh.ARRAY_VERTEX]
    var normals:PackedVector3Array=arrays[Mesh.ARRAY_NORMAL]
    for i in vertices.size():
        var v:Vector3=vertices[i]
        var jagged:float=1.0+0.16*sin(v.x*7.1+v.z*3.1)*cos(v.y*8.3)
        jagged+=0.10*sin(v.z*12.0+v.y*6.6)
        v=Vector3(v.x*jagged,v.y*jagged*0.78,v.z*jagged)
        vertices[i]=v
        normals[i]=Vector3(v.x,v.y*1.3,v.z).normalized()
    arrays[Mesh.ARRAY_VERTEX]=vertices
    arrays[Mesh.ARRAY_NORMAL]=normals
    var rock:=ArrayMesh.new()
    rock.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
    return rock

func _make_blade_mesh()->ArrayMesh:
    var verts:=PackedVector3Array()
    var norms:=PackedVector3Array()
    var uvs:=PackedVector2Array()
    # The blade's shade goes in UV2, not the vertex colour: the grass MultiMesh carries
    # custom data, and the Compatibility renderer then garbles COLOR (white blades).
    var shades:=PackedVector2Array()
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
            shades.append(Vector2(0.4+float(petal)*0.22,0))
    var arrays:Array=[]
    arrays.resize(Mesh.ARRAY_MAX)
    arrays[Mesh.ARRAY_VERTEX]=verts
    arrays[Mesh.ARRAY_NORMAL]=norms
    arrays[Mesh.ARRAY_TEX_UV]=uvs
    arrays[Mesh.ARRAY_TEX_UV2]=shades
    var mesh:=ArrayMesh.new()
    mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
    return mesh

func _create_cloud_cover()->ImageTexture:
    # One 512x256 texture instead of an expensive cloud-volume renderer.
    # Fractal vapor fields create proper wispy clouds in the procedural sky.
    var noise:=FastNoiseLite.new()
    noise.seed=991428
    noise.noise_type=FastNoiseLite.TYPE_SIMPLEX_SMOOTH
    noise.fractal_type=FastNoiseLite.FRACTAL_FBM
    noise.fractal_octaves=5
    noise.frequency=0.018
    var image_cloud:=Image.create(512,256,false,Image.FORMAT_RGBA8)
    for y in 256:
        for x in 512:
            var n:float=noise.get_noise_2d(float(x),float(y))
            var secondary:float=noise.get_noise_2d(float(x)*1.8+43.0,float(y)*1.8-29.0)
            var alpha:float=smoothstep(-0.04,0.52,n+secondary*0.20)
            alpha*=smoothstep(0.0,13.0,float(y))*(1.0-smoothstep(235.0,255.0,float(y)))
            image_cloud.set_pixel(x,y,Color(0.87+alpha*0.12,0.91+alpha*0.07,0.99,alpha))
    return ImageTexture.create_from_image(image_cloud)

func _configure_sky()->void:
    # Compatibility renderer can show a procedurally generated sunrise sky.
    var sky_mat:=ProceduralSkyMaterial.new()
    sky_mat.sky_top_color=Color("#2c485c")
    sky_mat.sky_horizon_color=Color("#92a4a4")
    sky_mat.ground_horizon_color=Color("#607a79")
    sky_mat.ground_bottom_color=Color("#202938")
    sky_mat.sun_angle_max=24.0
    sky_mat.sky_cover=_create_cloud_cover()
    sky_mat.sky_cover_modulate=Color(0.90,0.94,0.96,0.72)
    var sky:=Sky.new()
    sky.sky_material=sky_mat
    var environment:Environment=game._world_environment.environment
    environment.background_mode=Environment.BG_SKY
    environment.sky=sky
    environment.ambient_light_source=Environment.AMBIENT_SOURCE_SKY
    environment.ambient_light_energy=0.87
    environment.reflected_light_source=Environment.REFLECTION_SOURCE_BG
    environment.tonemap_mode=Environment.TONE_MAPPER_FILMIC
    environment.fog_enabled=true
    environment.fog_light_color=Color("#859c98")
    environment.fog_density=0.00125
    game._sun.rotation_degrees=Vector3(-42,-54,0)
    game._sun.light_color=Color("#ffedcf")
    game._sun.light_energy=1.30
    # Reduce GPU shadow passes without changing tree count, terrain,
    # materials, or the natural diffuse lighting.
    # Compatibility-renderer shadow maps are a major GPU cost on phones, and
    # the forest is the heaviest scene. Phones keep them only on the two
    # highest presets, with a shorter shadow range. PC is unchanged.
    var phone_shadows:bool=QUALITY.current() in [QUALITY.BALANCED,QUALITY.QUALITY]
    game._sun.shadow_enabled=(not QUALITY.is_phone()) or phone_shadows
    game._sun.directional_shadow_mode=DirectionalLight3D.SHADOW_ORTHOGONAL
    game._sun.directional_shadow_max_distance=42.0 if not QUALITY.is_phone() else 24.0
    game._sun.shadow_blur=0.4

func _make_distant_mountain_relief()->void:
    # Continuous two-kilometer landscape silhouette, independent of nearby
    # mesh streaming. Detailed 1.6–2.5m chunks draw 0.7m above this modest
    # shared 12.8m background grid. Prevents the horizon disappearing on
    # Android when the camera sees beyond the resident detail chunks.
    var cells:int=160
    var tile:float=DATA.HALF*2.0/float(cells)
    var points:=PackedVector3Array()
    var normals:=PackedVector3Array()
    var colors:=PackedColorArray()
    var indices:=PackedInt32Array()
    for z in range(cells+1):
        for x in range(cells+1):
            var px:float=-DATA.HALF+float(x)*tile
            var pz:float=-DATA.HALF+float(z)*tile
            var height:float=DATA.height_at(px,pz)-0.7
            points.append(Vector3(px,height,pz))
            var derivative_x:float=DATA.height_at(px+4.0,pz)-DATA.height_at(px-4.0,pz)
            var derivative_z:float=DATA.height_at(px,pz+4.0)-DATA.height_at(px,pz-4.0)
            normals.append(Vector3(-derivative_x*0.125,1.0,-derivative_z*0.125).normalized())
            colors.append(Color(DATA.moisture_at(px,pz),minf(DATA.slope_at(px,pz),1.0),
                clampf((height+8.0)/32.0,0.0,1.0)))
    for z in cells:
        for x in cells:
            var a:int=z*(cells+1)+x
            var b:int=a+1
            var c:int=a+cells+1
            indices.append_array(PackedInt32Array([a,b,c,b,c+1,c]))
    var surface:Array=[]
    surface.resize(Mesh.ARRAY_MAX)
    surface[Mesh.ARRAY_VERTEX]=points
    surface[Mesh.ARRAY_NORMAL]=normals
    surface[Mesh.ARRAY_COLOR]=colors
    surface[Mesh.ARRAY_INDEX]=indices
    var mesh:=ArrayMesh.new()
    mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,surface)
    var mountains:=MeshInstance3D.new()
    mountains.name="GeneratedDistantMountainRelief"
    mountains.mesh=mesh
    mountains.material_override=terrain_material
    mountains.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    add_child(mountains)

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
    var segment_count:int=512
    for i in range(segment_count+1):
        var z:float=-DATA.HALF+float(i)*2.0*DATA.HALF/float(segment_count)
        var x:float=DATA.river_x(z)
        for side in [-1.0,1.0]:
            # Surface follows the actual riverbed instead of floating on
            # a fixed world-Y plane at different elevations.
            var water_y:float=DATA.height_at(x,z)+1.45
            vertices.append(Vector3(x+side*13.0,water_y,z))
            normals.append(Vector3.UP)
            uv.append(Vector2(float(i)*0.4,side))
    for i in segment_count:
        var a:int=i*2
        indices.append_array(PackedInt32Array([a,a+1,a+2,a+1,a+3,a+2]))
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
        {"name":"MistfallSanctuary","kind":"sanctuary","pos":Vector2(98.0,365.0)},
        {"name":"StormglassWatchtower","kind":"spire","pos":Vector2(480.0,-510.0)},
        {"name":"AncientHighlandCitadel","kind":"citadel","pos":Vector2(-570.0,505.0)},
        {"name":"VeiledSilverFalls","kind":"falls","pos":Vector2(165.0,665.0)}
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
            # Seat the destination pedestal on the terrain beside the portal.
            var pedestal:=node.get_node_or_null("PortalDestinationPedestal") as Node3D
            if pedestal:
                var p:Vector3=node.position+pedestal.position
                pedestal.position.y=DATA.height_at(p.x,p.z)-node.position.y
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

func set_terrain_chunks(chunk_count:int)->bool:
    var radius:int=TERRAIN_OPTIONS.radius_from_chunks(chunk_count)
    if radius<1 or not TERRAIN_OPTIONS.save_chunks(chunk_count):return false
    load_radius=radius
    keep_radius=radius
    _update_chunk_queue(true)
    _refresh_scenery_visibility(true)
    return true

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
            if is_instance_valid(old_node):
                _free_scenery_collider(old_node)
                old_node.queue_free()
            chunks.erase(old)
    # Remove references to chunks removed by the terrain slider/travel.
    scenery_batches=scenery_batches.filter(func(batch:Dictionary)->bool:
        return is_instance_valid(batch.node) and is_instance_valid(batch.owner) and not batch.owner.is_queued_for_deletion()
    )
    queue.clear()
    queued.clear()
    for dz in range(-load_radius,load_radius+1):
        for dx in range(-load_radius,load_radius+1):
            var key:Vector2i=center+Vector2i(dx,dz)
            if absf(float(key.x)*CHUNK)>DATA.HALF or absf(float(key.y)*CHUNK)>DATA.HALF:continue
            if chunks.has(key) or pending.has(key):continue
            queue.append(key)
            queued[key]=true
    queue.sort_custom(func(a:Vector2i,b:Vector2i)->bool:return _chunk_distance(a,center)<_chunk_distance(b,center))
    # A collision tile under the player exists before the first physics frame.
    if not chunks.has(center):
        _create_chunk(center)
    _sync_scenery_colliders()

func _create_chunk(key:Vector2i)->void:
    # Synchronous build, used for the landing preload and the sector under
    # the player. Streaming builds go through _start_chunk_task instead.
    if chunks.has(key):return
    _finish_chunk(key,_chunk_data(key,_chunk_step(key),grass_enabled))

func _chunk_step(key:Vector2i)->float:
    # Full tessellation on Android as well as Windows.
    return 1.6 if _chunk_distance(key,center)<=1 else 2.5

func _start_chunk_task(key:Vector2i)->void:
    # The worker only runs _chunk_data (terrain formulas and seeded random
    # placement); it never touches the scene tree. It writes its result to
    # its own one-slot array, which the main thread reads after completion.
    var holder:Array=[null]
    var step:float=_chunk_step(key)
    var with_grass:bool=grass_enabled
    var task:int=WorkerThreadPool.add_task(func():holder[0]=_chunk_data(key,step,with_grass),
        false,"EclipsedWildsSector")
    pending[key]={"task":task,"holder":holder}

func _stream_chunks()->void:
    var limit:int=MAX_PENDING_PC if pc_high else MAX_PENDING_PHONE
    while pending.size()<limit and not queue.is_empty():
        var key:Vector2i=queue.pop_front()
        if chunks.has(key) or pending.has(key):continue
        _start_chunk_task(key)
    # Turn at most one finished sector into nodes per frame.
    for key in pending.keys():
        var job:Dictionary=pending[key]
        if not WorkerThreadPool.is_task_completed(job.task):continue
        WorkerThreadPool.wait_for_task_completion(job.task)
        pending.erase(key)
        var still_wanted:bool=maxi(absi(key.x-center.x),absi(key.y-center.y))<=keep_radius
        if still_wanted and not chunks.has(key) and job.holder[0] is Dictionary:
            _finish_chunk(key,job.holder[0])
            break

func _exit_tree()->void:
    for key in pending.keys():
        WorkerThreadPool.wait_for_task_completion(pending[key].task)
    pending.clear()

## Pure data for one sector: terrain arrays, collision faces, scenery
## batches and obstacles. Safe on a worker thread.
func _chunk_data(key:Vector2i,step:float,with_grass:bool)->Dictionary:
    var origin:=Vector2(float(key.x)*CHUNK,float(key.y)*CHUNK)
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
    var faces:=PackedVector3Array()
    for z in count:
        for x in count:
            var a:int=z*(count+1)+x
            var b:int=a+1
            var c:int=a+count+1
            var dd:int=c+1
            # Godot 4 front-facing triangles use this winding for +Y.
            indices.append_array(PackedInt32Array([a,b,c,b,dd,c]))
            faces.append_array(PackedVector3Array([verts[a],verts[b],verts[c],verts[b],verts[dd],verts[c]]))
    var data:={"verts":verts,"norms":norms,"cols":cols,"uv":uv,"indices":indices,"faces":faces}
    _populate_data(data,key,origin,with_grass)
    return data

func _finish_chunk(key:Vector2i,data:Dictionary)->void:
    if chunks.has(key):return
    var origin:=Vector2(float(key.x)*CHUNK,float(key.y)*CHUNK)
    var arrays:Array=[]
    arrays.resize(Mesh.ARRAY_MAX)
    arrays[Mesh.ARRAY_VERTEX]=data.verts
    arrays[Mesh.ARRAY_NORMAL]=data.norms
    arrays[Mesh.ARRAY_COLOR]=data.cols
    arrays[Mesh.ARRAY_TEX_UV]=data.uv
    arrays[Mesh.ARRAY_INDEX]=data.indices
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
    var shape:=ConcavePolygonShape3D.new()
    shape.set_faces(data.faces)
    collision.shape=shape
    physics.add_child(collision)
    var batches:Dictionary=data.batches
    _place_trees(node,"DetailedDarkwoodPines",large_pine_mesh,batches.DetailedDarkwoodPines)
    _place_trees(node,"SilverneedlePines",silver_pine_mesh,batches.SilverneedlePines)
    _place_trees(node,"AncientBroadleafTrees",broadleaf_model,batches.AncientBroadleafTrees)
    _place_trees(node,"AmberCanopyTrees",autumn_model,batches.AmberCanopyTrees)
    _place_trees(node,"GhostwoodTrees",ashen_model,batches.GhostwoodTrees)
    _add_batches(node,"GeneratedBasaltOutcrops",rock_mesh,stone_material,batches.GeneratedBasaltOutcrops)
    if batches.has("MeadowWildflowers"):
        _add_batches(node,"MeadowWildflowers",flower_mesh,null,batches.MeadowWildflowers)
        _add_batches(node,"ThreeDimensionalFerns",undergrowth_mesh,null,batches.ThreeDimensionalFerns)
        _add_batches(node,"WindGrass",fern_mesh,grass_material,batches.WindGrass)
    active_grass_instances+=int(data.grass_count)
    active_tree_count+=int(data.tree_count)
    node.set_meta("scenery_obstacles",data.obstacles)
    if _wants_scenery_collider(key):_build_scenery_collider(node)
    chunks[key]=node
    queued.erase(key)
    generated_count+=1
    peak_chunk_count=maxi(peak_chunk_count,chunks.size())

func _scenery_range(which:String)->float:
    if which in ["WindGrass","ThreeDimensionalFerns","MeadowWildflowers"]:
        return SCENERY_GRASS_RANGE
    if which in ["GeneratedBasaltOutcrops","RunicCrystalClusters"]:
        return SCENERY_ROCK_RANGE
    return SCENERY_TREE_RANGE

func _place_trees(node:Node3D,which:String,full_mesh:Mesh,cells:Array)->void:
    if not phone_tree_lods.has(which):
        _add_batches(node,which,full_mesh,null,cells)
        return
    var lods:Array=phone_tree_lods[which]
    _add_batches(node,which,lods[0],null,cells,"near")
    _add_batches(node,which,lods[1],null,cells,"far")

## Splits instances into render cells and packs each cell's MultiMesh buffer
## (12 transform floats, plus 4 custom floats for wind). Worker-thread safe.
static func _batch_cells(which:String,transforms:Array[Transform3D],wind_data:Array[Color]=[])->Array:
    if transforms.is_empty():return []
    # A 64m sector is too large for tree/rock culling. Split trees,
    # rocks into four 32m render cells per species.
    # Dense grass and small plants stay in one sector-level batch, rather
    # than multiplying the Android draw-call count unnecessarily.
    var grid:int=1 if which in ["WindGrass","ThreeDimensionalFerns","MeadowWildflowers"] else SCENERY_BATCH_GRID
    var cell_size:float=CHUNK/float(grid)
    var spatial:Dictionary={}
    for i in transforms.size():
        var at:Vector3=transforms[i].origin
        var sx:int=clampi(floori(at.x/cell_size),0,grid-1)
        var sz:int=clampi(floori(at.z/cell_size),0,grid-1)
        var key:=Vector2i(sx,sz)
        if not spatial.has(key):spatial[key]=[]
        spatial[key].append(i)
    var custom:bool=not wind_data.is_empty()
    var stride:int=16 if custom else 12
    var cells:Array=[]
    for cell in spatial.keys():
        var ids:Array=spatial[cell]
        var buffer:=PackedFloat32Array()
        buffer.resize(ids.size()*stride)
        var o:int=0
        for source in ids:
            var t:Transform3D=transforms[source]
            buffer[o]=t.basis.x.x;buffer[o+1]=t.basis.y.x;buffer[o+2]=t.basis.z.x;buffer[o+3]=t.origin.x
            buffer[o+4]=t.basis.x.y;buffer[o+5]=t.basis.y.y;buffer[o+6]=t.basis.z.y;buffer[o+7]=t.origin.y
            buffer[o+8]=t.basis.x.z;buffer[o+9]=t.basis.y.z;buffer[o+10]=t.basis.z.z;buffer[o+11]=t.origin.z
            if custom:
                var w:Color=wind_data[source]
                buffer[o+12]=w.r;buffer[o+13]=w.g;buffer[o+14]=w.b;buffer[o+15]=w.a
            o+=stride
        cells.append({"cell":cell,"count":ids.size(),"custom":custom,"buffer":buffer})
    return cells

func _make_instanced(node:Node3D,which:String,mesh:Mesh,material:Material,
        transforms:Array[Transform3D],wind_data:Array[Color]=[],lod:String="")->void:
    _add_batches(node,which,mesh,material,_batch_cells(which,transforms,wind_data),lod)

func _add_batches(node:Node3D,which:String,mesh:Mesh,material:Material,cells:Array,lod:String="")->void:
    if cells.is_empty():return
    var grid:int=1 if which in ["WindGrass","ThreeDimensionalFerns","MeadowWildflowers"] else SCENERY_BATCH_GRID
    var cell_size:float=CHUNK/float(grid)
    for entry in cells:
        var cell:Vector2i=entry.cell
        var mm:=MultiMesh.new()
        mm.transform_format=MultiMesh.TRANSFORM_3D
        mm.use_custom_data=bool(entry.custom)
        mm.mesh=mesh
        mm.instance_count=int(entry.count)
        mm.buffer=entry.buffer
        var instance:=MultiMeshInstance3D.new()
        # Preserve the first instance's legacy name so existing scene
        # diagnostics and HUD tests keep finding the same scenery types.
        var base_name:String=which+"_Far" if lod=="far" else which
        instance.name=base_name if node.get_node_or_null(base_name)==null else base_name+"_Cell_%d_%d" % [cell.x,cell.y]
        instance.multimesh=mm
        if material!=null:instance.material_override=material
        instance.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF if which in [
            "WindGrass","ThreeDimensionalFerns","MeadowWildflowers",
            "DetailedDarkwoodPines","SilverneedlePines","AncientBroadleafTrees",
            "AmberCanopyTrees","GhostwoodTrees","RunicCrystalClusters"
        ] else GeometryInstance3D.SHADOW_CASTING_SETTING_ON
        node.add_child(instance)
        # The cell center is representative for frustum decisions; Godot's
        # own per-MultiMesh bounds still performs the final conservative test.
        var local_center:=Vector3((float(cell.x)+0.5)*cell_size,
            0.0,(float(cell.y)+0.5)*cell_size)
        scenery_batches.append({
            "node":instance,"owner":node,
            "center":node.global_position+local_center,
            "range":_scenery_range(which),
            "radius":cell_size*0.73+SCENERY_EDGE_PADDING,
            "kind":which,
            "lod":lod
        })
        # Until the first camera pass picks a level, show only the near trees.
        if lod=="far":instance.visible=false
    scenery_batches_total=scenery_batches.size()

func _refresh_scenery_visibility(force:bool=false)->void:
    if not is_instance_valid(game.camera):return
    var camera:Camera3D=game.camera
    var position:Vector3=camera.global_position
    # A camera's -Z is its forward vector. Wide look-ahead and padding
    # avoid harsh popping at the edges and when turning quickly.
    var forward:Vector3=-camera.global_transform.basis.z.normalized()
    # A conservative wider-than-view cone reduces rapid-turn popping.
    # Orthographic overview uses the engine's own frustum clipping instead.
    var direction_cull:bool=camera.projection==Camera3D.PROJECTION_PERSPECTIVE
    var half_angle:float=deg_to_rad(maxf(camera.fov*0.7,48.0))
    var visible:int=0
    for batch in scenery_batches:
        var item:MultiMeshInstance3D=batch.node
        if not is_instance_valid(item):continue
        var to_center:Vector3=batch.center-position
        var dist:float=to_center.length()
        var radius:float=batch.radius
        var max_dist:float=batch.range
        var within_range:bool=dist<=max_dist+radius
        var in_front:bool=not direction_cull or dist<=SCENERY_NEAR_ALWAYS_VISIBLE or (
            forward.dot(to_center)/maxf(dist,0.01)>=cos(half_angle+asin(clampf(radius/maxf(dist,1.0),0.0,1.0))))
        var should_show:bool=within_range and in_front
        var lod:String=str(batch.get("lod",""))
        if lod!="":
            var near_active:bool=bool(batch.get("near_active",dist<TREE_LOD_DISTANCE))
            if near_active and dist>TREE_LOD_DISTANCE+TREE_LOD_MARGIN:near_active=false
            elif not near_active and dist<TREE_LOD_DISTANCE-TREE_LOD_MARGIN:near_active=true
            batch["near_active"]=near_active
            should_show=should_show and (near_active if lod=="near" else not near_active)
        if is_instance_valid(game.performance_diagnostics):
            should_show=should_show and game.performance_diagnostics.allows_scenery(str(batch.kind))
        if item.visible!=should_show or force:item.visible=should_show
        if should_show:visible+=1
    scenery_batches_visible=visible
    scenery_batches_total=scenery_batches.size()

func _populate_data(data:Dictionary,key:Vector2i,origin:Vector2,with_grass:bool)->void:
    # Worker-thread safe: seeded placement only, no nodes.
    var rng:=RandomNumberGenerator.new()
    rng.seed=int(abs(key.x*202499+key.y*95561+DATA.SEED))
    var pines:Array[Transform3D]=[]
    var silver_pines:Array[Transform3D]=[]
    var broadleaf:Array[Transform3D]=[]
    var autumn:Array[Transform3D]=[]
    var ashen:Array[Transform3D]=[]
    var ferns:Array[Transform3D]=[]
    var flowers:Array[Transform3D]=[]
    var rocks:Array[Transform3D]=[]
    var grass:Array[Transform3D]=[]
    var wind:Array[Color]=[]
    # Movement obstacles, recorded alongside the visuals and turned into
    # colliders only while this sector is next to the player.
    var obstacles:Array[Dictionary]=[]
    var amount:int=92
    for i in amount:
        var px:float=origin.x+rng.randf_range(0.5,CHUNK-0.5)
        var pz:float=origin.y+rng.randf_range(0.5,CHUNK-0.5)
        if rng.randf()>DATA.tree_probability(px,pz):continue
        var tree_height:float=rng.randf_range(7.5,16.8)
        var base_y:float=DATA.height_at(px,pz)
        var species:float=rng.randf()
        var yaw:float=rng.randf()*TAU
        var factor:float=tree_height/10.5
        var scale:Vector3
        var local_at:=Vector3(px-origin.x,base_y,pz-origin.y)
        if species<0.53:
            scale=Vector3(factor*rng.randf_range(0.85,1.16),factor,factor)
            pines.append(Transform3D(Basis(Vector3.UP,yaw).scaled(scale),local_at))
        elif species<0.67:
            scale=Vector3(factor,factor*rng.randf_range(0.86,1.17),factor)
            silver_pines.append(Transform3D(Basis(Vector3.UP,yaw).scaled(scale),local_at))
        elif species<0.84:
            scale=Vector3(factor*1.2,factor*1.05,factor*1.2)
            broadleaf.append(Transform3D(Basis(Vector3.UP,yaw).scaled(scale),local_at))
        elif species<0.93:
            scale=Vector3(factor*1.1,factor*1.13,factor*1.1)
            autumn.append(Transform3D(Basis(Vector3.UP,yaw).scaled(scale),local_at))
        else:
            scale=Vector3(factor,factor*1.24,factor)
            ashen.append(Transform3D(Basis(Vector3.UP,yaw).scaled(scale),local_at))
        var pine:bool=species<0.67
        obstacles.append({"kind":"trunk","at":local_at,
            "radius":(PINE_TRUNK_RADIUS if pine else BROADLEAF_TRUNK_RADIUS)*minf(scale.x,scale.z)*SCENERY_TRUNK_INSET,
            "length":(PINE_TRUNK_LENGTH if pine else BROADLEAF_TRUNK_LENGTH)*scale.y})
    var rock_attempts:int=125
    for i in rock_attempts:
        var px:float=origin.x+rng.randf_range(0.0,CHUNK)
        var pz:float=origin.y+rng.randf_range(0.0,CHUNK)
        if Vector2(px,pz).length()<20.0:continue
        var scale:float=rng.randf_range(0.35,2.4)
        if rng.randf()<0.72:
            var rock:=Transform3D(Basis(Vector3.UP,rng.randf()*TAU).scaled(
                Vector3(scale,scale*rng.randf_range(0.35,0.8),scale*1.17)),
                Vector3(px-origin.x,DATA.height_at(px,pz)+scale*0.13,pz-origin.y))
            rocks.append(rock)
            obstacles.append({"kind":"boulder","xform":rock,"ground":DATA.height_at(px,pz)})
        elif rng.randf()<0.2:
            # Runic crystal spikes were removed (2026-12-10). Consume the same
            # random value they used so every rock keeps its placement.
            rng.randf()
    if with_grass:
        var quantity:int=12000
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
    var batches:={
        "DetailedDarkwoodPines":_batch_cells("DetailedDarkwoodPines",pines),
        "SilverneedlePines":_batch_cells("SilverneedlePines",silver_pines),
        "AncientBroadleafTrees":_batch_cells("AncientBroadleafTrees",broadleaf),
        "AmberCanopyTrees":_batch_cells("AmberCanopyTrees",autumn),
        "GhostwoodTrees":_batch_cells("GhostwoodTrees",ashen),
        "GeneratedBasaltOutcrops":_batch_cells("GeneratedBasaltOutcrops",rocks),
    }
    if with_grass:
        for flower in 540:
            var fx:float=origin.x+rng.randf()*CHUNK
            var fz:float=origin.y+rng.randf()*CHUNK
            if DATA.is_water(fx,fz) or DATA.slope_at(fx,fz)>0.58:continue
            var size:float=rng.randf_range(0.55,1.05)
            flowers.append(Transform3D(Basis(Vector3.UP,rng.randf()*TAU).scaled(
                Vector3(size,size,size)),Vector3(fx-origin.x,DATA.height_at(fx,fz)+0.045,fz-origin.y)))
        batches["MeadowWildflowers"]=_batch_cells("MeadowWildflowers",flowers)
        # Separate fern understorey and meadow grass use original dense meshes.
        for j in 260:
            var fx:float=origin.x+rng.randf()*CHUNK
            var fz:float=origin.y+rng.randf()*CHUNK
            if DATA.is_water(fx,fz) or DATA.slope_at(fx,fz)>0.62:continue
            if Vector2(fx,fz).length()<29.0:continue
            var size:float=rng.randf_range(0.22,0.64)
            ferns.append(Transform3D(Basis(Vector3.UP,rng.randf()*TAU).scaled(
                Vector3(size,size,size)),Vector3(fx-origin.x,DATA.height_at(fx,fz),fz-origin.y)))
        batches["ThreeDimensionalFerns"]=_batch_cells("ThreeDimensionalFerns",ferns)
        batches["WindGrass"]=_batch_cells("WindGrass",grass,wind)
    data["batches"]=batches
    data["grass_count"]=grass.size()
    data["tree_count"]=pines.size()+silver_pines.size()+broadleaf.size()+autumn.size()+ashen.size()
    data["obstacles"]=obstacles

func _hull_points(source:PackedVector3Array,xform:Transform3D)->PackedVector3Array:
    # Bake each rock's own squash, stretch and yaw into its hull points;
    # physics shapes must not be given a non-uniform node scale.
    var result:=PackedVector3Array()
    result.resize(source.size())
    for i in source.size():
        var p:Vector3=xform.basis*source[i]
        var length:float=p.length()
        if length>0.001:p*=maxf(0.85,(length-SCENERY_HULL_INSET_M)/length)
        result[i]=p
    return result

func _build_scenery_collider(node:Node3D)->void:
    if not is_instance_valid(node) or node.has_node("SceneryCollider"):return
    var obstacles:Array=node.get_meta("scenery_obstacles",[])
    var body:=StaticBody3D.new()
    body.name="SceneryCollider"
    body.collision_layer=SCENERY_COLLISION_LAYER
    body.collision_mask=0
    var shapes:int=0
    for item in obstacles:
        var entry:Dictionary=item
        var shape:Shape3D
        var at:Transform3D
        if entry.kind=="trunk":
            # Trunk capsule from just under the root flare to head height;
            # canopies never collide. Sinking it 0.5 m covers slope gaps.
            var capsule:=CapsuleShape3D.new()
            capsule.radius=float(entry.radius)
            capsule.height=maxf(minf(SCENERY_TRUNK_COLLISION_HEIGHT,float(entry.length))+0.5,capsule.radius*2.0)
            shape=capsule
            at=Transform3D(Basis.IDENTITY,(entry.at as Vector3)+Vector3.UP*(capsule.height*0.5-0.5))
        else:
            var xform:Transform3D=entry.xform
            var points:=_hull_points(boulder_hull_points,xform)
            var top:float=-INF
            for p in points:top=maxf(top,p.y)
            # Knee-high stones are stepped through rather than snagging feet.
            if xform.origin.y+top-float(entry.ground)<SCENERY_MIN_BLOCK_HEIGHT:continue
            var hull:=ConvexPolygonShape3D.new()
            hull.points=points
            shape=hull
            at=Transform3D(Basis.IDENTITY,xform.origin)
        var owner_id:int=body.create_shape_owner(body)
        body.shape_owner_add_shape(owner_id,shape)
        body.shape_owner_set_transform(owner_id,at)
        shapes+=1
    body.set_meta("shape_count",shapes)
    node.add_child(body)
    scenery_shapes_active+=shapes

func _free_scenery_collider(node:Node3D)->void:
    if not is_instance_valid(node):return
    var body:=node.get_node_or_null("SceneryCollider")
    if body==null:return
    scenery_shapes_active-=int(body.get_meta("shape_count",0))
    node.remove_child(body)
    body.queue_free()

func _wants_scenery_collider(key:Vector2i)->bool:
    return maxi(absi(key.x-center.x),absi(key.y-center.y))<=SCENERY_COLLISION_RADIUS

func _sync_scenery_colliders()->void:
    # Sectors leaving the 3x3 drop their obstacles at once; sectors entering
    # it are queued and built one per frame (they start 64 m away).
    scenery_collider_queue.clear()
    for key in chunks.keys():
        var node:Node3D=chunks[key]
        if _wants_scenery_collider(key):
            if is_instance_valid(node) and not node.has_node("SceneryCollider"):
                if key==center:_build_scenery_collider(node)
                else:scenery_collider_queue.append(key)
        else:
            _free_scenery_collider(node)

func _spawn_ring_count()->int:
    var result:int=0
    for dz in range(-SPAWN_PRELOAD_RADIUS,SPAWN_PRELOAD_RADIUS+1):
        for dx in range(-SPAWN_PRELOAD_RADIUS,SPAWN_PRELOAD_RADIUS+1):
            if chunks.has(Vector2i(dx,dz)):result+=1
    return result

func _process(_dt:float)->void:
    if not is_instance_valid(game) or not is_instance_valid(game.player):return
    var current:Vector2i=DATA.chunk_at(game.player.global_position)
    if not spawn_preload_ready and current==Vector2i.ZERO:
        # Nine prebuilt sectors include the complete landing, adjacent ground,
        # collision, trees and vegetation. Never reveal gameplay at one tile.
        var built:int=_spawn_ring_count()
        spawn_preload_built=built
        if built<9:
            var priority:Vector2i=Vector2i(999,999)
            for dz in range(-SPAWN_PRELOAD_RADIUS,SPAWN_PRELOAD_RADIUS+1):
                for dx in range(-SPAWN_PRELOAD_RADIUS,SPAWN_PRELOAD_RADIUS+1):
                    var candidate:=Vector2i(dx,dz)
                    if not chunks.has(candidate) and (priority==Vector2i(999,999) or
                            _chunk_distance(candidate,Vector2i.ZERO)<_chunk_distance(priority,Vector2i.ZERO)):
                        priority=candidate
            if priority!=Vector2i(999,999):_create_chunk(priority)
            spawn_preload_built=_spawn_ring_count()
        # Warm up renderer/physics for a few additional real frames after
        # the ninth sector, without accidentally waiting for the full 49.
        if spawn_preload_built==9:
            spawn_warmup_frames+=1
            if spawn_warmup_frames>=SPAWN_READY_WARMUP_FRAMES:
                spawn_preload_ready=true
                spawn_ready_at_usec=Time.get_ticks_usec()
                print("EXPEDITION_SPAWN_PRELOADED sectors=",spawn_preload_built,
                    " colliders=9 warmup_frames=",spawn_warmup_frames)
        if not spawn_preload_ready:
            if ForestLoading.visible:
                ForestLoading.report(0.89+0.095*float(spawn_preload_built)/9.0,
                    "Preparing landing area... %d / 9 terrain sectors" % spawn_preload_built)
            return
    if current!=center:
        _update_chunk_queue()
        _update_landmarks()
    scenery_visibility_elapsed+=_dt
    if scenery_visibility_elapsed>=SCENERY_VISIBILITY_INTERVAL:
        scenery_visibility_elapsed=0.0
        _refresh_scenery_visibility(false)
    _stream_chunks()
    while not scenery_collider_queue.is_empty():
        var pending:Vector2i=scenery_collider_queue.pop_front()
        if chunks.has(pending) and _wants_scenery_collider(pending):
            _build_scenery_collider(chunks[pending])
            break
    if ForestLoading.visible and game.procedural_expedition_mode:
        ForestLoading.report(0.99,"Finishing Eclipsed Wilds...")

func report()->Dictionary:
    return {"world_side_m":2048,"resident_chunks":chunks.size(),"created_chunks":generated_count,
        "selected_terrain_chunks":TERRAIN_OPTIONS.chunks_from_radius(load_radius),
        "spawn_preload_ready":spawn_preload_ready,"spawn_preload_built":spawn_preload_built,
        "scenery_batches_visible":scenery_batches_visible,
        "scenery_batches_total":scenery_batches_total,
        "peak_resident":peak_chunk_count,"grass_enabled":grass_enabled,
        "tree_instances_added":active_tree_count,"scenery_collision_shapes":scenery_shapes_active,"grass_instances_added":active_grass_instances,
        "mobile":QUALITY.is_phone(),"phone_tree_lod":not phone_tree_lods.is_empty(),"desktop_visual_fidelity":pc_high}
