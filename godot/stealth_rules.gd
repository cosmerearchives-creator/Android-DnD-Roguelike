extends RefCounted
## Shared 2014-era perception, hiding and basic hearing rules.
## No animation, texture, collision or per-frame GPU dependency.
const CORE = preload("res://character_rules.gd")
const LIGHTING = preload("res://world_illumination.gd")

const SOUND_FEET = {
    "sneak":8.0, "walk":20.0, "run":45.0,
    "jump":45.0, "attack":80.0, "explosion":150.0, "booming_voice":90.0
}
const AWARENESS_SECONDS := 12.0

static func passive(wisdom:int,proficient:bool=false,expertise:bool=false,
        disadvantage:bool=false,advantage:bool=false,level:int=1)->int:
    var abilities:Dictionary={"WIS":wisdom}
    var skills:Array=["Perception"] if proficient or expertise else []
    var expert:Array=["Perception"] if expertise else []
    return CORE.passive_check("Perception",abilities,skills,level,expert,advantage,disadvantage)

static func perception(rng:RandomNumberGenerator,bonus:int,
        advantage:bool=false,disadvantage:bool=false,halfling_lucky:bool=false)->Dictionary:
    return CORE.roll_d20(rng,bonus,advantage,disadvantage,halfling_lucky)

static func hide(rng:RandomNumberGenerator,bonus:int,
        armor_disadvantage:bool=false,halfling_lucky:bool=false,advantage:bool=false)->Dictionary:
    return CORE.roll_d20(rng,bonus,advantage,armor_disadvantage,halfling_lucky)

static func can_hide(visible_to_observer:bool,actual_light:int,
        natural_obscurement:bool=false,mask_of_wild:bool=false,
        behind_larger_creature:bool=false,naturally_stealthy:bool=false)->bool:
    if not visible_to_observer:return true
    if naturally_stealthy and behind_larger_creature:return true
    if mask_of_wild and natural_obscurement:return true
    # A clear, bright view blocks hiding; dim illumination is lightly obscured.
    return actual_light<LIGHTING.BRIGHT

static func notice_hidden(stealth_total:int,perception_total:int)->bool:
    # Ties favor the searching observer, as with contested hiding checks.
    return perception_total>=stealth_total

static func sound_heard(kind:String,distance_ft:float,blocked:bool=false,
        deafened:bool=false)->bool:
    if deafened:return false
    var limit:float=float(SOUND_FEET.get(kind,0.0))
    if blocked:limit*=0.5
    return limit>0.0 and distance_ft<=limit

static func sound_reveals_hidden(kind:String,stealth_total:int,passive_total:int)->bool:
    # Quiet movement is contested; loud physical actions expose their location.
    return kind in ["attack","explosion","booming_voice"] or notice_hidden(stealth_total,passive_total)

static func next_awareness(current:String,visual_contact:bool,heard_noise:bool,
        active_search:bool=false)->String:
    if visual_contact:return "detected"
    if heard_noise:return "suspicious"
    if active_search:return "searching"
    if current=="detected":return "searching"
    return current if current in ["suspicious","searching"] else "unaware"
