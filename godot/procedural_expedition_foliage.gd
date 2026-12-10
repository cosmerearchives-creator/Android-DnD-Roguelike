extends RefCounted
## Original high-detail shared vegetation meshes, built once then instanced.
## Leaves, branchlets and bark are real geometry (no imported GLBs/cards).
static func _triangle(surface:SurfaceTool,a:Vector3,b:Vector3,c:Vector3,col:Color)->void:
    var n:Vector3=(b-a).cross(c-a).normalized()
    if n.length_squared()<0.1:return
    for p in [a,b,c]:
        surface.set_normal(n)
        surface.set_color(col)
        surface.add_vertex(p)

static func _limb(surface:SurfaceTool,start:Vector3,end:Vector3,root_radius:float,
        tip_radius:float,color:Color,sides:int=7)->void:
    var up:Vector3=(end-start).normalized()
    var tangent:Vector3=up.cross(Vector3.FORWARD)
    if tangent.length_squared()<0.02:tangent=up.cross(Vector3.RIGHT)
    tangent=tangent.normalized()
    var bitangent:Vector3=up.cross(tangent).normalized()
    for side in sides:
        var a:float=TAU*float(side)/float(sides)
        var b:float=TAU*float(side+1)/float(sides)
        var pa:Vector3=start+(tangent*cos(a)+bitangent*sin(a))*root_radius
        var pb:Vector3=start+(tangent*cos(b)+bitangent*sin(b))*root_radius
        var qa:Vector3=end+(tangent*cos(a)+bitangent*sin(a))*tip_radius
        var qb:Vector3=end+(tangent*cos(b)+bitangent*sin(b))*tip_radius
        _triangle(surface,pa,qa,pb,color)
        _triangle(surface,pb,qa,qb,color)

static func _leaf(surface:SurfaceTool,origin:Vector3,tip:Vector3,
        broad:Vector3,color:Color)->void:
    var mid:Vector3=origin.lerp(tip,0.52)+Vector3.UP*0.06
    var outer:Vector3=origin.lerp(tip,0.42)
    _triangle(surface,origin,outer+broad,tip,color)
    _triangle(surface,origin,tip,outer-broad,color.darkened(0.10))
    _triangle(surface,origin,tip,outer+broad,color)
    _triangle(surface,origin,outer-broad,tip,color.darkened(0.08))

## Phone leaf: one triangle per side. The leaf shader draws both faces
## (cull_disabled), so the reversed duplicates in _leaf add no coverage.
static func _leaf_single(surface:SurfaceTool,origin:Vector3,tip:Vector3,
        broad:Vector3,color:Color)->void:
    var outer:Vector3=origin.lerp(tip,0.42)
    _triangle(surface,origin,outer+broad,tip,color)
    _triangle(surface,origin,tip,outer-broad,color.darkened(0.10))

