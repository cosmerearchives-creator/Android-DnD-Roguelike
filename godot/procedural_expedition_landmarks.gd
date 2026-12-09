extends RefCounted
## Entirely generated fantasy architecture. No GLB, texture, or external rig.

static func _mat(hex:String,glow:bool=false)->StandardMaterial3D:
    var m:=StandardMaterial3D.new()
    m.albedo_color=Color(hex)
    m.roughness=0.81 if not glow else 0.25
    if glow:
        m.emission_enabled=true
        m.emission=Color(hex)
        m.emission_energy_multiplier=2.1
    return m

static func _mesh(parent:Node3D,name:String,shape:Mesh,color:Material,
        position:Vector3,scale:Vector3=Vector3.ONE,angles:Vector3=Vector3.ZERO)->MeshInstance3D:
    var node:=MeshInstance3D.new()
    node.name=name
    node.mesh=shape
    node.material_override=color
    node.position=position
    node.scale=scale
    node.rotation_degrees=angles
    parent.add_child(node)
    return node

static func _cube(size:Vector3)->BoxMesh:
    var box:=BoxMesh.new()
    box.size=size
    return box

static func _column(radius:float,height:float,sides:int=10,top_factor:float=0.86)->CylinderMesh:
    var mesh:=CylinderMesh.new()
    mesh.bottom_radius=radius
    mesh.top_radius=radius*top_factor
    mesh.height=height
    mesh.radial_segments=sides
    return mesh

static func _ring(outer:float,inner:float)->TorusMesh:
    var torus:=TorusMesh.new()
    torus.outer_radius=outer
    torus.inner_radius=inner
    torus.rings=40
    torus.ring_segments=12
    return torus

static func _crystal()->CylinderMesh:
    return _column(0.50,1.0,7,0.0)

static func _collider(parent:Node3D,name:String,pos:Vector3,size:Vector3)->void:
    var static_body:=StaticBody3D.new()
    static_body.name=name
    parent.add_child(static_body)
    var collision:=CollisionShape3D.new()
    var box:=BoxShape3D.new()
    box.size=size
    collision.shape=box
    collision.position=pos
    static_body.add_child(collision)

static func _light(parent:Node3D,pos:Vector3,color:Color,desktop:bool)->void:
    if not desktop:return
    var light:=OmniLight3D.new()
    light.light_color=color
    light.light_energy=0.68
    light.omni_range=13.0
    light.shadow_enabled=false
    light.position=pos
    parent.add_child(light)

