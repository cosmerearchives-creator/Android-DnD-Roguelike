extends RefCounted
## Gold monochrome universal gameplay actions vs source-linked color artwork.
const ROOT="res://assets/action_icons/"
const UNIVERSAL={
    "Weapon Attack":"attack","Unarmed Strike":"attack",
    "Dodge":"dodge","Dash":"dash","Disengage":"disengage",
    "Grapple":"grapple","Shove":"shove","Knock Prone":"knock_prone",
    "Hide":"hide","Search":"search"}
const SPECIAL={"War Priest":"divine","Second Wind":"healing",
    "Martial Arts Bonus Strike":"martial","Shifting":"shifting",
    "End Shifting":"shifting","Longtooth Bite":"fang",
    "Retreat Dash":"retreat","Sustain Witch Bolt":"lightning"}
static func texture_for(id:String)->Texture2D:
    var file:String=str(UNIVERSAL.get(id,SPECIAL.get(id,"")))
    if file=="":return null
    var path:=ROOT+file+".svg"
    return load(path) as Texture2D if ResourceLoader.exists(path) else null
static func is_universal(id:String)->bool:
    return UNIVERSAL.has(id)
