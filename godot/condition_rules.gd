extends RefCounted
## 2014 D&D 5e conditions: data and persistence hooks for subsequent gameplay.
const CONDITIONS = ["blinded","charmed","deafened","exhaustion","frightened","grappled",
    "incapacitated","invisible","paralyzed","petrified","poisoned","prone","restrained",
    "stunned","unconscious"]
static func valid_condition(id:String)->bool:
    return CONDITIONS.has(id)
static func add_condition(active:Array,id:String,source:String="",duration_seconds:float=-1.0,save_ability:String="",save_dc:int=0)->Array:
    var copy:Array=active.duplicate(true)
    if not valid_condition(id):return copy
    for row in copy:
        if row is Dictionary and str(row.get("id",""))==id and str(row.get("source",""))==source:
            row["remaining"]=duration_seconds
            row["save_ability"]=save_ability
            row["save_dc"]=save_dc
            return copy
    copy.append({"id":id,"source":source,"remaining":duration_seconds,"save_ability":save_ability,"save_dc":save_dc})
    return copy
static func advance(active:Array,seconds:float)->Array:
    var result:Array=[]
    for entry in active:
        if not entry is Dictionary:continue
        var item:Dictionary=entry.duplicate(true)
        var remaining:float=float(item.get("remaining",-1.0))
        if remaining>=0.0:
            remaining-=maxf(seconds,0.0)
            if remaining<=0.0:continue
            item["remaining"]=remaining
        result.append(item)
    return result
static func has_condition(active:Array,id:String)->bool:
    for entry in active:
        if entry is Dictionary and str(entry.get("id",""))==id:return true
    return false
