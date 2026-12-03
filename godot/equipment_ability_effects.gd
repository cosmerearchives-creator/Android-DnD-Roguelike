extends RefCounted
## Temporary equipment-derived scores, never written into hero.cfg or base
## character creation rolls. +2 WIS is custom equipment (not PHB armor).
const ROBE_ID:="robe_of_wisdom"

static func adjusted_scores(base_scores:Dictionary,body_id:String)->Dictionary:
    var scores:Dictionary=base_scores.duplicate(true)
    if body_id==ROBE_ID and scores.has("WIS"):
        scores["WIS"]=int(scores["WIS"])+2
    return scores

static func wisdom_bonus(body_id:String)->int:
    return 2 if body_id==ROBE_ID else 0
