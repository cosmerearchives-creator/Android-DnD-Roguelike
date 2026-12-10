extends RefCounted
## Entirely generated fantasy architecture. No GLB, texture, or external rig.
const PEDESTAL_OFFSET:=Vector3(5.7,0.0,2.9)
## Square step around the round plinth; each rise stays under 0.305 m.
const PORTAL_BASE_SIZE:=Vector3(9.2,0.35,9.2)
const PORTAL_PASS_HALF_WIDTH:float=2.2
const PORTAL_PASS_HEIGHT:float=5.4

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
            for side in [-1.0,1.0]:
                var x:float=side*2.80
                _mesh(result,"MonolithGatePillar",_column(0.56,5.1,9,0.65),dark,Vector3(x,2.55,0.0))
                _collider(result,"ThresholdPillarCollider",Vector3(x,2.5,0),Vector3(0.9,5.0,0.9))
            # Same top height (0.255 m) with a deep footing so slopes never show a gap.
            _mesh(result,"ThresholdPedestal",_cube(Vector3(PORTAL_BASE_SIZE.x,1.4,PORTAL_BASE_SIZE.z)),stone,Vector3(0,-0.445,0))
            # OFF: dormant runes, no membrane. ON: glowing runes, swirl, light.
            var dormant:=_mat("#3b4b55")
            var off_state:=Node3D.new()
            off_state.name="PortalOffState"
            result.add_child(off_state)
            _mesh(off_state,"DormantRunicCircle",_ring(2.54,2.40),dormant,Vector3(0,3.25,0.025),Vector3.ONE,Vector3(90,0,0))
            var on_state:=Node3D.new()
            on_state.name="PortalOnState"
            result.add_child(on_state)
            _mesh(on_state,"LuminousRunicCircle",_ring(2.54,2.40),glow,Vector3(0,3.25,0.025),Vector3.ONE,Vector3(90,0,0))
            var gate:=PlaneMesh.new()
            gate.size=Vector2(4.6,4.6)
            var shader:=ShaderMaterial.new()
            shader.shader=preload("res://procedural_expedition_portal.gdshader")
            _mesh(on_state,"FlowingPortalMembrane",gate,shader,Vector3(0,3.25,-0.02),Vector3.ONE,Vector3(90,0,0))
            for side in [-1.0,1.0]:
                _mesh(off_state,"DormantPrism",_crystal(),dormant,Vector3(side*2.80,5.62,0),Vector3(0.6,1.4,0.6))
                _mesh(on_state,"EtherealPrism",_crystal(),glow,Vector3(side*2.80,5.62,0),Vector3(0.6,1.4,0.6))
            _light(on_state,Vector3(0,3.4,1.0),Color("#4bdac9"),desktop)
            var pedestal:=create("pedestal",desktop)
            pedestal.name="PortalDestinationPedestal"
            pedestal.position=PEDESTAL_OFFSET
            pedestal.rotation_degrees.y=-20.0
            result.add_child(pedestal)
            set_portal_state(result,true)
        "pedestal":
            # Waist-high lectern in the portal's stone, basalt and bronze.
            _mesh(result,"PedestalFootStone",_column(0.62,0.24,8),stone,Vector3(0,0.12,0))
            _mesh(result,"PedestalBasaltShaft",_column(0.30,0.92,8,0.72),dark,Vector3(0,0.70,0))
            _mesh(result,"PedestalBronzeCollar",_column(0.36,0.10,8),gold,Vector3(0,1.17,0))
            _mesh(result,"PedestalReadingSlab",_cube(Vector3(0.92,0.09,0.68)),stone,Vector3(0,1.30,0),Vector3.ONE,Vector3(24,0,0))
            _mesh(result,"PedestalBronzeEdge",_cube(Vector3(0.98,0.05,0.07)),gold,Vector3(0,1.16,0.33),Vector3.ONE,Vector3(24,0,0))
            _mesh(result,"PedestalRuneSigil",_column(0.20,0.02,18,1.0),glow,Vector3(0,1.352,0.02),Vector3.ONE,Vector3(24,0,0))
            for side in [-1.0,1.0]:
                _mesh(result,"PedestalFocusPrism",_crystal(),glow,Vector3(side*0.40,1.42,-0.20),Vector3(0.16,0.34,0.16))
            _collider(result,"PedestalCollider",Vector3(0,0.65,0),Vector3(0.9,1.3,0.9))
        "bounty_board":
            # Notice shrine in the same family as the portal.
            _mesh(result,"BoardFootStone",_cube(Vector3(3.4,0.26,1.1)),stone,Vector3(0,0.13,0))
            for side in [-1.0,1.0]:
                _mesh(result,"BoardMonolithPost",_column(0.24,2.85,9,0.78),dark,Vector3(side*1.42,1.66,0))
                _mesh(result,"BoardPostPrism",_crystal(),glow,Vector3(side*1.42,3.30,0),Vector3(0.22,0.5,0.22))
            _mesh(result,"BoardBasaltBacking",_cube(Vector3(2.55,1.55,0.14)),dark,Vector3(0,1.55,-0.02))
            _mesh(result,"BoardStoneFrameTop",_cube(Vector3(2.75,0.16,0.24)),stone,Vector3(0,2.40,0))
            _mesh(result,"BoardStoneFrameBottom",_cube(Vector3(2.75,0.16,0.24)),stone,Vector3(0,0.72,0))
            _mesh(result,"BoardBronzeTrim",_cube(Vector3(2.62,0.05,0.06)),gold,Vector3(0,2.30,0.11))
            _mesh(result,"BoardStoneLintel",_cube(Vector3(3.35,0.30,0.46)),stone,Vector3(0,2.98,0))
            _mesh(result,"BoardBronzeCrest",_ring(0.34,0.27),gold,Vector3(0,3.38,0),Vector3.ONE,Vector3(90,0,0))
            _mesh(result,"BoardCrestRune",_column(0.25,0.03,18,1.0),glow,Vector3(0,3.38,0),Vector3.ONE,Vector3(90,0,0))
            var parchment:=_mat("#b7a37a")
            var notices:=[[-0.80,1.72,0.46,0.62,-4.0],[-0.16,1.60,0.52,0.70,3.0],
                [0.55,1.78,0.44,0.58,-2.0],[0.30,1.08,0.60,0.36,5.0],[-0.66,1.06,0.40,0.42,-6.0]]
            for n in notices:
                _mesh(result,"BountyNotice",_cube(Vector3(n[2],n[3],0.015)),parchment,
                    Vector3(n[0],n[1],0.065),Vector3.ONE,Vector3(0,0,n[4]))
                _mesh(result,"BountyNoticeSeal",_column(0.045,0.02,8,1.0),gold,
                    Vector3(n[0],n[1]+n[3]*0.5-0.07,0.08),Vector3.ONE,Vector3(90,0,0))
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
        "spire":
            _mesh(result,"StormglassFoundation",_column(11.2,1.1,24),stone,Vector3(0,0.4,0))
            for tier in 5:
                var rise:float=float(tier)*6.0
                var radius:float=4.2-float(tier)*0.52
                _mesh(result,"AscendingSpireTier",_column(radius,6.3,12,0.86),dark,
                    Vector3(0,4.2+rise,0))
                _mesh(result,"GoldInlaidSpireBand",_ring(radius+0.2,radius),gold,
                    Vector3(0,1.2+rise,0))
                for vane in 4:
                    var angle:float=TAU*float(vane)/4.0+float(tier)*0.08
                    _mesh(result,"FloatingSpireButtress",_column(0.25,4.4,7,0.34),stone,
                        Vector3(cos(angle)*radius*1.38,5.0+rise,sin(angle)*radius*1.38),
                        Vector3.ONE,Vector3(0,0,15))
            _mesh(result,"StormglassCrown",_crystal(),glow,Vector3(0,37.5,0),
                Vector3(3.2,9.0,3.2))
            _mesh(result,"SpireSkyHalo",_ring(7.4,7.11),gold,Vector3(0,34.0,0),
                Vector3.ONE,Vector3(70,0,18))
            _light(result,Vector3(0,34,0),Color("#6ee5dd"),desktop)
        "citadel":
            _mesh(result,"RuinCourtyard",_cube(Vector3(48.0,1.2,44.0)),stone,
                Vector3(0,0.3,0))
            for i in 4:
                var angle:float=TAU*float(i)/4.0
                var x:float=cos(angle)*20.5
                var z:float=sin(angle)*19.0
                _mesh(result,"AncientCitadelBastion",_column(3.7,19.0,10,0.81),dark,
                    Vector3(x,9.5,z))
                _mesh(result,"BronzeBastionCrown",_ring(4.1,3.7),gold,
                    Vector3(x,18.9,z))
                _mesh(result,"CitadelGuardianPrism",_crystal(),glow,
                    Vector3(x,23.0,z),Vector3(1.3,4.6,1.3))
                _collider(result,"CitadelBastionCollision",Vector3(x,9.5,z),Vector3(5,19,5))
            for side in [-1.0,1.0]:
                _mesh(result,"SouthNorthBrokenRampart",_cube(Vector3(39.0,9.0,2.7)),dark,
                    Vector3(0,4.5,side*19.0))
                _mesh(result,"EastWestBrokenRampart",_cube(Vector3(2.6,8.0,36.0)),dark,
                    Vector3(side*21.0,4.0,0))
            _mesh(result,"CitadelHeartObelisk",_column(3.0,24.0,7,0.0),stone,
                Vector3(0,13.0,0))
            _mesh(result,"CitadelHeartRune",_ring(6.7,6.35),glow,
                Vector3(0,15.0,0),Vector3.ONE,Vector3(42,21,0))
            _light(result,Vector3(0,18.0,0),Color("#9cd4ef"),desktop)
        "falls":
            _mesh(result,"MistfallCliffBase",_cube(Vector3(31.0,17.0,11.0)),stone,
                Vector3(0,5.0,-10.5),Vector3.ONE,Vector3(0,0,8))
            _mesh(result,"MistfallCliffRidge",_cube(Vector3(25.0,4.0,8.0)),dark,
                Vector3(0,15.4,-9.0))
            var cascade:=PlaneMesh.new()
            cascade.size=Vector2(14.0,17.0)
            var cascading_water:=ShaderMaterial.new()
            cascading_water.shader=preload("res://procedural_expedition_water.gdshader")
            _mesh(result,"FlowingArcaneWaterfall",cascade,cascading_water,
                Vector3(0,8.5,-4.15),Vector3.ONE,Vector3(-90,0,0))
            for side in [-1.0,1.0]:
                _mesh(result,"MistfallStandingStones",_column(1.2,10.5,9,0.38),stone,
                    Vector3(side*10.0,5.5,0))
                _mesh(result,"MistfallWaterPrism",_crystal(),glow,
                    Vector3(side*10.0,11.5,0),Vector3(0.9,2.2,0.9))
            _light(result,Vector3(0,9.0,-2),Color("#72d2e0"),desktop)
    if kind not in ["pedestal","bounty_board"]:
        _engraved_masonry(result,kind,stone,gold,glow,rng)
    return result

