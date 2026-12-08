extends Node3D
## First-pass clean hub. Only explicit hub assets are instantiated; legacy
## world/creator assets remain available to their existing scenes.
const TILE_METERS:float=1.524 # 5 ft
const WORLD_TILES:int=400
const WORLD_METERS:float=TILE_METERS*WORLD_TILES
const HALF:float=WORLD_METERS*0.5
const WOOD=Color("#755334")
const METAL=Color("#42464d")
const MINOTAUR_PATH="res://assets/hub_v1/minotaur_replacement_20261207.glb"
const WORKSHOP_PATH="res://assets/hub_v1/workshop.glb"
const WORKSHOP_ANVIL_FACE:=Vector3(-0.010,0.7327,0.3513)
const HOUSE_PATH="res://assets/hub_v1/house.glb"
const MERCHANT_HOUSE_PATH="res://assets/hub_v1/merchant_house_source_pbr.glb"
const PASTURE_COW_PATH="res://assets/hub_v1/farm_cow_source.glb"
const HAY_WAGON_PATH="res://assets/hub_v1/hay_wagon_source.glb"
const PORTAL_OFF_PATH="res://assets/hub_v1/portal_altar_off.glb"
const PORTAL_ON_PATH="res://assets/hub_v1/portal_altar_on.glb"
const BOUNTY_BOARD_PATH="res://assets/hub_v1/bounty_board.glb"
const ELF_PATH="res://assets/astral_preview_local/violet_astral_enchantress_source.glb"
const IDLE_RETARGET=preload("res://origin_idle_retarget.gd")
const GNOME_PATH="res://assets/origin_preview_local/unknown_gnome_source.glb"
const SHIFTER_SOURCE_PATH="res://assets/origin_preview_local/unknown_shifter_source.glb"
const SHARED_GRASS=preload("res://shared_hub_grass_material.gd")
const SHIFTER_PROFILE=preload("res://predefined_shifter.gd")
var active_origin_id:String="unknown_gnome"
var hub_shift_active:bool=false
const GNOME_SPEED:float=3.81 # 2014 Gnome 25 ft per 6-second combat round
const GNOME_RUN_SPEED:float=7.62
var gnome_actor:CharacterBody3D
var gnome_visual:Node3D
var gnome_animator:AnimationPlayer
var gnome_rig:Skeleton3D
var follow_gnome:bool=true
var gnome_move_input:=Vector2.ZERO
var gnome_sprint:bool=false
var touch_movement_origin:=Vector2.ZERO
var mobile_left_touch:int=-1
var free_camera_requested:bool=false

var hub_camera:Camera3D
var camera_focus:=Vector3(22.0,0.2,0.0)
var camera_zoom:float=31.0
var camera_yaw:float=deg_to_rad(42.0)
var touches:Dictionary={}
var blacksmith:Node3D
var blacksmith_rig:Skeleton3D
var hammer:Node3D
var workshop:Node3D
var elf_actor:Node3D
var portal_off_model:Node3D
var portal_on_model:Node3D
var portal_active:bool=false
var loading_ready:=false
## Environment-only mode is used by the EXISTING world.gd gameplay runtime.
## Never instantiate a second player, camera, HUD, or input handler in this mode.
var scenery_only:bool=false
# The native Android hub keeps its original high-resolution models but streams
# distant model groups so the 3.6 GB phone never holds the entire hub at once.
var mobile_streaming_enabled:bool=false
var stream_target:Node3D
var _stream_elapsed:float=0.0
var _blacksmith_loaded:bool=false
var _merchant_loaded:bool=false
var _farm_loaded:bool=false
const STREAM_IN_RADIUS:float=19.0
const STREAM_OUT_RADIUS:float=26.0
const DRAW_DISTANCE=preload("res://draw_distance_settings.gd")
var stream_load_radius:float=STREAM_IN_RADIUS
var stream_unload_radius:float=STREAM_OUT_RADIUS
var stream_max_groups:int=1
var stream_camera:Camera3D

func configure_stream_distance(distance:float)->void:
    # Keep original source assets: change when groups enter the tree, not
    # any mesh, rig, material or texture quality.
    stream_load_radius=DRAW_DISTANCE.hub_load_radius(distance)
    stream_unload_radius=DRAW_DISTANCE.hub_unload_radius(distance)
    stream_max_groups=DRAW_DISTANCE.hub_max_groups(distance)

func _preferred_stream_groups(player_position:Vector3)->Array[String]:
    var options:Array[Dictionary]=[]
    var forward:=Vector3.ZERO
    if is_instance_valid(stream_camera):
        forward=-stream_camera.global_basis.z
        forward.y=0.0
        forward=forward.normalized()
    for entry in [
        {"id":"blacksmith","position":Vector3(29,0,0)},
        {"id":"merchant","position":Vector3(-29,0,-7)},
        {"id":"farm","position":Vector3(-8,0,29)}
    ]:
        var direction:Vector3=entry.position-player_position
        direction.y=0.0
        var distance:float=direction.length()
        if distance>stream_load_radius:continue
        var score:float=distance
        if distance<12.0:score-=80.0 # Nearby interactive geometry wins.
        elif forward.length_squared()>0.01 and distance>0.01:
            score-=maxf(forward.dot(direction/distance),0.0)*18.0
        options.append({"id":str(entry.id),"score":score})
    options.sort_custom(func(a:Dictionary,b:Dictionary)->bool:return float(a.score)<float(b.score))
    var selected:Array[String]=[]
    for option in options:
        if selected.size()>=stream_max_groups:break
        selected.append(str(option.id))
    return selected