## detail 0 = full desktop tree (unchanged). detail 1 = phone tree: the same
## boughs and silhouette with fewer, larger needle clusters and leaner limbs.
static func pine(wood_mat:Material,leaf_mat:Material,variant:int=0,detail:int=0)->ArrayMesh:
    var phone:bool=detail>0
    var rng:=RandomNumberGenerator.new()
    rng.seed=90614+variant*312
    var bark:=SurfaceTool.new()
    bark.begin(Mesh.PRIMITIVE_TRIANGLES)
    var crown:=SurfaceTool.new()
    crown.begin(Mesh.PRIMITIVE_TRIANGLES)
    var trunk_color:=Color("#52453d").lerp(Color("#746257"),float(variant)*0.14)
    _limb(bark,Vector3.ZERO,Vector3(0.0,10.5,0.0),0.31,0.034,trunk_color,6 if phone else 10)
    # Major leaf-detail reduction, retaining recognisable layered pine boughs.
    for level in 10:
        var y:float=1.45+float(level)*0.86
        var spread:float=(1.0-float(level)/12.0)*3.45
        for ray in 5:
            var angle:float=TAU*(float(ray)/5.0+float(level)*0.11)+rng.randf_range(-0.15,0.15)
            var dir:=Vector3(cos(angle),0.0,sin(angle))
            var origin:=Vector3(0,y,0)
            var length:float=spread*rng.randf_range(0.68,1.13)
            var end:=origin+dir*length+Vector3.UP*length*0.18
            _limb(bark,origin,end,0.072*(1.0-float(level)/18.0),0.008,trunk_color.darkened(0.07),3 if phone else 5)
            var shade:Color=Color("#183b30").lerp(Color("#4b806c"),rng.randf_range(0.0,0.72))
            if variant==1:shade=shade.lerp(Color("#5a7468"),0.25)
            var segments:int=2 if phone else 4
            var leaflets:int=2 if phone else 3
            for segment in segments:
                var t:float=(float(segment)+0.5)/float(segments)
                var anchor:Vector3=origin.lerp(end,t)
                var taper:float=(1.0-t)*0.45+0.12
                for leaflet in leaflets:
                    var tilt:float=TAU*float(leaflet)/float(leaflets)+rng.randf_range(-0.15,0.15)
                    var side_dir:=Vector3(-dir.z*cos(tilt)*0.7,0.35+sin(tilt)*0.6,dir.x*cos(tilt)*0.7)
                    var needle_tip:=anchor+side_dir*taper+dir*rng.randf_range(0.12,0.38)
                    var broad:Vector3=dir.cross(Vector3.UP)*rng.randf_range(0.035,0.075)
                    var tint:Color=shade.lightened(rng.randf_range(-0.07,0.10))
                    if phone:
                        # A third as many clusters, each larger, keeps bough coverage.
                        needle_tip=anchor+(needle_tip-anchor)*1.45
                        _leaf_single(crown,anchor,needle_tip,broad*2.3,tint)
                    else:
                        _leaf(crown,anchor,needle_tip,broad,tint)
    var result:=ArrayMesh.new()
    bark.commit(result)
    crown.commit(result)
    result.surface_set_material(0,wood_mat)
    result.surface_set_material(1,leaf_mat)
    return result

## detail 0 = full desktop tree (unchanged). detail 1 = phone tree: the same
## branches and crown with half the leaf clusters, each larger.
static func broadleaf(wood_mat:Material,leaf_mat:Material,variant:int=0,detail:int=0)->ArrayMesh:
    var phone:bool=detail>0
    var rng:=RandomNumberGenerator.new()
    rng.seed=22164+variant*419
    var bark:=SurfaceTool.new()
    bark.begin(Mesh.PRIMITIVE_TRIANGLES)
    var crown:=SurfaceTool.new()
    crown.begin(Mesh.PRIMITIVE_TRIANGLES)
    var trunk:=Color("#504943").lerp(Color("#6f6250"),float(variant)*0.30)
    _limb(bark,Vector3.ZERO,Vector3(0.0,6.1,0.0),0.39,0.13,trunk,6 if phone else 11)
    # Keep distinct spreading branch structure but use fewer twigs/leaves.
    for b in 7:
        var angle:float=TAU*float(b)/7.0+rng.randf_range(-0.13,0.13)
        var direction:=Vector3(cos(angle),0,sin(angle))
        var root:=Vector3(0.0,rng.randf_range(3.8,5.8),0.0)
        var tip:Vector3=root+direction*rng.randf_range(2.8,4.4)+Vector3.UP*rng.randf_range(1.7,3.8)
        _limb(bark,root,tip,0.15,0.029,trunk.darkened(0.08),4 if phone else 7)
        for twig in 3:
            var t:float=0.30+float(twig)*0.22
            var start:Vector3=root.lerp(tip,t)
            var spoke:float=angle+float(twig%3-1)*0.64
            var end:Vector3=start+Vector3(cos(spoke),rng.randf_range(0.4,1.1),sin(spoke))*rng.randf_range(1.3,2.7)
            _limb(bark,start,end,0.043,0.004,trunk,3 if phone else 5)
            var golden:bool=variant==1
            var leaf_color:=Color("#315b43").lerp(Color("#87a16b"),rng.randf_range(0.0,0.80))
            if golden:leaf_color=Color("#84654b").lerp(Color("#b4a678"),rng.randf())
            if variant==2:leaf_color=Color("#487c81").lerp(Color("#94b5ac"),rng.randf())
            for cluster in (4 if phone else 8):
                var pivot:Vector3=end+Vector3(rng.randf_range(-1.22,1.22),
                    rng.randf_range(-0.52,1.18),rng.randf_range(-1.22,1.22))
                var direction_leaf:=Vector3(rng.randf_range(-1.0,1.0),
                    rng.randf_range(-0.30,0.65),rng.randf_range(-1.0,1.0)).normalized()
                var size:float=rng.randf_range(0.29,0.75)
                var perpendicular:Vector3=direction_leaf.cross(Vector3.UP)
                if perpendicular.length_squared()<0.02:perpendicular=Vector3.RIGHT
                perpendicular=perpendicular.normalized()*size*0.40
                var tint:Color=leaf_color.lightened(rng.randf_range(-0.08,0.10))
                if phone:
                    _leaf_single(crown,pivot,pivot+direction_leaf*size*1.4,perpendicular*1.4,tint)
                else:
                    _leaf(crown,pivot,pivot+direction_leaf*size,perpendicular,tint)
    var result:=ArrayMesh.new()
    bark.commit(result)
    crown.commit(result)
    result.surface_set_material(0,wood_mat)
    result.surface_set_material(1,leaf_mat)
    return result

