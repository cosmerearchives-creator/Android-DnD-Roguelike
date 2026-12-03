extends RefCounted
## Race/head/fur policy transcribed from the authoritative user Sheet1 (2026-11-30).
## Hair choices and configurations are intentionally independent.
const HEAD_OPTIONS := {
    "Half-Elf":["Human","Elf"],
    "Orc":["Orc"], "Half-Orc":["Orc"], "Shifter":["Lupine","Ursine","Feline"],
    "High Elf":["Elf"], "Wood Elf":["Elf"], "Drow":["Elf"],
    "Eladrin":["Elf"], "Shadar-kai":["Elf"], "Tiefling":["Human"],
    "Githyanki":["Gith"], "Githzerai":["Gith"],
    "Goblin":["Goblin"], "Hobgoblin":["Goblin"], "Bugbear":["Orc"],
    "Gnome":["Gnome"], "Sea Elf":["Sea Elf"], "Firbolg":["Orc"],
    "Human":["Human"], "Dwarf":["Dwarf"], "Halfling":["Human"],
    "Aasimar":["Human"], "Goliath":["Dwarf"]
}
const FUR_COLORS := {
    "Shifter/Lupine":["#85898C","#625D54","#303236"],
    "Shifter/Ursine":["#765439","#493326","#E8E4D9"],
    "Shifter/Feline":["#C17D40","#DED0B5","#242225"],
    "Bugbear":["#795638","#A68B62","#40352C"],
    "Firbolg":["#8C8981","#936344","#657782"]
}
const FILE_FAMILIES := {
    "Human":"human", "Elf":"elf", "Orc":"orc", "Dwarf":"dwarf",
    "Gith":"gith", "Gnome":"gnome", "Goblin":"goblin",
    "Sea Elf":"sea_elf", "Lupine":"lupine", "Ursine":"ursine",
    "Feline":"feline", "Firbolg":"firbolg"
}
const ASSET_FOLDER := "res://assets/appearance/heads/races/"
const EXISTING_FEMALE_GOBLIN := "res://assets/appearance/heads/female_goblin_head_only.glb"

static func profile_name(data:Dictionary)->String:
    var subrace:String=str(data.get("subrace",""))
    if HEAD_OPTIONS.has(subrace):return subrace
    var race:String=str(data.get("race",""))
    return race if HEAD_OPTIONS.has(race) else ""

static func fur_palette(profile:String,head_family:String)->Array:
    var key:String="Shifter/"+head_family if profile=="Shifter" else profile
    return FUR_COLORS.get(key,[])

static func roll(profile:String,rng:RandomNumberGenerator)->Dictionary:
    var options:Array=HEAD_OPTIONS.get(profile,[])
    if options.is_empty():return {}
    var family:String=str(options[rng.randi_range(0,options.size()-1)])
    var palette:Array=fur_palette(profile,family)
    return {
        "head_family":family,
        "fur_enabled":not palette.is_empty(),
        "fur_color":Color(str(palette[rng.randi_range(0,palette.size()-1)])) if not palette.is_empty() else Color("#9d8066")
    }

static func enforce(data:Dictionary)->void:
    var profile:String=profile_name(data)
    if profile=="":return
    var options:Array=HEAD_OPTIONS[profile]
    var family:String=str(data.get("head_family",""))
    if not options.has(family):family=str(options[0])
    data["head_family"]=family
    var palette:Array=fur_palette(profile,family)
    data["fur_enabled"]=not palette.is_empty()
    if not palette.is_empty():
        var raw:Variant=data.get("fur_color",Color(str(palette[0])))
        var current:Color=raw if raw is Color else Color(str(raw))
        var existing:String="#"+current.to_html(false).to_upper()
        if not palette.has(existing):current=Color(str(palette[0]))
        data["fur_color"]=current

static func asset_for(data:Dictionary)->String:
    var profile:String=profile_name(data)
    if profile=="":return ""
    var family:String=str(data.get("head_family",""))
    if not HEAD_OPTIONS[profile].has(family):return ""
    var gender:String=str(data.get("gender","Female"))
    if gender not in ["Female","Male"]:return ""
    if family=="Goblin" and gender=="Female":return EXISTING_FEMALE_GOBLIN
    if not FILE_FAMILIES.has(family):return ""
    return ASSET_FOLDER+gender.to_lower()+"_"+str(FILE_FAMILIES[family])+".glb"

static func textured_asset_for(data: Dictionary) -> String:
    var profile := profile_name(data)
    if profile == "": return ""
    var family := str(data.get("head_family", ""))
    if family not in HEAD_OPTIONS[profile]: return ""
    var gender := str(data.get("gender", "Female"))
    if gender not in ["Female", "Male"]: return ""
    var asset := "firbolg" if profile == "Firbolg" else str(FILE_FAMILIES.get(family, ""))
    return "res://assets/appearance/heads/textured/%s_%s.glb" % [gender.to_lower(), asset]