func _ready()->void:
    if scenery_only:
        _terrain()
        _boundary_fence()
        if not mobile_streaming_enabled:
            _buildings()
            _merchant_and_farm()
        _training_dummies()
        if not mobile_streaming_enabled:
            _blacksmith()
        _elf_staff()
        _portal_and_bounty()
        loading_ready=true
        set_process(mobile_streaming_enabled)
        set_physics_process(false)
        set_process_unhandled_input(false)
        set_process_input(false)
        return
    _environment()
    _terrain()
    _boundary_fence()
    _buildings()
    _merchant_and_farm()
    _training_dummies()
    _blacksmith()
    _elf_staff()
    _portal_and_bounty()
    _gnome_player()
    var saved_origin:=ConfigFile.new()
    if saved_origin.load("user://hero.cfg")==OK and str(saved_origin.get_value("hero","origin_id",""))=="unknown_shifter":
        _set_playable_origin("unknown_shifter")
    _camera()
    _hud()
    loading_ready=true

func _environment()->void:
    var env:=WorldEnvironment.new()
    env.name="HubWorldEnvironment"
    var e:=Environment.new()
    e.background_mode=Environment.BG_COLOR
    e.background_color=Color("#8199a5")
    e.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
    e.ambient_light_color=Color("#c9c9b8")
    e.ambient_light_energy=0.78
    e.tonemap_mode=Environment.TONE_MAPPER_FILMIC
    env.environment=e
    add_child(env)
    var sun:=DirectionalLight3D.new()
    sun.name="Daylight"
    sun.rotation_degrees=Vector3(-48,-35,0)
    sun.light_energy=1.35
    sun.shadow_enabled=not OS.has_feature("android")
    add_child(sun)

func _terrain()->void:
    var ground:=MeshInstance3D.new()
    ground.name="GeneratedGrassGround"
    var plane:=PlaneMesh.new()
    plane.size=Vector2(WORLD_METERS,WORLD_METERS)
    plane.material=SHARED_GRASS.make(plane.size)
    ground.mesh=plane
    ground.position.y=-0.015
    add_child(ground)
    _static_box(self,"GroundCollision",Vector3(0,-0.22,0),Vector3(WORLD_METERS,0.42,WORLD_METERS))
    # A small path uses only newly generated tiles. No legacy layered terrain.
    _path("SmithyApproach",Vector3(13,0.008,-2),Vector2(30,3.4),Vector2(19,2))
    _path("SmithyBranch",Vector3(29,0.010,-3),Vector2(3.3,11.6),Vector2(2,8))
    _path("HomeBranch",Vector3(29,0.012,6),Vector2(3.3,9.5),Vector2(2,6))
    # South-west pasture and western merchant correspond to the approved
    # annotated hub layout; the existing blacksmith positions are unchanged.
    _path("MerchantApproach",Vector3(-15,0.009,-3),Vector2(28,3.3),Vector2(18,2))
    _path("CattlePastureApproach",Vector3(-8,0.009,11.4),Vector2(3.3,21),Vector2(2,14))
    # One full generated dirt tile directly beneath the workshop; source textures unchanged.
    _path("BlacksmithWorkshopDirtFoundation",Vector3(29,0.013,-10),Vector2(6.9,6.7),Vector2(4.53,4.40))

func _path(n:String,where:Vector3,measure:Vector2,repeats:Vector2)->void:
    var node:=MeshInstance3D.new()
    node.name=n
    var m:=PlaneMesh.new()
    m.size=measure
    var mat:=StandardMaterial3D.new()
    mat.albedo_texture=preload("res://generated_ground/dirt.png")
    mat.albedo_color=Color("#cabba2")
    mat.uv1_scale=Vector3(repeats.x,repeats.y,1)
    mat.roughness=1.0
    mat.texture_filter=BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
    m.material=mat
    node.mesh=m
    node.position=where
    add_child(node)

func _static_box(parent:Node, label:String, at:Vector3, dimensions:Vector3)->StaticBody3D:
    var body:=StaticBody3D.new()
    body.name=label
    body.position=at
    var collider:=CollisionShape3D.new()
    var shape:=BoxShape3D.new()
    shape.size=dimensions
    collider.shape=shape
    body.add_child(collider)
    parent.add_child(body)
    return body

func _box_mesh(dims:Vector3, color:Color)->Mesh:
    var box:=BoxMesh.new()
    box.size=dims
    var mat:=StandardMaterial3D.new()
    mat.albedo_color=color
    mat.roughness=0.92
    box.material=mat
    return box

func _simple_box(parent:Node3D,label:String,dims:Vector3,at:Vector3,color:Color)->MeshInstance3D:
    var obj:=MeshInstance3D.new()
    obj.name=label
    obj.mesh=_box_mesh(dims,color)
    obj.position=at
    parent.add_child(obj)
    return obj

func _add_cube(st:SurfaceTool,ctr:Vector3,dim:Vector3)->void:
    var x:=dim.x*0.5
    var y:=dim.y*0.5
    var z:=dim.z*0.5
    var sides=[
        [Vector3(-x,-y,z),Vector3(x,-y,z),Vector3(x,y,z),Vector3(-x,y,z)],
        [Vector3(x,-y,-z),Vector3(-x,-y,-z),Vector3(-x,y,-z),Vector3(x,y,-z)],
        [Vector3(x,-y,z),Vector3(x,-y,-z),Vector3(x,y,-z),Vector3(x,y,z)],
        [Vector3(-x,-y,-z),Vector3(-x,-y,z),Vector3(-x,y,z),Vector3(-x,y,-z)],
        [Vector3(-x,y,z),Vector3(x,y,z),Vector3(x,y,-z),Vector3(-x,y,-z)],
        [Vector3(-x,-y,-z),Vector3(x,-y,-z),Vector3(x,-y,z),Vector3(-x,-y,z)],
    ]
    var uvs=[Vector2(0,1),Vector2(1,1),Vector2(1,0),Vector2(0,0)]
    for quad in sides:
        for tri in [[0,1,2],[0,2,3]]:
            for i in tri:
                st.set_uv(uvs[i])
                st.add_vertex(ctr+quad[i])

