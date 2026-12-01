extends RefCounted
## 2014 D&D 5e conditions, independent source tracking and realtime effects.
## One D&D round is six real/game seconds. Saving throws occur only when
## the originating effect explicitly grants one, never automatically.
const CONDITIONS = ["blinded","charmed","deafened","exhaustion","frightened","grappled",
    "incapacitated","invisible","paralyzed","petrified","poisoned","prone","restrained",
    "stunned","unconscious"]
const NO_ACTIONS = ["incapacitated","paralyzed","petrified","stunned","unconscious"]
const NO_MOVEMENT = ["grappled","paralyzed","petrified","restrained","stunned","unconscious"]
const AUTO_FAIL_STR_DEX = ["paralyzed","petrified","stunned","unconscious"]
const UNABLE_TO_SPEAK = ["paralyzed","petrified","unconscious"]
const SAVES = ["STR","DEX","CON","INT","WIS","CHA"]

static func valid_condition(id:String)->bool:
    return CONDITIONS.has(id)

static func has_condition(active:Array,id:String)->bool:
    for item in active:
        if item is Dictionary and str(item.get("id",""))==id:
            return true
    return false

static func sources(active:Array,id:String)->Array:
    var result:Array=[]
    for item in active:
        if item is Dictionary and str(item.get("id",""))==id:
            result.append(item.duplicate(true))
    return result

static func exhaustion_level(active:Array)->int:
    for item in active:
        if item is Dictionary and str(item.get("id",""))=="exhaustion":
            return clampi(int(item.get("levels",1)),0,6)
    return 0

static func add_exhaustion(active:Array,levels:int=1,source:String="")->Array:
    var result:Array=remove_condition(active,"exhaustion")
    var value:int=clampi(exhaustion_level(active)+maxi(levels,0),0,6)
    if value>0:
        result.append({"id":"exhaustion","levels":value,"source":source,
            "remaining":-1.0,"save_ability":"","save_dc":0})
    return result

static func recover_exhaustion(active:Array,levels:int=1)->Array:
    var result:Array=remove_condition(active,"exhaustion")
    var value:int=maxi(0,exhaustion_level(active)-maxi(levels,0))
    if value>0:
        result.append({"id":"exhaustion","levels":value,"source":"recovery",
            "remaining":-1.0,"save_ability":"","save_dc":0})
    return result

static func add_condition(active:Array,id:String,source:String="",duration_seconds:float=-1.0,
        save_ability:String="",save_dc:int=0,repeat_save:bool=false)->Array:
    var result:Array=active.duplicate(true)
    if not valid_condition(id):
        return result
    if id=="exhaustion":
        return add_exhaustion(result,1,source)
    for row in result:
        if row is Dictionary and str(row.get("id",""))==id and str(row.get("source",""))==source:
            row["remaining"]=duration_seconds
            row["save_ability"]=save_ability if SAVES.has(save_ability) else ""
            row["save_dc"]=maxi(0,save_dc)
            row["repeat_save"]=repeat_save
            row["save_clock"]=6.0
            return result
    result.append({"id":id,"source":source,"remaining":duration_seconds,
        "save_ability":save_ability if SAVES.has(save_ability) else "",
        "save_dc":maxi(0,save_dc),"repeat_save":repeat_save,"save_clock":6.0})
    return result

static func resolve_repeat_saves(active:Array,seconds:float,save_roll:Callable)->Array:
    if seconds<=0.0:
        return active
    var needs:bool=false
    for row in active:
        if row is Dictionary and bool(row.get("repeat_save",false)):
            needs=true
            break
    if not needs:
        return active
    var result:Array=[]
    for row in active:
        if not row is Dictionary:
            continue
        if not bool(row.get("repeat_save",false)) or int(row.get("save_dc",0))<=0:
            result.append(row)
            continue
        var new_row:Dictionary=row.duplicate(true)
        var left:float=float(new_row.get("save_clock",6.0))-seconds
        var saved:bool=false
        while left<=0.0:
            if save_roll.call(new_row):
                saved=true
                break
            left+=6.0
        if not saved:
            new_row["save_clock"]=left
            result.append(new_row)
    return result

