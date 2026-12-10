extends Node3D
## Lightweight, short-lived spell readability effects. Gameplay resolution remains
## owned by world.gd; these meshes are presentation-only and never collide.
var spell_id:String=""
var start_point:Vector3=Vector3.ZERO
var end_point:Vector3=Vector3.ZERO
var has_target:bool=false
const IMPACT_SECONDS=0.5
const SIGNATURE=preload("res://spell_signature_vfx.gd")
const TRAVEL_SECONDS=0.24
const TYPES={"fire":"#ff7b25","necrotic":"#a78ac5","poison":"#85be38","cold":"#8adfff","lightning":"#75baff","acid":"#b4de43","radiant":"#ffe09a","force":"#b8a1ff","thunder":"#b2d7ed"}
var damage_type:String=""
var area_radius:float=0.0
var impact_delay:float=0.0

func configure(spell:String,origin:Vector3,destination:Vector3,targeted:bool,kind:String="",radius:float=0.0)->void:
    damage_type=kind
    area_radius=radius
    spell_id=spell
    start_point=origin
    end_point=destination
    has_target=targeted

func _ready()->void:
    var detail:Dictionary=preload("res://level_one_spells.gd").detail(spell_id)
    var damage:Array=detail.get("damage",[])
    if damage_type.is_empty() and damage.size()>=3:damage_type=str(damage[2])
    var tint:Color=Color(TYPES.get(damage_type,"#d7c5ff"))
    if detail.has("heal"):tint=Color("#80e6b2")
    if spell_id in ["Shield","Shield of Faith","Blade Ward","Mage Armor","Bless","Guidance","Resistance","Light","Divine Favor","Sanctuary"]:tint=Color("#f0d38a")
    if spell_id in ["Create or Destroy Water","Fog Cloud"]:tint=Color("#a1d2ef")
    if SIGNATURE.handles(spell_id):
        # Wizard and Forest Gnome spells each have their own look; area
        # spells keep the outline so the affected ground stays readable.
        if area_radius>0.0:_area_burst(tint)
        SIGNATURE.build(self,spell_id,tint)
    elif area_radius>0.0:
        _area_burst(tint)
    else:
        match spell_id:
            "Poison Spray":_beam(tint,0.42,0.12,0.28)
            "Ray of Frost","Ray of Sickness":_beam(tint,0.045,0.045,0.22)
            "Shocking Grasp","Witch Bolt":_lightning(tint)
            "True Strike":_reticle(tint)
            _:
                if has_target:
                    impact_delay=TRAVEL_SECONDS
                    _projectile(tint)
                else:
                    _ward(tint)
    _identity_mark()
    # Free the parent as well as its temporary meshes. Repeated casts must not leak.
    var lifetime:=create_tween()
    lifetime.tween_interval(impact_delay+IMPACT_SECONDS+0.02)
    lifetime.tween_callback(queue_free)

func _material(color:Color)->StandardMaterial3D:
    var material:=StandardMaterial3D.new()
    material.albedo_color=color
    material.emission_enabled=true
    material.emission=color
    material.emission_energy_multiplier=2.2
    material.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
    material.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
    material.no_depth_test=false
    return material

func _projectile(tint:Color)->void:
    var orb:=MeshInstance3D.new()
    var mesh:=SphereMesh.new()
    mesh.radius=0.13 if spell_id!="Chill Touch" else 0.17
    mesh.height=mesh.radius*2.0
    mesh.radial_segments=12
    mesh.rings=8
    orb.mesh=mesh
    orb.material_override=_material(tint)
    orb.position=start_point
    add_child(orb)
    if spell_id=="Chill Touch":
        var halo:=MeshInstance3D.new()
        var ring:=TorusMesh.new()
        ring.inner_radius=0.13
        ring.outer_radius=0.18
        halo.mesh=ring
        halo.material_override=_material(Color("#d1fff1"))
        halo.position=start_point
        add_child(halo)
        var halo_tween=create_tween()
        halo_tween.tween_property(halo,"global_position",end_point,0.24)
        halo_tween.parallel().tween_property(halo,"rotation",Vector3(2.4,1.8,0.7),0.24)
        halo_tween.tween_callback(halo.queue_free)
    var tween:=create_tween()
    tween.tween_property(orb,"global_position",end_point,0.24)
    tween.parallel().tween_property(orb,"scale",Vector3.ONE*0.45,0.24)
    tween.tween_callback(orb.queue_free)
    if has_target:_impact_ring(tint,impact_delay)