func _fence_mesh()->ArrayMesh:
    var st:=SurfaceTool.new()
    st.begin(Mesh.PRIMITIVE_TRIANGLES)
    _add_cube(st,Vector3(-TILE_METERS*0.5,0.67,0),Vector3(0.15,1.38,0.17))
    _add_cube(st,Vector3(0,0.36,0),Vector3(TILE_METERS,0.14,0.085))
    _add_cube(st,Vector3(0,0.78,0),Vector3(TILE_METERS,0.14,0.085))
    st.generate_normals()
    var wood_mat:=StandardMaterial3D.new()
    wood_mat.albedo_color=WOOD
    wood_mat.roughness=0.95
    st.set_material(wood_mat)
    return st.commit() as ArrayMesh

func _boundary_fence()->void:
    var fence_mesh:=_fence_mesh()
    var fence_group:=Node3D.new()
    fence_group.name="BoundaryFence_400TilesPerSide"
    add_child(fence_group)
    for side in 4:
        var multi:=MultiMesh.new()
        multi.transform_format=MultiMesh.TRANSFORM_3D
        multi.mesh=fence_mesh
        multi.instance_count=WORLD_TILES
        for tile in WORLD_TILES:
            var along:float=-HALF+(float(tile)+0.5)*TILE_METERS
            var pos:=Vector3(along,0, -HALF) if side==0 else Vector3(along,0,HALF) if side==1 else Vector3(-HALF,0,along) if side==2 else Vector3(HALF,0,along)
            var rotation:=Basis.IDENTITY if side<2 else Basis(Vector3.UP,PI*0.5)
            multi.set_instance_transform(tile,Transform3D(rotation,pos))
        var render:=MultiMeshInstance3D.new()
        render.name=["North","South","West","East"][side]+"Fence_400Segments"
        render.multimesh=multi
        fence_group.add_child(render)
    # Four long collision walls: cheaper than a collision per fence segment.
    _static_box(fence_group,"NorthBoundary",Vector3(0,0.74,-HALF),Vector3(WORLD_METERS,1.48,0.23))
    _static_box(fence_group,"SouthBoundary",Vector3(0,0.74, HALF),Vector3(WORLD_METERS,1.48,0.23))
    _static_box(fence_group,"WestBoundary",Vector3(-HALF,0.74,0),Vector3(0.23,1.48,WORLD_METERS))
    _static_box(fence_group,"EastBoundary",Vector3( HALF,0.74,0),Vector3(0.23,1.48,WORLD_METERS))

func _buildings()->void:
    workshop=(load(WORKSHOP_PATH) as PackedScene).instantiate() as Node3D
    workshop.name="BlacksmithWorkshop"
    workshop.position=Vector3(29,0,-10)
    workshop.rotation_degrees.y=0 # 90 degrees clockwise from the prior +90 yaw
    # The source's 4m max span is now 6m: one additional metre beyond
    # the previously approved 5m workshop. Raw source geometry untouched.
    workshop.scale=Vector3.ONE*(6.0/4.0)
    add_child(workshop)
    # Match the rotated workshop back wall; avoid blocking the open workshop entrance.
    _static_box(self,"WorkshopBackWallCollider",Vector3(29,1.5,-12.4),Vector3(5.55,3.0,0.27))
    var home:Node3D=(load(HOUSE_PATH) as PackedScene).instantiate() as Node3D
    home.name="BlacksmithHouse"
    home.position=Vector3(29,0,11.5)
    home.rotation_degrees.y=-90
    # The supplied house gains two metres over its original 4.6m widest span.
    home.scale=Vector3.ONE*(6.6/4.6)
    add_child(home)
    _static_box(self,"BlacksmithHouseCollider",Vector3(29,2.30,11.5),Vector3(6.386,4.591,5.954))

func _merchant_and_farm()->void:
    _merchant_house()
    _farm()

func _merchant_house()->void:
    # Keep world.gd in charge of the player, camera, UI and gameplay state.
    var merchant:Node3D=(load(MERCHANT_HOUSE_PATH) as PackedScene).instantiate() as Node3D
    merchant.name="MerchantHouse"
    merchant.position=Vector3(-29,0,-7)
    merchant.rotation_degrees.y=90
    add_child(merchant)
    # Converted FBX was uniformly normalized to 6.6m maximum span.
    _static_box(self,"MerchantHouseCollider",Vector3(-29,2.31,-7),Vector3(6.20,4.62,6.70))

