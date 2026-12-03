extends RefCounted
## Core 2014 D&D 5e rest recovery and daily survival. No new scene or art assets.
const PROFILE=preload("res://character_profile.gd")
const CORE=preload("res://character_rules.gd")
const SHORT_SECONDS:=3600.0
const LONG_SECONDS:=28800.0
const TRANCE_SECONDS:=14400.0
const DAY_SECONDS:=86400.0
const TRANCE_SUBRACES=["High Elf","Wood Elf","Drow","Eladrin","Shadar-kai","Sea Elf"]
const SAVE_PATH:="user://rest_status.cfg"

static func hit_die(character_class:String)->int:
    return int(PROFILE.CLASS_HIT_DICE.get(character_class,10))

static func new_state(character_class:String="Fighter",level:int=1)->Dictionary:
    return {"hit_dice":{character_class:maxi(1,level)},"spent":{},
        "resources":{},"food":0.0,"water":0.0,"starvation_days":0.0,
        "sleep_debt":0,"next_survival":DAY_SECONDS,"next_sleep_check":DAY_SECONDS,
        "wizard_arcane_recovery":-DAY_SECONDS,"last_long_end":-DAY_SECONDS,"last_long_start":-DAY_SECONDS,"water_storage":0.5}

static func load_state(owner:String,character_class:String="Fighter",level:int=1,path:String=SAVE_PATH,elapsed:float=0.0)->Dictionary:
    var result:Dictionary=new_state(character_class,level)
    result["next_survival"]=elapsed+DAY_SECONDS
    result["next_sleep_check"]=elapsed+DAY_SECONDS
    var cfg:=ConfigFile.new()
    if cfg.load(path)!=OK or str(cfg.get_value("rest","owner_key",""))!=owner:return result
    var stored:Variant=cfg.get_value("rest","state",{})
    if stored is Dictionary:
        for key in result:
            if stored.has(key):result[key]=stored[key]
    return result

static func save_state(owner:String,state:Dictionary,path:String=SAVE_PATH)->void:
    var cfg:=ConfigFile.new()
    cfg.set_value("rest","owner_key",owner)
    cfg.set_value("rest","state",state)
    cfg.save(path)

static func available_dice(state:Dictionary,character_class:String)->int:
    return maxi(0,int(state.get("hit_dice",{}).get(character_class,0))-int(state.get("spent",{}).get(character_class,0)))

static func spend_die(state:Dictionary,character_class:String,constitution_modifier:int,hp:int,max_hp:int,rng:RandomNumberGenerator)->Dictionary:
    if available_dice(state,character_class)<=0:return {"success":false,"reason":"No Hit Dice remaining"}
    var roll:int=rng.randi_range(1,hit_die(character_class))
    var healing:int=maxi(0,roll+constitution_modifier)
    var spent:Dictionary=state.get("spent",{}).duplicate()
    spent[character_class]=int(spent.get(character_class,0))+1
    state["spent"]=spent
    var new_hp:int=mini(max_hp,hp+healing)
    return {"success":true,"roll":roll,"healing":new_hp-hp,"rolled_healing":healing,"hp":new_hp}

static func register_resource(state:Dictionary,id:String,maximum:int,recharge:String)->void:
    if not recharge in ["short","long","none"]:return
    var resources:Dictionary=state.get("resources",{}).duplicate(true)
    var old:Dictionary=resources.get(id,{})
    resources[id]={"max":maxi(0,maximum),"remaining":clampi(int(old.get("remaining",maximum)),0,maxi(0,maximum)),"recharge":recharge}
    state["resources"]=resources

static func spend_resource(state:Dictionary,id:String)->bool:
    var resources:Dictionary=state.get("resources",{}).duplicate(true)
    if not resources.has(id) or int(resources[id].get("remaining",0))<=0:return false
    resources[id]["remaining"]=int(resources[id]["remaining"])-1
    state["resources"]=resources
    return true

