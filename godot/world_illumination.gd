extends RefCounted
## Mechanical illumination stays independent from graphical shadow-map quality.
const FOOT:=0.3048
const DARK:=0
const DIM:=1
const BRIGHT:=2
const MAGICAL_DARK:=-1
const SIGHT_FEET:=300.0
const SOURCE_RANGES:Dictionary={
    "Magical Tinkering":{"bright_ft":5.0,"dim_ft":5.0},
    "Candle":{"bright_ft":5.0,"dim_ft":5.0},
    "Dancing Light":{"bright_ft":0.0,"dim_ft":10.0},
    "Torch":{"bright_ft":20.0,"dim_ft":20.0},
    "Hooded Lantern":{"bright_ft":30.0,"dim_ft":30.0},
    "Bullseye Lantern":{"bright_ft":60.0,"dim_ft":60.0,"cone_degrees":60.0},
    "Light":{"bright_ft":20.0,"dim_ft":20.0},
    "Daylight":{"bright_ft":60.0,"dim_ft":60.0},
    "Campfire":{"bright_ft":10.0,"dim_ft":10.0}
}

static func source(kind:String,position:Vector3,direction:Vector3=Vector3.FORWARD)->Dictionary:
    var values:Dictionary=SOURCE_RANGES.get(kind,{})
    if values.is_empty():return {}
    var result:Dictionary=values.duplicate()
    result["kind"]=kind
    result["position"]=position
    result["direction"]=direction
    return result


static func ambient(hour:float)->int:
    if hour<4.0 or hour>=20.0:return DARK
    if hour<8.0 or hour>=16.0:return DIM
    return BRIGHT

static func direct_sun(hour:float,cover:String="open",weather:String="clear")->bool:
    return hour>=8.0 and hour<16.0 and cover=="open" and weather=="clear"

static func local_light(base:int,cover:String="open",sources:Array=[],position:Vector3=Vector3.ZERO,magical_dark:bool=false)->int:
    if magical_dark:return MAGICAL_DARK
    var level:int=base
    if cover=="roof":level=DARK
    elif cover=="canopy" and level==BRIGHT:level=DIM
    for source in sources:
        if not source is Dictionary:continue
        var origin:Vector3=source.get("position",Vector3.ZERO)
        var range_ft:float=Vector2(position.x-origin.x,position.z-origin.z).length()/FOOT
        var bright:float=float(source.get("bright_ft",0.0))
        var dim:float=float(source.get("dim_ft",0.0))
        var degrees:float=float(source.get("cone_degrees",360.0))
        if degrees<360.0:
            var pointing:Vector3=source.get("direction",Vector3.FORWARD)
            var offset:Vector2=Vector2(position.x-origin.x,position.z-origin.z)
            var axis:Vector2=Vector2(pointing.x,pointing.z)
            if offset.length_squared()>0.001 and axis.length_squared()>0.001 and offset.normalized().dot(axis.normalized())<cos(deg_to_rad(degrees/2.0)):continue
        var proposed:int=BRIGHT if range_ft<=bright else DIM if range_ft<=bright+dim else DARK
        level=maxi(level,proposed)
    return level

static func racial_range_ft(profile:Dictionary)->float:
    var traits:Array=profile.get("traits",[])
    if traits.has("superior_darkvision"):return 120.0
    if traits.has("darkvision"):return 60.0
    return 0.0

static func perceived_light(actual:int,distance_ft:float,profile:Dictionary)->int:
    if actual==MAGICAL_DARK:return MAGICAL_DARK
    if distance_ft>racial_range_ft(profile):return actual
    return mini(BRIGHT,actual+1)

static func visible(actual:int,distance_ft:float,profile:Dictionary,blocked:bool=false)->bool:
    return not blocked and distance_ft<=SIGHT_FEET and perceived_light(actual,distance_ft,profile)>=DIM

static func senses_visible(actual:int,distance_ft:float,profile:Dictionary,
        stats:Dictionary={},blocked:bool=false)->bool:
    if blocked:return false
    # Monster stat-block senses remain distinct from playable-race traits.
    var blind:float=float(stats.get("blindsight_ft",0.0))
    if blind>0.0:return distance_ft<=blind
    var dark:float=float(stats.get("darkvision_ft",0.0))
    if dark>0.0 and actual!=MAGICAL_DARK and distance_ft<=dark:return true
    return visible(actual,distance_ft,profile,false)

static func perception_disadvantage(actual:int,distance_ft:float,profile:Dictionary)->bool:
    return perceived_light(actual,distance_ft,profile)!=BRIGHT

static func unseen_attack_disadvantage(actual:int,distance_ft:float,profile:Dictionary,blocked:bool=false)->bool:
    return not visible(actual,distance_ft,profile,blocked)

static func sunlight_disadvantage(profile:Dictionary,attacker_exposed:bool,target_exposed:bool)->bool:
    return (profile.get("traits",[]) as Array).has("sunlight_sensitivity") and (attacker_exposed or target_exposed)

static func visual_energy(hour:float)->float:
    # Smooth visual transition, discrete mechanical changes.
    if hour<4.0 or hour>=20.0:return 0.14
    if hour<8.0:return lerpf(0.14,1.0,(hour-4.0)/4.0)
    if hour<16.0:return 1.0
    return lerpf(1.0,0.14,(hour-16.0)/4.0)