func _farm()->void:
    var pasture:=Node3D.new()
    pasture.name="CattleFarmland"
    add_child(pasture)
    var center:=Vector3(-8,0,29)
    var span_x:int=11
    var span_z:int=8
    var width:float=float(span_x)*TILE_METERS
    var depth:float=float(span_z)*TILE_METERS
    var xmin:float=center.x-width*0.5
    var xmax:float=center.x+width*0.5
    var zmin:float=center.z-depth*0.5
    var zmax:float=center.z+depth*0.5
    var fence_mesh:=_fence_mesh()
    var fence:=Node3D.new()
    fence.name="CowPastureFence"
    pasture.add_child(fence)
    for side in 4:
        var side_length:int=span_x if side<2 else span_z
        var instancing:=MultiMesh.new()
        instancing.transform_format=MultiMesh.TRANSFORM_3D
        instancing.mesh=fence_mesh
        instancing.instance_count=side_length
        for i in side_length:
            var mid:float=(float(i)+0.5)*TILE_METERS
            var pos:=Vector3(xmin+mid,0,zmin) if side==0 else Vector3(xmin+mid,0,zmax) if side==1 else Vector3(xmin,0,zmin+mid) if side==2 else Vector3(xmax,0,zmin+mid)
            var basis:=Basis.IDENTITY if side<2 else Basis(Vector3.UP,PI*0.5)
            instancing.set_instance_transform(i,Transform3D(basis,pos))
        var group:=MultiMeshInstance3D.new()
        group.name=["North","South","West","East"][side]+"CowFence"
        group.multimesh=instancing
        fence.add_child(group)
    # Four inexpensive collision walls close the pen around all three cows.
    _static_box(fence,"NorthCowFenceCollider",Vector3(center.x,0.74,zmin),Vector3(width,1.48,0.23))
    _static_box(fence,"SouthCowFenceCollider",Vector3(center.x,0.74,zmax),Vector3(width,1.48,0.23))
    _static_box(fence,"WestCowFenceCollider",Vector3(xmin,0.74,center.z),Vector3(0.23,1.48,depth))
    _static_box(fence,"EastCowFenceCollider",Vector3(xmax,0.74,center.z),Vector3(0.23,1.48,depth))
    var cow_places:=[Vector3(-12.2,0,26.1),Vector3(-5.3,0,28.4),Vector3(-10.2,0,32)]
    var clips:=["cattle_idle","cattle_idle01","cattle_idle02"]
    for i in 3:
        var cow:Node3D=(load(PASTURE_COW_PATH) as PackedScene).instantiate() as Node3D
        cow.name="PastureCow%d" % (i+1)
        pasture.add_child(cow)
        var rig:=_find_skinned_rig(cow)
        var player:=cow.find_child("AnimationPlayer",true,false) as AnimationPlayer
        if rig==null or rig.get_bone_count()!=33 or player==null:
            push_error("COW_ASSET_GATE: supplied 33-bone source rig missing on "+cow.name)
            continue
        for name in ["cattle_Frun","cattle_Fwalk","cattle_alert","cattle_dead","cattle_idle","cattle_idle01","cattle_idle02"]:
            if not player.has_animation(name):
                push_error("COW_ASSET_GATE: missing original source animation "+name)
                return
        var bounds:=_source_mesh_bounds(cow)
        var horizontal:=maxf(bounds.size.x,bounds.size.z)
        if horizontal<=0.0:
            push_error("COW_ASSET_GATE: original mesh has no usable bounds")
            return
        cow.scale=Vector3.ONE*(2.7/horizontal)
        cow.position=cow_places[i]+Vector3(0,-bounds.position.y*cow.scale.y,0)
        cow.rotation_degrees.y=[-35.0,105.0,225.0][i]
        # Duplicate source clip only to make a looping static ambient idle.
        # The original animation library, skin and every source bone stay intact.
        var animated:=player.get_animation(clips[i]).duplicate(true) as Animation
        animated.loop_mode=Animation.LOOP_LINEAR
        var lib:=AnimationLibrary.new()
        lib.add_animation("PastureIdle",animated)
        if player.add_animation_library("Pasture",lib)!=OK:
            push_error("COW_ASSET_GATE: could not install looping source idle")
            return
        player.play("Pasture/PastureIdle")
        player.seek(float(i)*0.43,true)
    var wagon:Node3D=(load(HAY_WAGON_PATH) as PackedScene).instantiate() as Node3D
    wagon.name="HayWagonNearPasture"
    pasture.add_child(wagon)
    var wagon_bounds:=_source_mesh_bounds(wagon)
    var wagon_horizontal:=maxf(wagon_bounds.size.x,wagon_bounds.size.z)
    if wagon_horizontal<=0.0:
        push_error("HAY_WAGON_ASSET_GATE: original wagon mesh has no usable bounds")
        return
    wagon.scale=Vector3.ONE*(3.4/wagon_horizontal)
    wagon.position=Vector3(-8,0,38.8)+Vector3(0,-wagon_bounds.position.y*wagon.scale.y,0)
    wagon.rotation_degrees.y=90
    _static_box(pasture,"HayWagonCollider",Vector3(-8,0.8,38.8),Vector3(3.7,1.6,2.0))
    print("HUB_MERCHANT_FARMLAND_READY house=1 cows=3 fenced=11x8 hay_wagon=1 cow_bones=33")

func _source_mesh_bounds(actor:Node3D)->AABB:
    var minimum:=Vector3(INF,INF,INF)
    var maximum:=Vector3(-INF,-INF,-INF)
    for mesh_node in actor.find_children("*","MeshInstance3D",true,false):
        var part:=mesh_node as MeshInstance3D
        var tr:=actor.global_transform.affine_inverse()*part.global_transform
        for k in 8:
            var point:Vector3=tr*part.get_aabb().get_endpoint(k)
            minimum=minimum.min(point)
            maximum=maximum.max(point)
    if not is_finite(minimum.x):
        return AABB()
    return AABB(minimum,maximum-minimum)

func _find_skinned_rig(actor:Node)->Skeleton3D:
    return actor.find_child("Skeleton3D",true,false) as Skeleton3D

func workshop_anvil_face()->Vector3:
    return workshop.to_global(WORKSHOP_ANVIL_FACE)

func _blacksmith()->void:
    blacksmith=(load(MINOTAUR_PATH) as PackedScene).instantiate() as Node3D
    blacksmith.name="IronhideMinotaurBlacksmith"
    # Fit the authored downswing to the anvil built into the workshop mesh.
    var face:=workshop_anvil_face()
    blacksmith.position=Vector3(face.x-0.9887,workshop.position.y,face.z+0.8267)
    blacksmith.rotation_degrees.y=180
    add_child(blacksmith)
    blacksmith_rig=_find_skinned_rig(blacksmith)
    var original_anims=blacksmith.find_child("AnimationPlayer",true,false) as AnimationPlayer
    if blacksmith_rig==null or original_anims==null or not original_anims.has_animation("Attack"):
        push_error("HUB_ASSET_GATE: replacement Minotaur original Attack animation missing")
        return
    if blacksmith_rig.get_bone_count()!=28:
        push_error("HUB_ASSET_GATE: replacement Minotaur original 28-bone rig mismatch")
        return
    for needed in ["Running","Walking"]:
        if not original_anims.has_animation(needed):
            push_error("HUB_ASSET_GATE: replacement Minotaur original source clip missing: "+needed)
            return
    hammer=null
    # The supplied Attack is an original full-body animation. Duplicate it
    # only for runtime looping; retain its source 56-channel track unchanged.
    var original_attack:Animation=original_anims.get_animation("Attack")
    var looped:Animation=original_attack.duplicate(true)
    looped.loop_mode=Animation.LOOP_LINEAR
    var library:=AnimationLibrary.new()
    library.add_animation("AttackLoop",looped)
    original_anims.add_animation_library("HubIdle",library)
    original_anims.play("HubIdle/AttackLoop")
    original_anims.speed_scale=1.0
    print("HUB_REPLACEMENT_MINOTAUR_READY bones=",blacksmith_rig.get_bone_count(),
        " source_animations=Attack,Running,Walking maul=removed")