func _beam(tint:Color,top:float,bottom:float,duration:float)->void:
    var distance:=maxf(start_point.distance_to(end_point),0.1)
    var beam:=MeshInstance3D.new()
    var mesh:=CylinderMesh.new()
    mesh.top_radius=top
    mesh.bottom_radius=bottom
    mesh.height=distance
    mesh.radial_segments=8
    beam.mesh=mesh
    beam.material_override=_material(tint)
    add_child(beam)
    beam.position=(start_point+end_point)*0.5
    beam.look_at(end_point,Vector3.UP)
    beam.rotate_object_local(Vector3.RIGHT,PI*0.5)
    var tween:=create_tween()
    tween.tween_property(beam,"scale",Vector3(0.2,1.0,0.2),duration)
    tween.parallel().tween_property(beam.material_override,"albedo_color",Color(tint.r,tint.g,tint.b,0.0),duration)
    tween.tween_callback(beam.queue_free)
    if has_target:_impact_ring(tint)

func _lightning(tint:Color)->void:
    for i in 3:
        var offset:=Vector3(float(i-1)*0.14,0.0,0.0)
        _line(start_point+offset,end_point+Vector3(-offset.x,0.15*float(i-1),0.0),tint,0.035)
    _impact_ring(tint)

func _line(a:Vector3,b:Vector3,tint:Color,width:float)->void:
    var line:=MeshInstance3D.new()
    var mesh:=CylinderMesh.new()
    mesh.top_radius=width*0.35
    mesh.bottom_radius=width
    mesh.height=maxf(a.distance_to(b),0.01)
    mesh.radial_segments=5
    line.mesh=mesh
    line.material_override=_material(tint)
    add_child(line)
    line.position=(a+b)*0.5
    line.look_at(b,Vector3.UP)
    line.rotate_object_local(Vector3.RIGHT,PI*0.5)
    var tween:=create_tween()
    tween.tween_property(line.material_override,"albedo_color",Color(tint.r,tint.g,tint.b,0.0),0.22)
    tween.tween_callback(line.queue_free)

func _ward(tint:Color)->void:
    var ring:=MeshInstance3D.new()
    var mesh:=TorusMesh.new()
    mesh.inner_radius=0.42
    mesh.outer_radius=0.49
    ring.mesh=mesh
    ring.material_override=_material(tint)
    add_child(ring)
    ring.position=start_point+Vector3.UP*0.85
    ring.rotation_degrees=Vector3(90,0,0)
    var tween:=create_tween()
    tween.tween_property(ring,"scale",Vector3.ONE*1.7,IMPACT_SECONDS)
    tween.parallel().tween_property(ring.material_override,"albedo_color",Color(tint.r,tint.g,tint.b,0.0),IMPACT_SECONDS)
    tween.tween_callback(ring.queue_free)

func _reticle(tint:Color)->void:
    _impact_ring(tint)
    var cross:=MeshInstance3D.new()
    var mesh:=BoxMesh.new()
    mesh.size=Vector3(0.65,0.035,0.035)
    cross.mesh=mesh
    cross.material_override=_material(tint)
    add_child(cross)
    cross.position=end_point+Vector3.UP*0.08
    var tween:=create_tween()
    tween.tween_property(cross,"rotation:y",TAU,IMPACT_SECONDS)
    tween.parallel().tween_property(cross.material_override,"albedo_color",Color(tint.r,tint.g,tint.b,0.0),IMPACT_SECONDS)
    tween.tween_callback(cross.queue_free)