## Distant phone stand-ins (~30-60 triangles): a trunk plus stacked cones or
## a few rounded clumps, in each species' own colours and proportions.
static func _cone(surface:SurfaceTool,base:Vector3,height:float,radius:float,
        sides:int,color:Color)->void:
    var apex:Vector3=base+Vector3.UP*height
    for side in sides:
        var a:float=TAU*float(side)/float(sides)
        var b:float=TAU*float(side+1)/float(sides)
        var pa:Vector3=base+Vector3(cos(a),0.0,sin(a))*radius
        var pb:Vector3=base+Vector3(cos(b),0.0,sin(b))*radius
        _triangle(surface,pa,apex,pb,color.lightened(0.04*float(side%2)))
        _triangle(surface,pb,base,pa,color.darkened(0.22))

static func _clump(surface:SurfaceTool,center:Vector3,size:Vector3,color:Color)->void:
    var top:Vector3=center+Vector3.UP*size.y
    var bottom:Vector3=center-Vector3.UP*size.y*0.7
    var ring:Array[Vector3]=[]
    for i in 6:
        var a:float=TAU*float(i)/6.0
        ring.append(center+Vector3(cos(a)*size.x,0.0,sin(a)*size.z))
    for i in 6:
        var p:Vector3=ring[i]
        var q:Vector3=ring[(i+1)%6]
        _triangle(surface,p,top,q,color.lightened(0.05*float(i%2)))
        _triangle(surface,q,bottom,p,color.darkened(0.18))

static func pine_far(wood_mat:Material,leaf_mat:Material,variant:int=0)->ArrayMesh:
    var bark:=SurfaceTool.new()
    bark.begin(Mesh.PRIMITIVE_TRIANGLES)
    var crown:=SurfaceTool.new()
    crown.begin(Mesh.PRIMITIVE_TRIANGLES)
    var trunk_color:=Color("#52453d").lerp(Color("#746257"),float(variant)*0.14)
    _limb(bark,Vector3.ZERO,Vector3(0.0,10.5,0.0),0.31,0.034,trunk_color,5)
    var shade:Color=Color("#183b30").lerp(Color("#4b806c"),0.36)
    if variant==1:shade=shade.lerp(Color("#5a7468"),0.25)
    # Three tiers spanning the full tree's bough levels (1.45m-9.2m).
    for tier in 3:
        var base_y:float=1.3+float(tier)*2.75
        var radius:float=3.45*(1.0-float(tier*3+1)/12.0)
        _cone(crown,Vector3(0.0,base_y,0.0),3.9,radius,7,shade.lightened(0.05*float(tier)))
    var result:=ArrayMesh.new()
    bark.commit(result)
    crown.commit(result)
    result.surface_set_material(0,wood_mat)
    result.surface_set_material(1,leaf_mat)
    return result