func _elf_staff()->void:
    elf_actor=(load(ELF_PATH) as PackedScene).instantiate() as Node3D
    elf_actor.name="VaelithAstralElf"
    elf_actor.position=Vector3(4.2,0,1.5)
    elf_actor.rotation_degrees.y=165
    add_child(elf_actor)
    var skeleton:=_find_skinned_rig(elf_actor)
    if skeleton==null:
        push_error("HUB_ASSET_GATE: Elf source skeleton missing")
        return
    var animator:=elf_actor.find_child("AnimationPlayer",true,false) as AnimationPlayer
    if animator==null or skeleton.get_bone_count()!=28:
        push_error("HUB_ASSET_GATE: Vaelith original 28-bone rig or animator missing")
        return
    # Vaelith's supplied GLB has Running/Walking/Skating, no source idle.
    # Use the already-authorized 28-bone rest-aware source Shifter retarget,
    # preserving all supplied 28 bones and Vae's original source animations.
    var idle_reference:Node3D=(load(SHIFTER_SOURCE_PATH) as PackedScene).instantiate() as Node3D
    idle_reference.name="TemporaryShifterIdleReference"
    add_child(idle_reference)
    var report:Dictionary=IDLE_RETARGET.install(elf_actor,idle_reference)
    idle_reference.free()
    if not bool(report.get("ok",false)) or not animator.has_animation("origin_retarget/Idle_10"):
        push_error("HUB_ASSET_GATE: Vaelith original-source idle retarget failed "+str(report))
        return
    for mapped in report.get("reports",[]):
        if not mapped.get("unmapped_track_bones",[]).is_empty():
            push_error("HUB_ASSET_GATE: Vaelith idle source bone map incomplete")
            return
    animator.play("origin_retarget/Idle_10")
    print("HUB_VAELITH_ORIGINAL_IDLE_RETARGET_OK bones=",skeleton.get_bone_count())

func _portal_and_bounty()->void:
    # The two supplied portal models share identical geometry but have distinct
    # authored OFF/ON PBR appearances. Keep both intact and switch visibility.
    var portal:=Node3D.new()
    portal.name="ArcanePortalNearVaelith"
    portal.position=Vector3(8.5,0,1.5)
    # The authored portal is approximately 3 m tall. Scale only its parent
    # transform to add 2 m without rewriting either supplied GLB.
    portal.scale=Vector3(1.0,5.0/3.0,1.0)
    portal.rotation_degrees.y=180.0
    add_child(portal)
    portal_off_model=(load(PORTAL_OFF_PATH) as PackedScene).instantiate() as Node3D
    portal_off_model.name="PortalOffState"
    portal.add_child(portal_off_model)
    portal_on_model=(load(PORTAL_ON_PATH) as PackedScene).instantiate() as Node3D
    portal_on_model.name="PortalOnState"
    portal_on_model.visible=false
    portal.add_child(portal_on_model)
    # Bake collision from the exact supplied OFF geometry, including each stair.
    # Keep the collision independent of OFF/ON visibility and nonuniform scaling.
    var faces:=PackedVector3Array()
    for part in portal_off_model.find_children("*","MeshInstance3D",true,false):
        for vertex in part.mesh.get_faces():
            faces.append(global_transform.affine_inverse()*part.global_transform*vertex)
    var portal_body:=StaticBody3D.new()
    portal_body.name="PortalGeometryCollision"
    var shape:=ConcavePolygonShape3D.new()
    shape.set_faces(faces)
    var collision:=CollisionShape3D.new()
    collision.shape=shape
    portal_body.add_child(collision)
    add_child(portal_body)
    # Preserve the existing solid gateway on both states, behind the landing.
    _static_box(portal,"PortalSurfaceCollision",Vector3(0.0,1.65,-0.65),Vector3(2.15,2.0,0.16))
    _portal_dirt_foundation()
    set_portal_active(false)

    # The cartographer's shrine serves as the bounty board, immediately beside
    # Vaelith's standing area and facing the approach from the playable clearing.
    var board:Node3D=(load(BOUNTY_BOARD_PATH) as PackedScene).instantiate() as Node3D
    board.name="BountyBoardCartographersShrine"
    board.position=Vector3(1.1,0,3.45)
    board.rotation_degrees.y=0.0
    add_child(board)
    # The board is a solid world prop; keep the collision separate from the
    # imported mesh/materials so its source asset remains untouched.
    _static_box(board,"BountyBoardCollision",Vector3(0.0,1.25,0.0),Vector3(3.0,2.5,1.0))
    print("HUB_PORTAL_BOUNTY_READY portal_off_default=true portal_pos=",portal.position,
        " bounty_board_pos=",board.position)

func set_portal_active(active:bool)->void:
    portal_active=active
    if is_instance_valid(portal_off_model):
        portal_off_model.visible=not active
    if is_instance_valid(portal_on_model):
        portal_on_model.visible=active

