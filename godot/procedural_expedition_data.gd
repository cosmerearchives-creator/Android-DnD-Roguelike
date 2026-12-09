extends RefCounted
## Original deterministic 2 km x 2 km highland. No imported terrain meshes.
const HALF:float=1024.0
const CHUNK:float=64.0
const SEED:int=618204

static func river_x(z:float)->float:
    return 165.0+35.0*sin(z*0.007)+17.0*sin(z*0.019)

static func height_at(x:float,z:float)->float:
    var distance:float=Vector2(x,z).length()
    var smooth:float=smoothstep(20.0,92.0,distance)
    var swell:float=3.1*sin(x*0.009)+2.8*cos(z*0.011)-2.8
    swell+=1.8*sin((x+z)*0.016)+1.25*cos((x-z)*0.022)
    var far_hills:float=6.0*pow(absf(sin(x*0.004+cos(z*0.005))),3.0)
    var ridge:float=12.0*pow(maxf(0.0,sin(x*0.006+z*0.002-0.4)),4.0)
    var river:float=exp(-pow((x-river_x(z))/23.0,2.0))*8.5
    var h:float=(swell+far_hills+ridge-river)*smooth
    # Broad mountain arcs create distant silhouettes and believable ravines
    # around the expedition forest. The portal valley remains walkable.
    var mountain_envelope:float=smoothstep(210.0,440.0,distance)
    var northern_peak:float=exp(-pow((x+240.0)/240.0,2.0)-pow((z+590.0)/200.0,2.0))
    var western_peak:float=exp(-pow((x+690.0)/200.0,2.0)-pow((z-10.0)/310.0,2.0))
    var eastern_peak:float=exp(-pow((x-620.0)/240.0,2.0)-pow((z+360.0)/270.0,2.0))
    var spine:float=maxf(0.0,sin(x*0.014+z*0.004))
    h+=mountain_envelope*(northern_peak*96.0+western_peak*106.0+eastern_peak*74.0+
        pow(spine,5.0)*18.0)
    # Fine erosion adds genuine surface silhouette instead of shader noise
    # alone, without destabilizing the near-flat starting plateau.
    h+=smooth*0.60*sin(x*0.12+sin(z*0.07))*sin(z*0.13)
    return clampf(h,-8.0,140.0)

static func slope_at(x:float,z:float)->float:
    return Vector2(height_at(x+2.0,z)-height_at(x-2.0,z),height_at(x,z+2.0)-height_at(x,z-2.0)).length()*0.25

static func moisture_at(x:float,z:float)->float:
    return clampf(0.48+0.24*sin(x*0.014+1.0)+0.18*cos(z*0.019-0.3)+0.24*exp(-pow((x-river_x(z))/55.0,2.0)),0.0,1.0)

static func is_water(x:float,z:float)->bool:
    return absf(x-river_x(z))<13.0

static func tree_probability(x:float,z:float)->float:
    if Vector2(x,z).length()<35.0 or is_water(x,z) or slope_at(x,z)>0.65:return 0.0
    for landmark in [Vector2(66,-86),Vector2(-180,-178),Vector2(-228,222),Vector2(98,365)]:
        if Vector2(x,z).distance_to(landmark)<37.0:return 0.0
    return clampf(0.34+0.34*moisture_at(x,z),0.16,0.78)

static func inside(x:float,z:float)->bool:
    return absf(x)<=HALF and absf(z)<=HALF

static func chunk_at(point:Vector3)->Vector2i:
    return Vector2i(floori(point.x/CHUNK),floori(point.z/CHUNK)
)