static func broadleaf_far(wood_mat:Material,leaf_mat:Material,variant:int=0)->ArrayMesh:
    var bark:=SurfaceTool.new()
    bark.begin(Mesh.PRIMITIVE_TRIANGLES)
    var crown:=SurfaceTool.new()
    crown.begin(Mesh.PRIMITIVE_TRIANGLES)
    var trunk:=Color("#504943").lerp(Color("#6f6250"),float(variant)*0.30)
    _limb(bark,Vector3.ZERO,Vector3(0.0,7.2,0.0),0.39,0.13,trunk,5)
    var leaf_color:=Color("#315b43").lerp(Color("#87a16b"),0.40)
    if variant==1:leaf_color=Color("#84654b").lerp(Color("#b4a678"),0.50)
    if variant==2:leaf_color=Color("#487c81").lerp(Color("#94b5ac"),0.50)
    for i in 3:
        var a:float=TAU*float(i)/3.0+0.4
        _clump(crown,Vector3(cos(a)*2.7,7.7,sin(a)*2.7),Vector3(3.0,2.3,3.0),
            leaf_color.darkened(0.04*float(i)))
    _clump(crown,Vector3(0.0,9.4,0.0),Vector3(3.1,2.4,3.1),leaf_color.lightened(0.06))
    var result:=ArrayMesh.new()
    bark.commit(result)
    crown.commit(result)
    result.surface_set_material(0,wood_mat)
    result.surface_set_material(1,leaf_mat)
    return result

static func fern(leaf_mat:Material)->ArrayMesh:
    var st:=SurfaceTool.new()
    st.begin(Mesh.PRIMITIVE_TRIANGLES)
    var rng:=RandomNumberGenerator.new()
    rng.seed=18922
    for stalk in 9:
        var angle:float=float(stalk)*TAU/9.0
        var axis:=Vector3(cos(angle),0,sin(angle))
        var stem:=Vector3.ZERO
        for j in 12:
            var t:float=float(j+1)/13.0
            var at:Vector3=axis*1.4*t+Vector3.UP*sin(t*PI)*1.0
            var tip:Vector3=axis*1.4*(t+0.08)+Vector3.UP*sin(minf(t+0.08,1.0)*PI)
            var reach:float=(1.0-t)*0.38
            var v:Vector3=Vector3(-axis.z,0,axis.x)
            var color:=Color("#2a6348").lerp(Color("#7ca679"),t*0.58+rng.randf()*0.14)
            _leaf(st,at,tip+v*reach,v*0.12,color)
            _leaf(st,at,tip-v*reach,-v*0.12,color.darkened(0.10))
            stem=at
    var result:=ArrayMesh.new()
    st.commit(result)
    result.surface_set_material(0,leaf_mat)
    return result

static func wildflowers(leaf_mat:Material)->ArrayMesh:
    var surface:=SurfaceTool.new()
    surface.begin(Mesh.PRIMITIVE_TRIANGLES)
    var base:=Vector3(0,0.35,0)
    var stem:=Color("#315c3a")
    _limb(surface,Vector3.ZERO,base,0.026,0.008,stem,5)
    for petal in 10:
        var angle:float=float(petal)*TAU/10.0
        var axis:=Vector3(cos(angle),0.0,sin(angle))
        var tangent:=Vector3(-axis.z,0.0,axis.x)*0.075
        var edge:Vector3=base+axis*0.165+Vector3.UP*0.045
        var lilac:Color=Color("#b4a5d3") if petal%2==0 else Color("#c4d4a1")
        _triangle(surface,base,edge+tangent,edge-tangent,lilac)
        _triangle(surface,base,edge-tangent,edge+tangent,lilac)
    var gold:=Color("#f8cf76")
    for k in 4:
        var a:float=float(k)*TAU/4.0
        var offset:=Vector3(cos(a)*0.045,0.0,sin(a)*0.045)
        _triangle(surface,base+Vector3.UP*0.07,base+offset,base-offset,gold)
    var result:=ArrayMesh.new()
    surface.commit(result)
    result.surface_set_material(0,leaf_mat)
    return result