## Portal plane is local z=0 between the pillars; ON shows swirl and glow.
static func set_portal_state(portal:Node3D,on:bool)->void:
    var off_state:=portal.get_node_or_null("PortalOffState") as Node3D
    var on_state:=portal.get_node_or_null("PortalOnState") as Node3D
    if off_state:off_state.visible=not on
    if on_state:on_state.visible=on

## True when a point moving from a to b (portal-local) passed through the ring.
static func crossed_portal(a:Vector3,b:Vector3)->bool:
    if (a.z>0.0)==(b.z>0.0):return false
    var t:float=a.z/(a.z-b.z)
    var hit:Vector3=a.lerp(b,t)
    return absf(hit.x)<=PORTAL_PASS_HALF_WIDTH and hit.y>-0.2 and hit.y<PORTAL_PASS_HEIGHT

static func _engraved_masonry(parent:Node3D,kind:String,stone:Material,
        bronze:Material,glow:Material,rng:RandomNumberGenerator)->void:
    var outer:float=4.1 if kind=="portal" else 12.0 if kind=="observatory" else 9.7
    var ring_count:int=32 if kind=="portal" else 48
    for i in ring_count:
        var angle:float=TAU*float(i)/float(ring_count)
        var at:=Vector3(cos(angle)*outer,0,sin(angle)*outer)
        var piece:float=rng.randf_range(0.45,1.0)
        _mesh(parent,"WeatheredStoneEdging",_cube(Vector3(piece,0.32,0.50)),
            stone,at+Vector3.UP*0.08,Vector3.ONE,Vector3(0,-rad_to_deg(angle),rng.randf_range(-5.0,5.0)))
        if i%4==0:
            var inner_at:Vector3=at*(0.77 if kind=="portal" else 0.62)
            _mesh(parent,"LuminousRunicInlay",_cube(Vector3(0.13,0.04,0.86)),glow,
                inner_at+Vector3.UP*0.31,Vector3.ONE,Vector3(0,-rad_to_deg(angle),0))
        if kind!="portal" and i%6==0:
            _mesh(parent,"BronzeArcaneStud",_column(0.13,0.26,8),bronze,
                at+Vector3.UP*0.38)
    if kind in ["arch","observatory","citadel","spire"]:
        for piece in 22:
            var a:float=rng.randf()*TAU
            var radial:float=rng.randf_range(4.0,outer+2.0)
            var at:=Vector3(cos(a)*radial,rng.randf_range(-0.05,0.20),
                            sin(a)*radial)
            _mesh(parent,"AncientRubbleShard",_cube(Vector3(
                rng.randf_range(0.35,1.1),rng.randf_range(0.25,0.8),
                rng.randf_range(0.30,0.9))),stone,
                at,Vector3.ONE,Vector3(rng.randf_range(-18.0,18.0),
                rng.randf()*360.0,rng.randf_range(-25.0,25.0)))