static func recharge(state:Dictionary,long_rest:bool)->void:
    var resources:Dictionary=state.get("resources",{}).duplicate(true)
    for id in resources:
        var entry:Dictionary=resources[id]
        if str(entry.get("recharge","none"))=="short" or (long_rest and str(entry.get("recharge","none"))=="long"):
            entry["remaining"]=int(entry.get("max",0))
    state["resources"]=resources

static func can_trance(race:String,subrace:String)->bool:
    return subrace in TRANCE_SUBRACES or (race=="Sea Elf" and subrace!="Half-Elf")

static func can_long_rest(state:Dictionary,elapsed:float)->bool:
    return elapsed-float(state.get("last_long_end",-DAY_SECONDS))>=DAY_SECONDS

static func recover_hit_dice(state:Dictionary)->int:
    var pools:Dictionary=state.get("hit_dice",{})
    var spent:Dictionary=state.get("spent",{}).duplicate()
    var maximum:int=0
    for pool in pools:maximum+=int(pools[pool])
    var recover:int=maxi(1,int(floor(maximum/2.0)))
    var restored:int=0
    for pool in pools:
        var take:int=mini(recover-restored,int(spent.get(pool,0)))
        if take>0:
            spent[pool]=int(spent[pool])-take
            restored+=take
        if restored>=recover:break
    state["spent"]=spent
    return restored

static func finish_short(state:Dictionary)->void:
    recharge(state,false)

static func finish_long(state:Dictionary,elapsed:float,nourished:bool=false,duration_seconds:float=LONG_SECONDS)->Dictionary:
    var recovered:int=recover_hit_dice(state)
    recharge(state,true)
    state["last_long_start"]=elapsed-duration_seconds
    state["last_long_end"]=elapsed
    state["sleep_debt"]=0
    state["next_sleep_check"]=elapsed+DAY_SECONDS
    # Food/water may have been consumed earlier today; rest recovery requires enough of each.
    return {"hit_dice":recovered,"recover_exhaustion":nourished}

static func eat(state:Dictionary,pounds:float)->void:
    state["food"]=maxf(0.0,float(state.get("food",0.0))+maxf(0.0,pounds))

static func drink(state:Dictionary,gallons:float)->void:
    state["water"]=maxf(0.0,float(state.get("water",0.0))+maxf(0.0,gallons))

static func advance_survival(state:Dictionary,elapsed:float,con_modifier:int,rng:RandomNumberGenerator,hot:bool=false,existing_exhaustion:int=0)->int:
    var gained:int=0
    var water_required:float=2.0 if hot else 1.0
    while elapsed>=float(state.get("next_survival",DAY_SECONDS)):
        var food:float=float(state.get("food",0.0))
        var water:float=float(state.get("water",0.0))
        if food>=1.0:state["starvation_days"]=0.0
        else:state["starvation_days"]=float(state.get("starvation_days",0.0))+(0.5 if food>=0.5 else 1.0)
        if float(state["starvation_days"])>float(maxi(1,3+con_modifier)):gained+=1
        if water<water_required*0.5:gained+=2 if existing_exhaustion+gained>0 else 1
        elif water<water_required and rng.randi_range(1,20)+con_modifier<15:gained+=2 if existing_exhaustion+gained>0 else 1
        state["food"]=maxf(0.0,food-1.0)
        state["water"]=maxf(0.0,water-water_required)
        state["next_survival"]=float(state.get("next_survival",DAY_SECONDS))+DAY_SECONDS
    while elapsed>=float(state.get("next_sleep_check",DAY_SECONDS)):
        state["sleep_debt"]=int(state.get("sleep_debt",0))+1
        var dc:int=10+5*(int(state["sleep_debt"])-1)
        if rng.randi_range(1,20)+con_modifier<dc:gained+=1
        state["next_sleep_check"]=float(state.get("next_sleep_check",DAY_SECONDS))+DAY_SECONDS
    return gained
