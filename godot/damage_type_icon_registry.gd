extends RefCounted
## Original inline 256px vectors displayed at 23px, always tooltip-labeled.
const ROOT="res://assets/action_icons/"
const DAMAGE_TYPES=["bludgeoning","slashing","piercing","fire","cold",
    "lightning","poison","acid","thunder","force","radiant","necrotic","psychic"]
static func texture_for(kind:String)->Texture2D:
    var value:=kind.to_lower()
    if value not in DAMAGE_TYPES:return null
    var path:=ROOT+value+".svg"
    return load(path) as Texture2D if ResourceLoader.exists(path) else null