static func remove_condition(active:Array,id:String,source:String="")->Array:
    var result:Array=[]
    for row in active:
        if not row is Dictionary:
            continue
        if str(row.get("id",""))==id and (source=="" or str(row.get("source",""))==source):
            continue
        result.append(row.duplicate(true))
    return result

static func advance(active:Array,seconds:float)->Array:
    if active.is_empty():
        return active
    var timed:bool=false
    for row in active:
        if row is Dictionary and float(row.get("remaining",-1.0))>=0.0:
            timed=true
            break
    if not timed:
        return active
    var result:Array=[]
    for entry in active:
        if not entry is Dictionary or not valid_condition(str(entry.get("id",""))):
            continue
        var row:Dictionary=entry.duplicate(true)
        var remaining:float=float(row.get("remaining",-1.0))
        if remaining>=0.0:
            remaining-=maxf(seconds,0.0)
            if remaining<=0.0:
                continue
            row["remaining"]=remaining
        result.append(row)
    return result

static func prevented_by_immunity(id:String,race:String,subrace:String="",tags:Array=[])->bool:
    # Magical sleep is an effect tag; it does not create a 16th condition.
    if tags.has("magical_sleep") and (race in ["Elf","Half-Elf"] or
            subrace in ["High Elf","Wood Elf","Drow","Eladrin","Shadar-kai"]):
        return true
    return false

static func racial_save_advantage(race:String,subrace:String,ability:String,tags:Array)->bool:
    var elf:bool=race in ["Elf","Half-Elf"] or subrace in ["High Elf","Wood Elf","Drow","Eladrin","Shadar-kai"]
    if tags.has("charm") and (elf or race=="Githzerai" or subrace=="Githzerai"):
        return true
    if tags.has("fear") and (race=="Halfling" or race=="Githzerai" or subrace=="Githzerai"):
        return true
    if tags.has("poison") and (race=="Dwarf" or subrace=="Stout"):
        return true
    if tags.has("magic") and ability in ["INT","WIS","CHA"] and race=="Gnome":
        return true
    return false

static func can_act(active:Array)->bool:
    for id in NO_ACTIONS:
        if has_condition(active,id):
            return false
    return exhaustion_level(active)<6

static func can_react(active:Array)->bool:
    return can_act(active)

static func can_move(active:Array)->bool:
    if exhaustion_level(active)>=5:
        return false
    for id in NO_MOVEMENT:
        if has_condition(active,id):
            return false
    return true

static func can_speak(active:Array)->bool:
    for id in UNABLE_TO_SPEAK:
        if has_condition(active,id):
            return false
    return true

static func is_aware(active:Array)->bool:
    return not (has_condition(active,"unconscious") or has_condition(active,"petrified"))

static func movement_factor(active:Array,actions:Dictionary={},crawling:bool=false)->float:
    if not can_move(active):
        return 0.0
    var factor:float=0.5 if exhaustion_level(active)>=2 else 1.0
    if crawling and has_condition(active,"prone"):
        factor*=0.5
    if float(actions.get("dash",0.0))>0.0:
        factor*=2.0
    return factor

static func attack_modifiers(attacker:Array,defender:Array,distance_ft:float,
        attacker_sees_defender:bool=true,defender_sees_attacker:bool=true,
        fear_source_visible:bool=true,defender_dodging:bool=false)->Dictionary:
    var advantage:bool=false
    var disadvantage:bool=false
    for id in ["blinded","poisoned","prone","restrained"]:
        if has_condition(attacker,id):
            disadvantage=true
    if has_condition(attacker,"frightened") and fear_source_visible:
        disadvantage=true
    if exhaustion_level(attacker)>=3:
        disadvantage=true
    if has_condition(attacker,"invisible") and not defender_sees_attacker:
        advantage=true
    if not attacker_sees_defender:
        disadvantage=true
    for id in ["blinded","paralyzed","petrified","restrained","stunned","unconscious"]:
        if has_condition(defender,id):
            advantage=true
    if has_condition(defender,"prone"):
        if distance_ft<=5.0:
            advantage=true
        else:
            disadvantage=true
    if defender_dodging and not has_condition(attacker,"blinded") and can_move(defender) and can_act(defender):
        disadvantage=true
    return {"advantage":advantage,"disadvantage":disadvantage,
        "auto_critical":distance_ft<=5.0 and (has_condition(defender,"paralyzed") or has_condition(defender,"unconscious")),
        "cancelled":advantage and disadvantage}