func _gnome_player()->void:
    gnome_actor=CharacterBody3D.new()
    gnome_actor.name="PlayableUnknownGnome"
    gnome_actor.position=Vector3(3.1,0,0.2)
    gnome_actor.motion_mode=CharacterBody3D.MOTION_MODE_GROUNDED
    gnome_actor.floor_snap_length=0.18
    gnome_actor.safe_margin=0.04
    gnome_actor.collision_layer=1
    gnome_actor.collision_mask=1
    var capsule:=CapsuleShape3D.new()
    capsule.radius=0.24
    capsule.height=1.18
    var body_collision:=CollisionShape3D.new()
    body_collision.name="GnomeCapsuleCollision"
    body_collision.shape=capsule
    body_collision.position.y=capsule.height*0.5+0.025
    gnome_actor.add_child(body_collision)
    add_child(gnome_actor)
    gnome_visual=(load(GNOME_PATH) as PackedScene).instantiate() as Node3D
    gnome_visual.name="OriginalGnomeModel"
    gnome_actor.add_child(gnome_visual)
    gnome_rig=_find_skinned_rig(gnome_visual)
    gnome_animator=gnome_visual.find_child("AnimationPlayer",true,false) as AnimationPlayer
    if gnome_rig==null or gnome_rig.get_bone_count()!=28 or gnome_animator==null:
        push_error("HUB_GNOME_GATE: Gnome original source rig missing or incompatible")
        return
    if not gnome_animator.has_animation("Walking") or not gnome_animator.has_animation("Running"):
        push_error("HUB_GNOME_GATE: Missing supplied walking/running animation")
        return
    # Walking at zero motion is paused at its standing sample, never rest-pose replacement.
    gnome_animator.play("Walking")
    gnome_animator.seek(0.1,true)
    gnome_animator.pause()
    camera_focus=gnome_actor.global_position+Vector3(0,0.9,0)
    camera_zoom=14.5

func _set_playable_origin(origin_id:String)->void:
    if origin_id not in ["unknown_gnome","unknown_shifter"] or not is_instance_valid(gnome_actor):return
    if origin_id==active_origin_id:return
    var scene:PackedScene=load(SHIFTER_SOURCE_PATH if origin_id=="unknown_shifter" else GNOME_PATH) as PackedScene
    var candidate:Node3D=scene.instantiate() as Node3D
    var original_rig:=_find_skinned_rig(candidate)
    var animations:=candidate.find_child("AnimationPlayer",true,false) as AnimationPlayer
    if original_rig==null or original_rig.get_bone_count()!=28 or animations==null:
        candidate.free()
        push_error("HUB_CHARACTER_GATE: Original character rig or animation player unavailable")
        return
    for clip in ["Walking","Running"]:
        if not animations.has_animation(clip):
            candidate.free()
            push_error("HUB_CHARACTER_GATE: Missing supplied "+clip+" for "+origin_id)
            return
    if is_instance_valid(gnome_visual):
        gnome_actor.remove_child(gnome_visual)
        gnome_visual.queue_free()
    candidate.name="OriginalShifterModel" if origin_id=="unknown_shifter" else "OriginalGnomeModel"
    gnome_actor.add_child(candidate)
    gnome_visual=candidate
    gnome_rig=original_rig
    gnome_animator=animations
    active_origin_id=origin_id
    gnome_actor.name="PlayableUnknownShifter" if origin_id=="unknown_shifter" else "PlayableUnknownGnome"
    var capsule=gnome_actor.get_node("GnomeCapsuleCollision") as CollisionShape3D
    (capsule.shape as CapsuleShape3D).height=1.65 if origin_id=="unknown_shifter" else 1.18
    capsule.position.y=(capsule.shape as CapsuleShape3D).height*0.5+0.025
    gnome_animator.play("Idle_03" if origin_id=="unknown_shifter" and gnome_animator.has_animation("Idle_03") else "Walking")
    gnome_animator.seek(0.1,true)
    gnome_animator.pause()
    var hint=get_node_or_null("HubUI/ControlsRoot/HubControlsHint") as Label
    if hint!=null:hint.text=_controls_text()
    var actor_switch=get_node_or_null("HubUI/ControlsRoot/SwitchHubCharacter") as Button
    if actor_switch!=null:actor_switch.text="Switch: Gnome / Shifter"

func _movement_axes()->Vector2:
    var travel:=gnome_move_input
    if Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT):travel.x-=1.0
    if Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT):travel.x+=1.0
    if Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP):travel.y+=1.0
    if Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN):travel.y-=1.0
    return travel.limit_length(1.0)

func _gnome_step(delta:float, axis:Vector2, sprint:bool=false)->void:
    if not is_instance_valid(gnome_actor) or not is_instance_valid(gnome_animator):return
    var toward:=Vector3(sin(camera_yaw),0,cos(camera_yaw))
    var side:=Vector3(toward.z,0,-toward.x)
    var move:Vector3=side*axis.x+toward*axis.y
    move=move.normalized() if move.length_squared()>0.0001 else Vector3.ZERO
    var pace:float=(30.0*0.3048/6.0) * (2.0 if sprint else 1.0) if active_origin_id=="unknown_shifter" else GNOME_RUN_SPEED if sprint else GNOME_SPEED
    gnome_actor.velocity.x=move.x*pace
    gnome_actor.velocity.z=move.z*pace
    gnome_actor.velocity.y-=20.0*delta if not gnome_actor.is_on_floor() else 0.0
    if gnome_actor.is_on_floor() and gnome_actor.velocity.y<0.0:gnome_actor.velocity.y=0.0
    gnome_actor.move_and_slide()
    # Boundary also enforced numerically so the player never crosses the 400-tile fence.
    gnome_actor.global_position.x=clampf(gnome_actor.global_position.x,-HALF+0.5,HALF-0.5)
    gnome_actor.global_position.z=clampf(gnome_actor.global_position.z,-HALF+0.5,HALF-0.5)
    if move.length_squared()>0.001:
        # Original gnome front faces -Z; rotate model (not its source rig).
        gnome_visual.rotation.y=atan2(-move.x,-move.z)
        var wanted:="Running" if sprint else "Walking"
        if gnome_animator.current_animation!=wanted or not gnome_animator.is_playing():
            gnome_animator.play(wanted)
    else:
        if gnome_animator.is_playing():
            gnome_animator.play("Idle_03" if active_origin_id=="unknown_shifter" and gnome_animator.has_animation("Idle_03") else "Walking")
            gnome_animator.seek(0.1,true)
            gnome_animator.pause()

func _physics_process(delta:float)->void:
    if follow_gnome:
        _gnome_step(delta,_movement_axes(),Input.is_key_pressed(KEY_SHIFT) or gnome_sprint)
        if is_instance_valid(gnome_actor):
            camera_focus=gnome_actor.global_position+Vector3(0,0.85,0)