func _illusion(tint:Color)->void:
    var image:=MeshInstance3D.new()
    var mesh:=BoxMesh.new()
    mesh.size=Vector3(0.7,0.7,0.7)
    image.mesh=mesh
    image.material_override=_material(Color(tint.r,tint.g,tint.b,0.38))
    add_child(image)
    image.position=end_point
    var tween:=create_tween()
    tween.tween_property(image,"rotation:y",TAU,0.8)
    tween.parallel().tween_property(image,"scale",Vector3.ONE*1.25,0.8)
    tween.parallel().tween_property(image.material_override,"albedo_color",Color(tint.r,tint.g,tint.b,0.0),0.8)
    tween.tween_callback(image.queue_free)

func _impact_ring(tint:Color,delay:float=0.0)->void:
    var ring:=MeshInstance3D.new()
    var mesh:=TorusMesh.new()
    mesh.inner_radius=0.10
    mesh.outer_radius=0.17
    ring.mesh=mesh
    ring.material_override=_material(tint)
    add_child(ring)
    ring.position=end_point
    ring.visible=delay<=0.0
    var tween:=create_tween()
    if delay>0.0:
        tween.tween_interval(delay)
        tween.tween_callback(func():ring.visible=true)
    tween.tween_property(ring,"scale",Vector3.ONE*2.2,IMPACT_SECONDS)
    tween.parallel().tween_property(ring.material_override,"albedo_color",Color(tint.r,tint.g,tint.b,0.0),IMPACT_SECONDS)
    tween.tween_callback(ring.queue_free)

func _identity_mark()->void:
    var art:Texture2D=preload("res://spell_icon_registry.gd").texture_for(spell_id)
    if art==null:return
    var mark:=Sprite3D.new()
    mark.name="SpellIdentity"
    mark.texture=art
    mark.pixel_size=0.38/float(maxi(art.get_width(),1))
    mark.billboard=BaseMaterial3D.BILLBOARD_ENABLED
    mark.shaded=false
    mark.position=end_point+Vector3.UP*0.35
    mark.visible=impact_delay<=0.0
    add_child(mark)
    var tween:=create_tween()
    if impact_delay>0.0:
        tween.tween_interval(impact_delay)
        tween.tween_callback(func():mark.visible=true)
    tween.tween_interval(0.3)
    tween.tween_property(mark,"modulate:a",0.0,0.2)

func _area_burst(tint:Color)->void:
    var mesh:=ImmediateMesh.new()
    mesh.surface_begin(Mesh.PRIMITIVE_LINES)
    var points:=PackedVector3Array()
    if spell_id in ["Grease","Faerie Fire","Thunderwave"]:
        for p in [Vector3(-1,0,-1),Vector3(1,0,-1),Vector3(1,0,1),Vector3(-1,0,1),Vector3(-1,0,-1)]:points.append(end_point+p*area_radius)
    elif spell_id=="Burning Hands":
        var forward:Vector3=(end_point-start_point)*Vector3(1,0,1)
        if forward.length_squared()<0.001:forward=Vector3.FORWARD
        forward=forward.normalized()*area_radius
        var side:=Vector3(-forward.z,0,forward.x)*0.5
        points=PackedVector3Array([start_point,start_point+forward+side,start_point+forward-side,start_point])
    else:
        for i in 49:
            var angle:float=TAU*float(i)/48.0
            points.append(end_point+Vector3(cos(angle),0,sin(angle))*area_radius)
    for i in points.size()-1:
        mesh.surface_add_vertex(points[i]+Vector3.UP*0.06)
        mesh.surface_add_vertex(points[i+1]+Vector3.UP*0.06)
    mesh.surface_end()
    var boundary:=MeshInstance3D.new()
    boundary.name="SpellAreaImpact"
    boundary.mesh=mesh
    boundary.material_override=_material(tint)
    boundary.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    add_child(boundary)
    var tween:=create_tween()
    tween.tween_interval(0.3)
    tween.tween_property(boundary.material_override,"albedo_color:a",0.0,0.2)
    _impact_ring(tint)