static func create(kind:String,desktop:bool)->Node3D:
    # Consistent architecture on repeat visits and across app restarts.
    var rng:=RandomNumberGenerator.new()
    rng.seed=int(abs(kind.hash()))+618204
    var result:=Node3D.new()
    var stone:=_mat("#667074")
    var dark:=_mat("#263344")
    var trim:=_mat("#9aab9b")
    var glow:=_mat("#67efe0",true)
    var gold:=_mat("#cfad67")
    match kind:
        "portal":
            _mesh(result,"AncientThresholdPlinth",_column(4.0,0.55,20),stone,Vector3(0,0.28,0))
            _mesh(result,"EtchedBronzeRim",_ring(2.72,2.40),gold,Vector3(0,3.25,0),Vector3.ONE,Vector3(90,0,0))
            _mesh(result,"LuminousRunicCircle",_ring(2.54,2.40),glow,Vector3(0,3.25,0.025),Vector3.ONE,Vector3(90,0,0))
            var gate:=PlaneMesh.new()
            gate.size=Vector2(4.6,4.6)
            var shader:=ShaderMaterial.new()
            shader.shader=preload("res://procedural_expedition_portal.gdshader")
            _mesh(result,"FlowingPortalMembrane",gate,shader,Vector3(0,3.25,-0.02),Vector3.ONE,Vector3(90,0,0))
            for side in [-1.0,1.0]:
                var x:float=side*2.80
                _mesh(result,"MonolithGatePillar",_column(0.56,5.1,9,0.65),dark,Vector3(x,2.55,0.0))
                _mesh(result,"EtherealPrism",_crystal(),glow,Vector3(x,5.62,0),Vector3(0.6,1.4,0.6))
                _collider(result,"ThresholdPillarCollider",Vector3(x,2.5,0),Vector3(0.9,5.0,0.9))
            _mesh(result,"ThresholdPedestal",_cube(Vector3(7.5,0.35,6.5)),stone,Vector3(0,0.08,0))
            _light(result,Vector3(0,3.4,1.0),Color("#4bdac9"),desktop)
        "arch":
            _mesh(result,"FallenGatewayDais",_column(9.5,0.7,24),stone,Vector3(0,0.15,0))
            for side in [-1.0,1.0]:
                _mesh(result,"ArchFoundation",_cube(Vector3(2.4,0.75,2.2)),dark,Vector3(4.5*side,0.6,0))
                _mesh(result,"BasaltArchPillar",_column(1.05,10.3,11,0.72),stone,Vector3(4.5*side,5.9,0))
                _mesh(result,"AncientBrokenCapital",_cube(Vector3(2.2,0.8,2.25)),gold,Vector3(4.5*side,11.15,0))
                _collider(result,"ArchPillarCollision",Vector3(4.5*side,5.4,0),Vector3(1.8,10.7,1.8))
            _mesh(result,"SuspendedObsidianLintel",_cube(Vector3(11.4,1.10,2.1)),dark,Vector3(0,11.9,0),Vector3.ONE,Vector3(0,0,5))
            _mesh(result,"AstralOrreryRing",_ring(3.8,3.48),glow,Vector3(0,7.2,-0.5),Vector3.ONE,Vector3(80,0,0))
            _mesh(result,"CopperOrreryRing",_ring(4.4,4.18),gold,Vector3(0,7.2,-0.7),Vector3.ONE,Vector3(75,27,0))
            _light(result,Vector3(0,7.3,2),Color("#67d8d3"),desktop)
        "observatory":
            _mesh(result,"ObservatoryPlatform",_column(13.2,1.3,26),dark,Vector3(0,0.18,0))
            _mesh(result,"ObservatoryFoundationRing",_ring(9.2,8.6),gold,Vector3(0,0.92,0))
            for i in 10:
                var a:float=TAU*float(i)/10.0
                var px:float=9.5*cos(a)
                var pz:float=9.5*sin(a)
                var height:float=rng.randf_range(4.0,9.0)
                _mesh(result,"BrokenAstralColumns",_column(0.70,height,10),stone,
                    Vector3(px,1.0+height*0.5,pz),Vector3.ONE,Vector3(0,0,rng.randf_range(-7.0,7.0)))
            var ball:=SphereMesh.new()
            ball.radius=3.1
            ball.height=6.2
            ball.radial_segments=20
            ball.rings=10
            _mesh(result,"CelestialHeart",ball,glow,Vector3(0,8.2,0),Vector3(0.65,0.65,0.65))
            _mesh(result,"OrbitalBronzeMeridian",_ring(5.1,4.86),gold,Vector3(0,8.2,0),Vector3.ONE,Vector3(28,0,34))
            _mesh(result,"OrbitalGlassMeridian",_ring(4.1,3.94),glow,Vector3(0,8.2,0),Vector3.ONE,Vector3(74,18,0))
            _light(result,Vector3(0,8.2,0),Color("#6cd4e4"),desktop)
        "circle":
            _mesh(result,"ThornspireRitualDais",_column(9.0,0.9,24),stone,Vector3(0,0.25,0))
            for i in 9:
                var a:float=TAU*float(i)/9.0
                var h:float=rng.randf_range(5.0,11.0)
                var at:=Vector3(cos(a)*8.7,0,sin(a)*8.7)
                _mesh(result,"UnearthedBasaltNeedle",_column(1.2,h,6,0.02),dark,at+Vector3.UP*h*0.55,
                    Vector3.ONE,Vector3(0,0,rng.randf_range(-12,12)))
                _mesh(result,"NeedleAstralTip",_crystal(),glow,at+Vector3.UP*(h+0.6),Vector3(0.56,2.3,0.56))
            _mesh(result,"FloatingRuneDisc",_ring(6.2,5.98),gold,Vector3(0,4.3,0),Vector3.ONE,Vector3(12,0,0))
            _light(result,Vector3(0,4.5,0),Color("#5dccb8"),desktop)
        "sanctuary":
            _mesh(result,"SanctuaryGroundwork",_column(12.0,1.0,24),stone,Vector3(0,0.30,0))
            for i in 6:
                var a:float=TAU*float(i)/6.0
                var at:=Vector3(cos(a)*8.0,0,sin(a)*8.0)
                _mesh(result,"MoonlitObelisk",_column(0.94,10.5,8,0.18),dark,at+Vector3.UP*5.8)
                _mesh(result,"ObeliskRunelight",_crystal(),glow,at+Vector3.UP*12,Vector3(0.55,2.2,0.55))
            _mesh(result,"SanctuaryHoveringHalo",_ring(7.0,6.74),glow,Vector3(0,10.4,0),Vector3.ONE,Vector3(25,14,0))
            _light(result,Vector3(0,9,0),Color("#82d9f8"),desktop)
    return result
