extends RefCounted
const HEAD_RULES = preload("res://race_head_rules.gd")
## Snapshot of user-authored Google Sheet Sheet1 B12:G34, 2026-11-28.
## Appearance only. 2014 5e abilities/traits are not implemented by this catalog.
## Incomplete subrace markers inherit their parent row and never fabricate data.
const PROFILES := {
    "Half-Elf": {
        "height_min": 59,
        "height_max": 73,
        "skin_colors": [
            "#F7DFC4",
            "#E8BE94",
            "#D2996C",
            "#A66E4E",
            "#7B4B2A",
            "#4A2C1D"
        ],
        "ear_style": "Standard Pointed",
        "frame": 0.86,
        "weight_lb": 102
    },
    "Orc": {
        "height_min": 66,
        "height_max": 80,
        "skin_colors": [
            "#7A8B7B",
            "#5E705D",
            "#8F9984",
            "#636B61",
            "#4A5448",
            "#3D453B"
        ],
        "ear_style": "Standard Pointed",
        "frame": 1.27,
        "weight_lb": 175
    },
    "Half-Orc": {
        "height_min": 60,
        "height_max": 78,
        "skin_colors": [
            "#9AA68E",
            "#7E8C74",
            "#8D8B7E",
            "#6A7363",
            "#5B584E",
            "#464B41"
        ],
        "ear_style": "Standard Pointed",
        "frame": 1.16,
        "weight_lb": 160
    },
    "Shifter": {
        "height_min": 56,
        "height_max": 70,
        "skin_colors": [
            "#E6C29F",
            "#C99A72",
            "#A8744F",
            "#8A5A3B",
            "#694228",
            "#4D2F1C"
        ],
        "ear_style": "Standard Pointed",
        "frame": 0.86,
        "weight_lb": 108
    },
    "High Elf": {
        "height_min": 56,
        "height_max": 74,
        "skin_colors": [
            "#FBE5D6",
            "#F3D1B8",
            "#E6BC98",
            "#D9A066",
            "#C08253",
            "#9E633C"
        ],
        "ear_style": "Elven",
        "frame": 0.85,
        "weight_lb": 108
    },
    "Wood Elf": {
        "height_min": 56,
        "height_max": 74,
        "skin_colors": [
            "#D9A77E",
            "#C68B59",
            "#A66E44",
            "#8C5835",
            "#73482B",
            "#593620"
        ],
        "ear_style": "Elven",
        "frame": 0.78,
        "weight_lb": 100
    },
    "Drow": {
        "height_min": 55,
        "height_max": 65,
        "skin_colors": [
            "#4A4656",
            "#3C3847",
            "#2E2B38",
            "#5C5468",
            "#23202B",
            "#18161E"
        ],
        "ear_style": "Elven",
        "frame": 0.86,
        "weight_lb": 102
    },
    "Eladrin": {
        "height_min": 56,
        "height_max": 78,
        "skin_colors": [
            "#F7D6E0",
            "#E8B86D",
            "#C96A3B",
            "#C8E2F0",
            "#A3C4BC",
            "#D9C2E9"
        ],
        "ear_style": "Elven",
        "frame": 0.78,
        "weight_lb": 100
    },
    "Shadar-kai": {
        "height_min": 58,
        "height_max": 72,
        "skin_colors": [
            "#E2E4E6",
            "#C8CCD0",
            "#AEB3B8",
            "#92989E",
            "#787D84",
            "#5E6369"
        ],
        "ear_style": "Elven",
        "frame": 0.85,
        "weight_lb": 105
    },
    "Tiefling": {
        "height_min": 59,
        "height_max": 73,
        "skin_colors": [
            "#C94A38",
            "#9E2A2B",
            "#7A1F28",
            "#8E6B99",
            "#5B4B73",
            "#D69B78"
        ],
        "ear_style": "Elven",
        "frame": 0.97,
        "weight_lb": 114
    },
    "Githyanki": {
        "height_min": 62,
        "height_max": 84,
        "skin_colors": [
            "#D4C36A",
            "#C2B253",
            "#A89B42",
            "#B8BA65",
            "#8F8739",
            "#736E2E"
        ],
        "ear_style": "Elven",
        "frame": 1.03,
        "weight_lb": 153
    },
    "Githzerai": {
        "height_min": 61,
        "height_max": 83,
        "skin_colors": [
            "#C9BD78",
            "#B5A965",
            "#9E9354",
            "#8B874B",
            "#75703E",
            "#5E5B32"
        ],
        "ear_style": "Elven",
        "frame": 1,
        "weight_lb": 123
    },
    "Goblin": {
        "height_min": 43,
        "height_max": 49,
        "skin_colors": [
            "#8FA34B",
            "#728739",
            "#A89F48",
            "#5C702D",
            "#7A7D3A",
            "#445421"
        ],
        "ear_style": "Goblinoid",
        "frame": 0.63,
        "weight_lb": 109
    },
    "Hobgoblin": {
        "height_min": 58,
        "height_max": 76,
        "skin_colors": [
            "#D46A4C",
            "#B84B31",
            "#9E3B24",
            "#853322",
            "#A85B43",
            "#6B2A1E"
        ],
        "ear_style": "Goblinoid",
        "frame": 1.25,
        "weight_lb": 168
    },
    "Bugbear": {
        "height_min": 74,
        "height_max": 96,
        "skin_colors": [
            "#C28F55",
            "#A6733F",
            "#8C5B2E",
            "#734721",
            "#593518",
            "#422611"
        ],
        "ear_style": "Goblinoid",
        "frame": 1.5,
        "weight_lb": 189
    },
    "Gnome": {
        "height_min": 37,
        "height_max": 43,
        "skin_colors": [
            "#F2C6B1",
            "#D9A082",
            "#BA7E5E",
            "#966146",
            "#7A5442",
            "#8B898A"
        ],
        "ear_style": "Goblinoid",
        "frame": 0.5,
        "weight_lb": 90
    },
    "Sea Elf": {
        "height_min": 56,
        "height_max": 70,
        "skin_colors": [
            "#B8E0DC",
            "#8FC7C3",
            "#6EB0B5",
            "#56919E",
            "#467885",
            "#7BA89E"
        ],
        "ear_style": "Aquatic",
        "frame": 0.67,
        "weight_lb": 114
    },
    "Firbolg": {
        "height_min": 76,
        "height_max": 98,
        "skin_colors": [
            "#D4B8BA",
            "#B3A8B5",
            "#98A3B0",
            "#7E8A96",
            "#C49B9B",
            "#6A7578"
        ],
        "ear_style": "Bovine",
        "frame": 1.44,
        "weight_lb": 228
    },
    "Human": {
        "height_min": 58,
        "height_max": 76,
        "skin_colors": [
            "#FDE2C8",
            "#E8B892",
            "#C68B59",
            "#9B643D",
            "#6E4226",
            "#422515"
        ],
        "ear_style": "Human",
        "frame": 1.06,
        "weight_lb": 161
    },
    "Dwarf": {
        "height_min": 46,
        "height_max": 56,
        "skin_colors": [
            "#F0C4A8",
            "#D49B78",
            "#B87956",
            "#945B3E",
            "#754630",
            "#8A8682"
        ],
        "ear_style": "Human",
        "frame": 1.5,
        "weight_lb": 210
    },
    "Halfling": {
        "height_min": 33,
        "height_max": 39,
        "skin_colors": [
            "#F5CBA7",
            "#E0A87E",
            "#C9885B",
            "#A86A42",
            "#87502E",
            "#663A1F"
        ],
        "ear_style": "Human",
        "frame": 0.4,
        "weight_lb": 75
    },
    "Aasimar": {
        "height_min": 58,
        "height_max": 76,
        "skin_colors": [
            "#FFF0DB",
            "#F3D9B1",
            "#DFBA78",
            "#C2915B",
            "#D6E4EB",
            "#8C5E3C"
        ],
        "ear_style": "Human",
        "frame": 0.67,
        "weight_lb": 133
    },
    "Goliath": {
        "height_min": 76,
        "height_max": 94,
        "skin_colors": [
            "#C2C5C8",
            "#A4A8AC",
            "#888D91",
            "#6D7278",
            "#55595E",
            "#3E4247"
        ],
        "ear_style": "Human",
        "frame": 2,
        "weight_lb": 260
    }
}
const GROUPS := {
    "Aasimar": ["Fallen Aasimar"],
    "Bugbear": [],
    "Dwarf": [
        "Hill Dwarf",
        "Mountain Dwarf"
    ],
    "Elf": [
        "High Elf",
        "Wood Elf",
        "Drow",
        "Eladrin",
        "Shadar-kai",
        "Sea Elf"
    ],
    "Firbolg": [],
    "Gith": [
        "Githyanki",
        "Githzerai"
    ],
    "Gnome": [
        "Forest Gnome",
        "Rock Gnome",
        "Deep Gnome"
    ],
    "Goblin": [],
    "Goliath": [],
    "Half-Elf": [],
    "Half-Orc": [],
    "Halfling": [
        "Lightfoot",
        "Stout"
    ],
    "Hobgoblin": [],
    "Human": [],
    "Orc": [],
    "Shifter": [
        "Beasthide",
        "Longtooth",
        "Swiftstride",
        "Wildhunt"
    ],
    "Tiefling": ["Asmodeus Tiefling"]
}
const RACE_ORDER := [
    "Aasimar",
    "Bugbear",
    "Dwarf",
    "Elf",
    "Firbolg",
    "Gith",
    "Gnome",
    "Goblin",
    "Goliath",
    "Half-Elf",
    "Half-Orc",
    "Halfling",
    "Hobgoblin",
    "Human",
    "Orc",
    "Shifter",
    "Tiefling"
]
const MISSING_SUBRACES := [
    "Hill Dwarf",
    "Mountain Dwarf",
    "Forest Gnome",
    "Rock Gnome",
    "Deep Gnome",
    "Lightfoot",
    "Stout",
    "Beasthide",
    "Longtooth",
    "Swiftstride",
    "Wildhunt"
]
const EAR_TYPES := {"Human":1,"Standard Pointed":2,"Elven":3,"Goblinoid":4,"Aquatic":5,"Bovine":6}