static func saving_throw_modifiers(active:Array,ability:String,race:String="",subrace:String="",
        tags:Array=[],dodging:bool=false)->Dictionary:
    var auto_fail:bool=ability in ["STR","DEX"] and (
        has_condition(active,"paralyzed") or has_condition(active,"petrified") or
        has_condition(active,"stunned") or has_condition(active,"unconscious"))
    return {"auto_fail":auto_fail,
        "advantage":racial_save_advantage(race,subrace,ability,tags) or
            (dodging and ability=="DEX" and can_move(active) and can_act(active)),
        "disadvantage":ability=="DEX" and has_condition(active,"restrained") or
            exhaustion_level(active)>=3}

static func check_auto_fail(active:Array,kind:String)->bool:
    return (kind=="sight" and has_condition(active,"blinded")) or (kind=="hearing" and has_condition(active,"deafened"))

static func check_disadvantage(active:Array,kind:String="",source_visible:bool=true)->bool:
    if exhaustion_level(active)>=1 or has_condition(active,"poisoned"):
        return true
    if has_condition(active,"frightened") and source_visible:
        return true
    if kind=="sight" and has_condition(active,"blinded"):
        return true
    if kind=="hearing" and has_condition(active,"deafened"):
        return true
    return false

static func concentration_dc(damage:int)->int:
    return maxi(10,int(maxi(0,damage)/2))

static func ends_concentration(active:Array)->bool:
    return not can_act(active)

static func social_check_advantage(active:Array,other_source:String)->bool:
    for row in sources(active,"charmed"):
        if str(row.get("source",""))==other_source:
            return true
    return false

static func all_damage_resistant(active:Array)->bool:
    return has_condition(active,"petrified")

static func names(active:Array)->Array[String]:
    var result:Array[String]=[]
    for row in active:
        if not row is Dictionary:
            continue
        var id:String=str(row.get("id",""))
        if id=="" or result.has(id):
            continue
        result.append(id)
    return result

static func summary(active:Array)->String:
    var rows:Array[String]=[]
    for id in names(active):
        var label:String=id.capitalize()
        if id=="exhaustion":
            label+=" %d" % exhaustion_level(active)
        else:
            var copies:Array=sources(active,id)
            if copies.size()>1:
                label+=" x%d" % copies.size()
            var shortest:float=INF
            for row in copies:
                if float(row.get("remaining",-1))>=0.0:
                    shortest=minf(shortest,float(row.remaining))
            if is_finite(shortest):
                label+=" %ds" % ceili(shortest)
        rows.append(label)
    return ", ".join(rows)

static func tooltip(active:Array,id:String)->String:
    var lines:Array[String]=[]
    if id=="exhaustion":
        return "Exhaustion level %d/6 (cumulative); long rest with food and water removes one level." % exhaustion_level(active)
    for row in sources(active,id):
        var source:String=str(row.get("source","unknown"))
        var duration:float=float(row.get("remaining",-1.0))
        var text:String="%s — %s" % [id.capitalize(),source]
        text+="; %ds remaining" % ceili(duration) if duration>=0.0 else "; until removed"
        if int(row.get("save_dc",0))>0:
            text+="; %s DC %d" % [str(row.get("save_ability","")),int(row.save_dc)]
        lines.append(text)
    return "\n".join(lines)