func _toggle_gnome_camera()->void:
    follow_gnome=not follow_gnome
    if follow_gnome and is_instance_valid(gnome_actor):
        camera_focus=gnome_actor.global_position+Vector3(0,0.85,0)
        camera_zoom=14.5
    elif not follow_gnome:
        camera_zoom=25.0
    var hint=get_node_or_null("HubUI/ControlsRoot/HubControlsHint") as Label
    if hint!=null:hint.text=_controls_text()

func _controls_text()->String:
    var label:="SHIFTER" if active_origin_id=="unknown_shifter" else "GNOME"
    return "%s: WASD walk  |  Shift run  |  Wheel zoom  |  Tab free camera" % label if follow_gnome else "FREE CAMERA: WASD move  |  Shift faster  |  Wheel zoom  |  Tab return to character"

func _camera()->void:
    hub_camera=Camera3D.new()
    hub_camera.name="HubFreeCamera"
    hub_camera.projection=Camera3D.PROJECTION_ORTHOGONAL
    hub_camera.size=camera_zoom
    hub_camera.near=0.08
    hub_camera.far=880.0
    add_child(hub_camera)
    hub_camera.current=true
    _update_camera(1.0)

func _update_camera(delta:float)->void:
    if hub_camera==null: return
    camera_focus.x=clampf(camera_focus.x,-HALF+2,HALF-2)
    camera_focus.z=clampf(camera_focus.z,-HALF+2,HALF-2)
    var offset:=Vector3(sin(camera_yaw)*30,34,cos(camera_yaw)*30)
    var goal:=camera_focus+offset
    hub_camera.position=hub_camera.position.lerp(goal,clampf(delta*8.0,0,1))
    hub_camera.look_at(camera_focus,Vector3.UP)
    hub_camera.size=lerpf(hub_camera.size,camera_zoom,clampf(delta*12.0,0,1))

func _release_distant_group(names:Array[String])->void:
    # Remove the nodes from the live tree and drop the retained source scene
    # references. All original models and their animations remain on disk.
    for node_name in names:
        var node:=get_node_or_null(node_name)
        if node!=null:
            remove_child(node)
            node.queue_free()

func _stream_distant_hub()->void:
    if not is_instance_valid(stream_target):
        return
    var pos:Vector3=stream_target.global_position
    var desired:Array[String]=_preferred_stream_groups(pos)
    var released_previous_group:bool=false
    # Unload before acquiring any new zone, preventing two distant groups
    # from remaining in memory during a walk across the hub.
    if _blacksmith_loaded and (pos.distance_to(Vector3(29,0,0))>stream_unload_radius or not desired.has("blacksmith")):
        _release_distant_group(["BlacksmithWorkshop","WorkshopBackWallCollider",
            "BlacksmithHouse","BlacksmithHouseCollider","IronhideMinotaurBlacksmith"])
        workshop=null
        blacksmith=null
        blacksmith_rig=null
        hammer=null
        _blacksmith_loaded=false
        released_previous_group=true
        print("HUB_MOBILE_UNLOAD blacksmith")
    if _merchant_loaded and (pos.distance_to(Vector3(-29,0,-7))>stream_unload_radius or not desired.has("merchant")):
        _release_distant_group(["MerchantHouse","MerchantHouseCollider"])
        _merchant_loaded=false
        released_previous_group=true
        print("HUB_MOBILE_UNLOAD merchant")
    if _farm_loaded and (pos.distance_to(Vector3(-8,0,29))>stream_unload_radius or not desired.has("farm")):
        _release_distant_group(["CattleFarmland"])
        _farm_loaded=false
        released_previous_group=true
        print("HUB_MOBILE_UNLOAD farm")
    # Give Godot an entire frame to dispose of queued scene nodes before
    # opening another group's high-resolution source textures.
    if released_previous_group:
        return
    # At most one distant group enters the tree per update, reducing peak
    # decoded texture and mesh allocations without changing source fidelity.
    if not _blacksmith_loaded and desired.has("blacksmith"):
        _buildings()
        _blacksmith()
        _blacksmith_loaded=true
        print("HUB_MOBILE_LOAD blacksmith static_mb=",roundi(OS.get_static_memory_usage()/1048576.0))
        return
    if not _merchant_loaded and desired.has("merchant"):
        _merchant_house()
        _merchant_loaded=true
        print("HUB_MOBILE_LOAD merchant static_mb=",roundi(OS.get_static_memory_usage()/1048576.0))
        return
    if not _farm_loaded and desired.has("farm"):
        _farm()
        _farm_loaded=true
        print("HUB_MOBILE_LOAD farm static_mb=",roundi(OS.get_static_memory_usage()/1048576.0))

func _process(delta:float)->void:
    if scenery_only:
        if mobile_streaming_enabled:
            _stream_elapsed+=delta
            if _stream_elapsed>=0.25:
                _stream_elapsed=0.0
                _stream_distant_hub()
        return
    if follow_gnome:
        _update_camera(delta)
        return
    var travel:=Vector2.ZERO
    if Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT):travel.x-=1
    if Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT):travel.x+=1
    if Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP):travel.y-=1
    if Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN):travel.y+=1
    if travel.length_squared()>0:
        travel=travel.normalized()
        var velocity:=24.0 if Input.is_key_pressed(KEY_SHIFT) else 8.0
        var toward:=Vector3(sin(camera_yaw),0,cos(camera_yaw))
        var side:=Vector3(toward.z,0,-toward.x)
        camera_focus+=(side*travel.x+toward*travel.y)*velocity*delta
    _update_camera(delta)

