extends RefCounted
## Shared six-second action economy for 2014 D&D 5e translated to realtime.
const CORE=preload("res://character_rules.gd")
const CONDITIONS=preload("res://condition_rules.gd")
const ROUND_SECONDS:=6.0
const SIZES=["Tiny","Small","Medium","Large","Huge","Gargantuan"]
const GENERAL=["Grapple","Escape Grapple","Release Grapple","Shove","Knock Prone",
    "Stand Up","Dodge","Dash","Disengage","Hide","Search"]

static func initial()->Dictionary:
    return {"action":0.0,"bonus":0.0,"reaction":0.0,
        "dodge":0.0,"dash":0.0,"disengage":0.0}

static func tick(state:Dictionary,delta:float)->Dictionary:
    # Mutate timers in place; dozens of NPCs must not allocate a new
    # dictionary every physics tick on low-memory Android devices.
    if delta<=0.0:
        return state
    for field in ["action","bonus","reaction","dodge","dash","disengage"]:
        var old:float=float(state.get(field,0.0))
        if old>0.0:
            state[field]=maxf(0.0,old-delta)
    return state

static func available(state:Dictionary,conditions:Array=[],cost:String="action")->bool:
    if not CONDITIONS.can_act(conditions):
        return false
    if cost=="reaction" and not CONDITIONS.can_react(conditions):
        return false
    if cost=="free":
        return true
    return float(state.get(cost,0.0))<=0.0

static func spend(state:Dictionary,cost:String="action")->Dictionary:
    var result:Dictionary=state.duplicate(true)
    if cost in ["action","bonus","reaction"]:
        result[cost]=ROUND_SECONDS
    return result

static func begin(state:Dictionary,ability:String)->Dictionary:
    var result:Dictionary=spend(state,"action")
    var name:String=ability.to_lower()
    if name in ["dodge","dash","disengage"]:
        result[name]=ROUND_SECONDS
    return result

static func size_allowed(attacker_size:String,target_size:String)->bool:
    var a:int=SIZES.find(attacker_size)
    var b:int=SIZES.find(target_size)
    return a>=0 and b>=0 and b<=a+1

static func grapple_allowed(attacker_size:String,target_size:String,free_hand:bool,in_reach:bool)->bool:
    return free_hand and in_reach and size_allowed(attacker_size,target_size)

static func shove_allowed(attacker_size:String,target_size:String,in_reach:bool)->bool:
    return in_reach and size_allowed(attacker_size,target_size)

static func opposed(rng:RandomNumberGenerator,attacker_bonus:int,defender_bonus:int,
        attacker_advantage:bool=false,attacker_disadvantage:bool=false,
        defender_advantage:bool=false,defender_disadvantage:bool=false)->Dictionary:
    var attacker:Dictionary=CORE.roll_d20(rng,attacker_bonus,attacker_advantage,attacker_disadvantage)
    var defender:Dictionary=CORE.roll_d20(rng,defender_bonus,defender_advantage,defender_disadvantage)
    # A tie preserves the status quo; initiating grapple/shove fails.
    return {"success":int(attacker.total)>int(defender.total),
        "attacker":int(attacker.total),"defender":int(defender.total)}

static func modifier_from_score(score:int,proficient:bool=false,level:int=1)->int:
    return CORE.modifier(score)+(CORE.proficiency_bonus(level) if proficient else 0)

static func dragged_speed_factor(attacker_size:String,target_size:String)->float:
    var a:int=SIZES.find(attacker_size)
    var b:int=SIZES.find(target_size)
    return 1.0 if a>=0 and b>=0 and b<=a-2 else 0.5

static func concentration_save(rng:RandomNumberGenerator,damage:int,con_bonus:int,
        conditions:Array=[],race:String="",subrace:String="")->Dictionary:
    var dc:int=CONDITIONS.concentration_dc(damage)
    var mods:Dictionary=CONDITIONS.saving_throw_modifiers(conditions,"CON",race,subrace)
    if bool(mods.auto_fail):
        return {"success":false,"dc":dc,"total":0}
    var roll:Dictionary=CORE.roll_d20(rng,con_bonus,bool(mods.advantage),bool(mods.disadvantage))
    roll["success"]=int(roll.total)>=dc
    roll["dc"]=dc
    return roll

static func can_stand(conditions:Array)->bool:
    return CONDITIONS.has_condition(conditions,"prone") and CONDITIONS.can_move(conditions)

static func can_hide(conditions:Array,visible_to_hostile:bool)->bool:
    return CONDITIONS.can_act(conditions) and not visible_to_hostile

static func clear_combat_flags(state:Dictionary)->Dictionary:
    var result:Dictionary=state.duplicate(true)
    for field in ["dodge","dash","disengage"]:
        result[field]=0.0
    return result