static func races() -> Array:
    return RACE_ORDER.duplicate()

static func subraces(race:String) -> Array:
    var choices:Variant=GROUPS.get(race,[])
    return choices.duplicate() if choices is Array else []

static func has_subraces(race:String) -> bool:
    return subraces(race).size()>0

static func incomplete(subrace:String) -> bool:
    return subrace in MISSING_SUBRACES

static func profile_name(race:String,subrace:String="") -> String:
    if not GROUPS.has(race):return ""
    if has_subraces(race):
        var options:Array=subraces(race)
        if not (subrace in options):return ""
        if PROFILES.has(subrace):return subrace
        return race if PROFILES.has(race) else ""
    return race if PROFILES.has(race) else ""

static func profile(race:String,subrace:String="") -> Dictionary:
    var name:String=profile_name(race,subrace)
    return (PROFILES[name] as Dictionary).duplicate(true) if name!="" else {}

static func roll(race:String,subrace:String,rng:RandomNumberGenerator) -> Dictionary:
    var source:Dictionary=profile(race,subrace)
    if source.is_empty():return {}
    var skins:Array=source["skin_colors"]
    var index:int=rng.randi_range(0,skins.size()-1)
    var inches:int=rng.randi_range(int(source["height_min"]),int(source["height_max"]))
    var result:Dictionary={
        "height_inches":inches,
        "height_scale":float(inches)/68.0,
        "frame_scale":float(source["frame"]),
        "weight_lb":float(source["weight_lb"]),
        "weight_scale":float(source["weight_lb"])/145.0,
        "skin_color":Color(str(skins[index])),
        "skin_slot":index,
        "ears":int(EAR_TYPES.get(str(source["ear_style"]),0))
    }
    result.merge(HEAD_RULES.roll(profile_name(race,subrace),rng))
    return result

static func tones(race:String,subrace:String) -> Array:
    var source:Dictionary=profile(race,subrace)
    var result:Array=[]
    if source.is_empty():return result
    for hex in source["skin_colors"]:result.append(Color(str(hex)))
    return result