func _unhandled_input(event:InputEvent)->void:
    if event is InputEventKey and event.pressed and event.keycode==KEY_ESCAPE:
        _exit_hub()
    if event is InputEventKey and event.pressed and not event.echo and event.keycode==KEY_TAB:
        _toggle_gnome_camera()
    if event is InputEventMouseButton and event.pressed:
        if event.button_index==MOUSE_BUTTON_WHEEL_UP:camera_zoom=maxf(6.0,camera_zoom*0.88)
        if event.button_index==MOUSE_BUTTON_WHEEL_DOWN:camera_zoom=minf(85.0,camera_zoom/0.88)
    if event is InputEventMouseMotion:
        if Input.is_mouse_button_pressed(MOUSE_BUTTON_MIDDLE) or Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT):
            _pan_view(event.relative)
    if event is InputEventScreenTouch:
        if event.pressed:
            touches[event.index]=event.position
            if follow_gnome and mobile_left_touch<0 and event.position.x<get_viewport().get_visible_rect().size.x*0.46:
                mobile_left_touch=event.index
                touch_movement_origin=event.position
        else:
            touches.erase(event.index)
            if event.index==mobile_left_touch:
                mobile_left_touch=-1
                gnome_move_input=Vector2.ZERO
    if event is InputEventScreenDrag:
        if follow_gnome and event.index==mobile_left_touch:
            var touch_vector:Vector2=event.position-touch_movement_origin
            gnome_move_input=Vector2(touch_vector.x,-touch_vector.y).limit_length(72.0)/72.0
            touches[event.index]=event.position
            return
        if touches.size()==1:
            _pan_view(event.relative)
        elif touches.size()>=2:
            var keys=touches.keys()
            var old_distance=(touches[keys[0]]-touches[keys[1]]).length()
            touches[event.index]=event.position
            var new_distance=(touches[keys[0]]-touches[keys[1]]).length()
            if old_distance>5 and new_distance>5:
                camera_zoom=clampf(camera_zoom*old_distance/new_distance,6.0,85.0)
        touches[event.index]=event.position

func _pan_view(pixels:Vector2)->void:
    var right:=Vector3(cos(camera_yaw),0,-sin(camera_yaw))
    var forward:=Vector3(sin(camera_yaw),0,cos(camera_yaw))
    var meters_per_pixel:=camera_zoom/maxf(320.0,get_viewport().get_visible_rect().size.y)
    camera_focus+=(right*(-pixels.x)+forward*(-pixels.y))*meters_per_pixel

func _hud()->void:
    var overlay:=CanvasLayer.new()
    overlay.name="HubUI"
    add_child(overlay)
    var panel:=Control.new()
    panel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    panel.name="ControlsRoot"
    overlay.add_child(panel)
    panel.mouse_filter=Control.MOUSE_FILTER_IGNORE
    var back:=Button.new()
    back.name="ReturnToMainMenu"
    back.text="Return to Main Menu" if ResourceLoader.exists("res://front_menu.tscn") else "Exit Hub Preview"
    back.position=Vector2(18,18)
    back.custom_minimum_size=Vector2(190,44)
    back.size=Vector2(190,44)
    var border:=StyleBoxFlat.new()
    border.bg_color=Color("#12191ddd")
    border.border_color=Color("#c8aa73")
    border.set_border_width_all(1)
    back.add_theme_stylebox_override("normal",border)
    back.pressed.connect(_exit_hub)
    panel.add_child(back)
    var controls:=Label.new()
    controls.name="HubControlsHint"
    controls.text=_controls_text()
    controls.position=Vector2(19,72)
    controls.add_theme_color_override("font_color",Color("#f0dfc0"))
    controls.add_theme_font_size_override("font_size",15)
    panel.add_child(controls)
    var toggle:=Button.new()
    toggle.name="ToggleFreeCamera"
    toggle.text="Toggle Free Camera / Character"
    toggle.position=Vector2(18,110)
    toggle.size=Vector2(235,42)
    toggle.add_theme_stylebox_override("normal",border)
    toggle.pressed.connect(_toggle_gnome_camera)
    panel.add_child(toggle)
    var origin_button:=Button.new()
    origin_button.name="SwitchHubCharacter"
    origin_button.text="Switch: Gnome / Shifter"
    origin_button.position=Vector2(18,160)
    origin_button.size=Vector2(235,42)
    origin_button.add_theme_stylebox_override("normal",border)
    origin_button.pressed.connect(func():_set_playable_origin("unknown_gnome" if active_origin_id=="unknown_shifter" else "unknown_shifter"))
    panel.add_child(origin_button)

func _exit_hub()->void:
    if ResourceLoader.exists("res://front_menu.tscn"):
        get_tree().change_scene_to_file("res://front_menu.tscn")
    else:
        get_tree().quit()

func _training_dummies()->void:
    var group:=Node3D.new()
    group.name="TrainingDummies"
    add_child(group)
    var positions:=[Vector3(36,0,-5),Vector3(38,0,-5),Vector3(37,0,-3),Vector3(40,0,3),Vector3(39,0,10)]
    for index in positions.size():
        var dummy:=preload("res://training_dummy.gd").new()
        dummy.name="TrainingDummy%d" % (index+1)
        dummy.position=positions[index]
        dummy.rotation_degrees.y=90
        group.add_child(dummy)

func _portal_dirt_foundation()->void:
    var surface:=SurfaceTool.new()
    surface.begin(Mesh.PRIMITIVE_TRIANGLES)
    var points:Array[Vector3]=[]
    for i in 40:
        var angle:=TAU*float(i)/40.0
        var irregular:=1.0+0.055*sin(angle*5.0)+0.035*cos(angle*9.0)
        points.append(Vector3(cos(angle)*3.0*irregular,0.004,sin(angle)*2.45*irregular))
    for i in points.size():
        for p in [Vector3(0,0.004,0),points[(i+1)%points.size()],points[i]]:
            surface.set_normal(Vector3.UP)
            surface.set_uv(Vector2(p.x,p.z)/1.524)
            surface.add_vertex(p)
    var mesh:=MeshInstance3D.new()
    mesh.name="PortalDirtFoundation"
    mesh.mesh=surface.commit()
    var dirt:=StandardMaterial3D.new()
    dirt.albedo_texture=preload("res://generated_ground/dirt.png")
    dirt.roughness=1.0
    dirt.cull_mode=BaseMaterial3D.CULL_DISABLED
    mesh.material_override=dirt
    mesh.position=Vector3(8.5,0,1.5)
    add_child(mesh)
