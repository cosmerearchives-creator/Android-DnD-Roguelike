extends RefCounted
const RACE_HEADS = preload("res://race_head_rules.gd")
## One persisted appearance for creator, world character and inventory viewport.
const HAIR := ["None", "Wavy", "Short", "Braid"]
const BEARDS := ["None", "Full Beard"]
const EARS := ["None", "Human", "Standard Point", "Elven", "Goblinoid", "Aquatic", "Bovine"]
## A rigid mesh follows the user's original 66-bone female head joint; no rig is added.
## The separate supplied mesh has no skin weights. Neck bending is NOT supported.
const HEADS := ["Original", "Female Goblin (Test)"]
const HEAD_FILES := ["", "res://assets/appearance/heads/female_goblin_head_only.glb"]
## Generated exclusively from real female body *back* skin UV samples.
## The original user head PBR atlas and all other maps stay unchanged.
const HEAD_MATCHED_ALBEDO := "res://assets/appearance/heads/female_goblin_head_body_matched_basecolor.png"
# UV samples of the users' untouched back/shoulder source skin:
# female 2597 samples = RGB 240/159/114; male 1229 = RGB 253/184/146.
# Race-head GLBs have no albedo texture, so WHITE tint mismatched the body.
const HEAD_FEMALE_BODY_BASE := Color8(240,159,114)
const HEAD_MALE_BODY_BASE := Color8(253,184,146)
# The original quad body uses peach skin and supplied textured Goblin heads
# use olive skin. Multiplying both by the same tint cannot produce one chosen
# color. These are measured source-atlas skin references, not new textures.
const QUAD_FEMALE_SKIN_REFERENCE := Color8(248,160,120)
const QUAD_MALE_SKIN_REFERENCE := Color8(248,184,152)
const QUAD_GOBLIN_SKIN_REFERENCE := Color8(144,128,48)
const FACIAL_COLORS_SHADER := preload("res://head_facial_colors.gdshader")
const DEFAULT_EYE_COLOR := Color("#69836d")
const DEFAULT_LIP_COLOR := Color("#9b6161")
# Match the existing supplied hairstyle atlases; no original hair texture is
# recolored or replaced. Crown pigment is drawn on the head's real sculpt.
const HAIR_SCALP_BASE := [Color.TRANSPARENT,Color8(161,99,64),Color8(118,96,82),Color8(72,44,89)]
const HEAD_SOURCE_SCALES := [1.0, 0.85]
const HEAD_SCALE_MIN := 0.5
const HEAD_SCALE_MAX := 2.5
const HEAD_OFFSET_LIMIT := 0.45
const HEAD_ROTATION_LIMIT := 180.0
const HEAD_NECK_CUT_Y := 1.435
static var _headless_mesh_cache:Dictionary = {}
static var _race_head_fit_cache:Dictionary = {}
const EAR_COLLECTION := "res://assets/appearance/ears/ear_collection.glb"
const EAR_MESH_NAMES := ["", "Aquatic", "StandardPoint", "Elven", "Goblinoid", "Human", "Bovine"]
const EAR_ICONS := [
    "", "res://assets/appearance/ears/ears_aquatic_side_thumbnail.png",
    "res://assets/appearance/ears/ears_standard_point_side_thumbnail.png",
    "res://assets/appearance/ears/ears_elven_side_thumbnail.png",
    "res://assets/appearance/ears/ears_goblinoid_side_thumbnail.png",
    "res://assets/appearance/ears/ears_human_side_thumbnail.png",
    "res://assets/appearance/ears/ears_bovine_side_thumbnail.png"
]
const DEFAULT_SKIN_COLOR := Color.WHITE
## Sampled UV-albedo balance versus the existing female head's skin map.
## Keeps both 2048px source materials byte-identical; only adjusts runtime
## albedo factor so differently baked ear textures blend more closely.
## Human, Standard Point, Elven, Goblinoid, Aquatic, Bovine.
const EAR_SKIN_BALANCE := [
    Color.WHITE,
    Color(1.28,1.24,1.18),
    Color(1.02,1.17,1.21),
    Color(1.02,1.18,1.21),
    Color(1.03,1.22,1.27),
    Color(1.24,1.24,1.15),
    Color(1.24,1.24,1.15)
]
const EAR_SCALE_MIN := 0.35
const EAR_SCALE_MAX := 2.5
const EAR_SPACING_MIN := 0.55
const EAR_SPACING_MAX := 1.8
const EAR_ROTATION_LIMIT := 90.0
const EAR_ROTATION_STEP := 5.0
const EAR_BASE_WIDTH := 0.19
const EAR_HEAD_Y := 0.025
const EAR_HEAD_Z := 0.0

const FILES := {
    "hair": ["", "res://assets/appearance/hair_wavy.glb", "res://assets/appearance/hair_short.glb", "res://assets/appearance/hair_braid.glb"],
    "beard": ["", "res://assets/appearance/beard_full.glb"]
}
const DIMENSIONS := {
    "hair": [Vector3.ZERO, Vector3(0.903253,1.898732,1.034521), Vector3(1.501402,1.573253,1.903303), Vector3(1.437447,1.896282,1.600468)],
    "beard": [Vector3.ZERO, Vector3(1.473436,1.906936,0.674502)]
}
const SAVE := "user://appearance.cfg"
const DEFAULT_HAIR_COLOR := Color("#ffffff")
const DEFAULT_BEARD_SCALE := 1.0
const BODY_HEIGHT_MIN := 30.0 / 68.0
const BODY_HEIGHT_MAX := 120.0 / 68.0
const BODY_WEIGHT_MIN := 40.0 / 145.0
const BODY_WEIGHT_MAX := 300.0 / 145.0
const BODY_FRAME_MIN := 0.25
const BODY_FRAME_MAX := 2.0
const BEARD_SCALE_MIN := 0.5
const BEARD_SCALE_MAX := 3.0
const EAR_MAPPING_VERSION := 2
const PRESET_SKIN_COLORS := [
    Color("#cba589"),Color("#d7b29b"),Color("#ab806b"),
    Color("#845c4b"),Color("#b7a18a"),Color("#e2cbb5")
]
const DEFAULT_CUSTOM_SKIN := [Color.WHITE,Color("#c4a185")]
const FUR_MAP := "res://assets/appearance/bugbear_fur_tile.png"
const FUR_NORMAL_MAP := "res://assets/appearance/bugbear_fur_normal.png"
const DEFAULT_FUR_DEPTH := 0.45
const FUR_SHADER := preload("res://fur_skin_overlay.gdshader")
const SKIN_PATTERN_SHADER := preload("res://skin_pattern_overlay.gdshader")
const SKIN_PATTERN_NAMES := ["None","Bovine","Striped","Spotted","Mottled","Depigmented","Freckled"]
const FUR_SHELLS := preload("res://fur_shell_renderer.gd")
const DEFAULT_FUR_COLOR := Color("#9d8066")
const DEFAULT_FUR_TILING := 18.0
static func hair_color(data: Dictionary) -> Color:
    var value:Variant=data.get("hair_color",DEFAULT_HAIR_COLOR)
    return value if value is Color else DEFAULT_HAIR_COLOR

static func settings() -> Dictionary:
    var cfg := ConfigFile.new()
    cfg.load(SAVE)
    var selected:=clampi(int(cfg.get_value("appearance","hair",0)),0,HAIR.size()-1)
    var old_offset:=_read_offset(cfg,"hair_offset")
    var old_size:=clampf(float(cfg.get_value("appearance","hair_scale",1.0)),0.5,3.0)
    var offsets:Array=[]
    var scales:Array=[]
    for i in range(HAIR.size()):
        var offset_key:="hair_offset_%d" % i
        var scale_key:="hair_scale_%d" % i
        offsets.append(_read_offset(cfg,offset_key) if cfg.has_section_key("appearance",offset_key) else (old_offset if i==selected else Vector3.ZERO))
        scales.append(clampf(float(cfg.get_value("appearance",scale_key,old_size if i==selected else 1.0)),0.5,3.0))
    var selected_ears:=clampi(int(cfg.get_value("appearance","ears",0)),0,EARS.size()-1)
    var old_mapping:=int(cfg.get_value("appearance","ear_mapping_version",1))
    # Legacy Human was actually the Aquatic mesh and vice versa.
    # Migrate indices + complete fitting profiles, not just display labels.
    if old_mapping<EAR_MAPPING_VERSION:
        if selected_ears==1:selected_ears=5
        elif selected_ears==5:selected_ears=1
    var legacy_ear_offset:=_read_offset(cfg,"ear_offset")
    var legacy_ear_size:=clampf(float(cfg.get_value("appearance","ear_scale",1.0)),EAR_SCALE_MIN,EAR_SCALE_MAX)
    var legacy_ear_spacing:=clampf(float(cfg.get_value("appearance","ear_spacing",1.0)),EAR_SPACING_MIN,EAR_SPACING_MAX)
    var ear_offsets:Array=[]
    var ear_sizes:Array=[]
    var ear_spacings:Array=[]
    var ear_rotations:Array=[]
    var legacy_rotation:Variant=cfg.get_value("appearance","ear_rotation",Vector3.ZERO)
    if not (legacy_rotation is Vector3):legacy_rotation=Vector3.ZERO
    for i in range(EARS.size()):
        var offset_key:="ear_offset_%d" % i
        var size_key:="ear_scale_%d" % i
        var spacing_key:="ear_spacing_%d" % i
        ear_offsets.append(_read_offset(cfg,offset_key) if cfg.has_section_key("appearance",offset_key) else (legacy_ear_offset if i==selected_ears else Vector3.ZERO))
        ear_sizes.append(clampf(float(cfg.get_value("appearance",size_key,legacy_ear_size if i==selected_ears else 1.0)),EAR_SCALE_MIN,EAR_SCALE_MAX))
        ear_spacings.append(clampf(float(cfg.get_value("appearance",spacing_key,legacy_ear_spacing if i==selected_ears else 1.0)),EAR_SPACING_MIN,EAR_SPACING_MAX))
        var rotation_key:="ear_rotation_%d" % i
        var default_rotation:Vector3=legacy_rotation if i==selected_ears else Vector3.ZERO
        var rotation_value:Variant=cfg.get_value("appearance",rotation_key,default_rotation)
        var rotation:Vector3=rotation_value if rotation_value is Vector3 else Vector3.ZERO
        for axis in range(3):rotation[axis]=clampf(rotation[axis],-EAR_ROTATION_LIMIT,EAR_ROTATION_LIMIT)
        ear_rotations.append(rotation)
    if old_mapping<EAR_MAPPING_VERSION:
        for values in [ear_offsets,ear_sizes,ear_spacings,ear_rotations]:
            var original:Variant=values[1]
            values[1]=values[5]
            values[5]=original
    var selected_head:=clampi(int(cfg.get_value("appearance","head",0)),0,HEADS.size()-1)
    var head_offsets:Array=[]
    var head_rotations:Array=[]
    var head_scales:Array=[]
    for i in range(HEADS.size()):
        var off:Variant=cfg.get_value("appearance","head_offset_%d" % i,Vector3.ZERO)
        var rot:Variant=cfg.get_value("appearance","head_rotation_%d" % i,Vector3.ZERO)
        head_offsets.append(off if off is Vector3 else Vector3.ZERO)
        head_rotations.append(rot if rot is Vector3 else Vector3.ZERO)
        head_scales.append(clampf(float(cfg.get_value("appearance","head_scale_%d" % i,1.0)),HEAD_SCALE_MIN,HEAD_SCALE_MAX))
    var selected_beard:=clampi(int(cfg.get_value("appearance","beard",0)),0,BEARDS.size()-1)
    var beard_offsets:Array=[]
    var beard_scales:Array=[]
    var old_beard_offset:=_read_offset(cfg,"beard_offset")
    var old_beard_scale:=clampf(float(cfg.get_value("appearance","beard_scale",DEFAULT_BEARD_SCALE)),BEARD_SCALE_MIN,BEARD_SCALE_MAX)
    for i in range(BEARDS.size()):
        beard_offsets.append(_read_offset(cfg,"beard_offset_%d" % i) if cfg.has_section_key("appearance","beard_offset_%d" % i) else (old_beard_offset if i==selected_beard else Vector3.ZERO))
        beard_scales.append(clampf(float(cfg.get_value("appearance","beard_scale_%d" % i,old_beard_scale if i==selected_beard else DEFAULT_BEARD_SCALE)),BEARD_SCALE_MIN,BEARD_SCALE_MAX))
    var custom_skin:Array=[]
    for i in range(2):
        var original_color:Variant=cfg.get_value("appearance","custom_skin_%d" % i,cfg.get_value("appearance","skin_color",DEFAULT_CUSTOM_SKIN[i]) if i==0 else DEFAULT_CUSTOM_SKIN[i])
        custom_skin.append(original_color if original_color is Color else DEFAULT_CUSTOM_SKIN[i])
    var loaded:Dictionary={"head":selected_head,
        "head_offset":head_offsets[selected_head],
        "head_rotation":head_rotations[selected_head],
        "head_scale":head_scales[selected_head],
        "head_offsets":head_offsets,
        "head_rotations":head_rotations,
        "head_scales":head_scales,
        "head_fit_presets":cfg.get_value("appearance","head_fit_presets",{}),
        "hair":selected,
        "beard":selected_beard,
        "beard_scale":beard_scales[selected_beard],
        "beard_scales":beard_scales,
        "beard_offset":beard_offsets[selected_beard],
        "beard_offsets":beard_offsets,
        "skin_slot":clampi(int(cfg.get_value("appearance","skin_slot",6)),0,7),
        "custom_skin":custom_skin,
        "skin_pattern":clampi(int(cfg.get_value("appearance","skin_pattern",0)),0,SKIN_PATTERN_NAMES.size()-1),
        "skin_pattern_color":cfg.get_value("appearance","skin_pattern_color",Color("#2e241e")),
        "skin_pattern_scale":clampf(float(cfg.get_value("appearance","skin_pattern_scale",3.0)),0.25,15.0),
        "skin_pattern_coverage":clampf(float(cfg.get_value("appearance","skin_pattern_coverage",0.45)),0.0,1.0),
        "skin_pattern_softness":clampf(float(cfg.get_value("appearance","skin_pattern_softness",0.08)),0.005,0.35),
        "skin_pattern_intensity":clampf(float(cfg.get_value("appearance","skin_pattern_intensity",1.0)),0.0,1.0),
        "skin_pattern_seed":clampf(float(cfg.get_value("appearance","skin_pattern_seed",0.0)),0.0,999.0),
        "fur_enabled":bool(cfg.get_value("appearance","fur_enabled",false)),
        "fur_color":cfg.get_value("appearance","fur_color",DEFAULT_FUR_COLOR),
        "fur_tiling":clampf(float(cfg.get_value("appearance","fur_tiling",DEFAULT_FUR_TILING)),2.0,40.0),
        "fur_depth":clampf(float(cfg.get_value("appearance","fur_depth",DEFAULT_FUR_DEPTH)),0.0,2.0),
        "fur_under_length":clampf(float(cfg.get_value("appearance","fur_under_length",0.005)),0.0,0.015),
        "fur_under_density":clampf(float(cfg.get_value("appearance","fur_under_density",0.65)),0.0,1.0),
        "fur_guard_length":clampf(float(cfg.get_value("appearance","fur_guard_length",0.035)),0.0,0.14),
        "fur_guard_density":clampf(float(cfg.get_value("appearance","fur_guard_density",0.50)),0.0,1.0),
        "ear_mapping_version":EAR_MAPPING_VERSION,
        "race":str(cfg.get_value("appearance","race","")),
        "subrace":str(cfg.get_value("appearance","subrace","")),
        "head_family":str(cfg.get_value("appearance","head_family","")),
        "race_saved_states":cfg.get_value("appearance","race_saved_states",{}),
        "race_last_subrace":cfg.get_value("appearance","race_last_subrace",{}),
        "height_scale":clampf(float(cfg.get_value("appearance","height_scale",1.0)),BODY_HEIGHT_MIN,BODY_HEIGHT_MAX),
        "frame_scale":clampf(float(cfg.get_value("appearance","frame_scale",1.0)),BODY_FRAME_MIN,BODY_FRAME_MAX),
        "weight_scale":clampf(float(cfg.get_value("appearance","weight_scale",1.0)),BODY_WEIGHT_MIN,BODY_WEIGHT_MAX),
        "hair_offset":offsets[selected],
        "hair_scale":scales[selected],
        "hair_offsets":offsets,
        "hair_scales":scales,
        "hair_color":cfg.get_value("appearance","hair_color",DEFAULT_HAIR_COLOR),
        "ears":selected_ears,
        "ear_offset":ear_offsets[selected_ears],
        "ear_scale":ear_sizes[selected_ears],
        "ear_spacing":ear_spacings[selected_ears],
        "ear_offsets":ear_offsets,
        "ear_scales":ear_sizes,
        "ear_spacings":ear_spacings,
        "ear_rotation":ear_rotations[selected_ears],
        "ear_rotations":ear_rotations,
        "skin_color":cfg.get_value("appearance","skin_color",DEFAULT_SKIN_COLOR),
        "eye_color":cfg.get_value("appearance","eye_color",DEFAULT_EYE_COLOR),
        "lip_color":cfg.get_value("appearance","lip_color",DEFAULT_LIP_COLOR),
        "gender":str(cfg.get_value("appearance","gender","Female")),
        "gender_positions":cfg.get_value("appearance","gender_positions",{})}
    initialize_gender_profiles(loaded)
    RACE_HEADS.enforce(loaded)
    return loaded

## One independent fitting profile per model. For pre-v225 saves, the user's
## calibrated female XYZ/size/ear rotations seed BOTH profiles once, then diverge.
## Gender never alters or deletes the original authored hair/ear assets.
const GENDER_POSITION_KEYS := ["hair_offsets","hair_scales","beard_offsets","beard_scales","ear_offsets","ear_scales","ear_spacings","ear_rotations","head_offsets","head_rotations","head_scales"]
static func _position_snapshot(data:Dictionary)->Dictionary:
    remember_current_hair(data)
    remember_current_beard(data)
    remember_current_ears(data)
    remember_current_head(data)
    var result:Dictionary={}
    for key in GENDER_POSITION_KEYS:
        var value:Variant=data.get(key,[])
        result[key]=value.duplicate(true) if value is Array else []
    return result

static func _apply_gender_positions(data:Dictionary,positions:Dictionary)->void:
    for key in GENDER_POSITION_KEYS:
        var source:Variant=positions.get(key,data.get(key,[]))
        if source is Array and source.size()==(HAIR.size() if key.begins_with("hair_") else BEARDS.size() if key.begins_with("beard_") else HEADS.size() if key.begins_with("head_") else EARS.size()):
            data[key]=source.duplicate(true)
    var hair:int=clampi(int(data.get("hair",0)),0,HAIR.size()-1)
    var beard:int=clampi(int(data.get("beard",0)),0,BEARDS.size()-1)
    var ears:int=clampi(int(data.get("ears",0)),0,EARS.size()-1)
    data["hair_offset"]=data["hair_offsets"][hair]
    data["hair_scale"]=data["hair_scales"][hair]
    data["beard_offset"]=data["beard_offsets"][beard]
    data["beard_scale"]=data["beard_scales"][beard]
    data["ear_offset"]=data["ear_offsets"][ears]
    data["ear_scale"]=data["ear_scales"][ears]
    data["ear_spacing"]=data["ear_spacings"][ears]
    data["ear_rotation"]=data["ear_rotations"][ears]
    var head:int=clampi(int(data.get("head",0)),0,HEADS.size()-1)
    data["head_offset"]=data["head_offsets"][head]
    data["head_rotation"]=data["head_rotations"][head]
    data["head_scale"]=data["head_scales"][head]

static func initialize_gender_profiles(data:Dictionary)->void:
    var stored:Variant=data.get("gender_positions",{})
    var profiles:Dictionary=stored if stored is Dictionary else {}
    if not profiles.has("Female"):
        profiles["Female"]=_position_snapshot(data)
    if not profiles.has("Male"):
        profiles["Male"]=(profiles["Female"] as Dictionary).duplicate(true)
    data["gender_positions"]=profiles
    var gender:String=str(data.get("gender","Female"))
    if gender not in ["Male","Female"]:gender="Female"
    data["gender"]=gender
    _apply_gender_positions(data,profiles[gender])

static func remember_gender_profile(data:Dictionary)->void:
    if not data.has("gender_positions"):initialize_gender_profiles(data)
    var profiles:Dictionary=data["gender_positions"]
    profiles[str(data.get("gender","Female"))]=_position_snapshot(data)
    data["gender_positions"]=profiles

static func switch_gender(data:Dictionary,new_gender:String)->void:
    if new_gender not in ["Male","Female"]:return
    if not data.has("gender_positions"):initialize_gender_profiles(data)
    remember_gender_profile(data)
    data["gender"]=new_gender
    _apply_gender_positions(data,data["gender_positions"][new_gender])

static func _read_offset(cfg: ConfigFile,key: String) -> Vector3:
    var raw: Variant=cfg.get_value("appearance",key,Vector3.ZERO)
    if raw is Vector3:return raw
    return Vector3.ZERO

## Preserve each hairstyle's manual XYZ trim and size separately. Legacy saves
## are assigned only to the hairstyle that was actually selected.
static func remember_current_hair(data: Dictionary) -> void:
    var selected:=clampi(int(data.get("hair",0)),0,HAIR.size()-1)
    var offsets:Array=data.get("hair_offsets",[])
    if offsets.size()!=HAIR.size():
        offsets=[]
        for i in range(HAIR.size()):offsets.append(Vector3.ZERO)
    var sizes:Array=data.get("hair_scales",[])
    if sizes.size()!=HAIR.size():
        sizes=[]
        for i in range(HAIR.size()):sizes.append(1.0)
    var raw_offset:Variant=data.get("hair_offset",Vector3.ZERO)
    offsets[selected]=raw_offset if raw_offset is Vector3 else Vector3.ZERO
    sizes[selected]=clampf(float(data.get("hair_scale",1.0)),0.5,3.0)
    data["hair_offsets"]=offsets
    data["hair_scales"]=sizes

static func select_hair(data: Dictionary,index: int) -> void:
    remember_current_hair(data)
    var next_index:=clampi(index,0,HAIR.size()-1)
    data["hair"]=next_index
    data["hair_offset"]=data["hair_offsets"][next_index]
    data["hair_scale"]=data["hair_scales"][next_index]

## Each beard saves independent XYZ fitting and uniform scale.
static func remember_current_beard(data: Dictionary) -> void:
    var selected:=clampi(int(data.get("beard",0)),0,BEARDS.size()-1)
    var offsets:Array=data.get("beard_offsets",[])
    var scales:Array=data.get("beard_scales",[])
    if offsets.size()!=BEARDS.size():
        offsets=[]
        for i in range(BEARDS.size()):offsets.append(Vector3.ZERO)
    if scales.size()!=BEARDS.size():
        scales=[]
        for i in range(BEARDS.size()):scales.append(DEFAULT_BEARD_SCALE)
    offsets[selected]=data.get("beard_offset",Vector3.ZERO)
    scales[selected]=clampf(float(data.get("beard_scale",DEFAULT_BEARD_SCALE)),BEARD_SCALE_MIN,BEARD_SCALE_MAX)
    data["beard_offsets"]=offsets
    data["beard_scales"]=scales

static func select_beard(data: Dictionary,index:int) -> void:
    remember_current_beard(data)
    var selected:=clampi(index,0,BEARDS.size()-1)
    data["beard"]=selected
    data["beard_offset"]=data["beard_offsets"][selected]
    data["beard_scale"]=data["beard_scales"][selected]

## Head geometry presets own their trims. Gender profiles remain independent.
static func remember_current_head(data:Dictionary)->void:
    var index:int=clampi(int(data.get("head",0)),0,HEADS.size()-1)
    var offsets:Array=data.get("head_offsets",[])
    var rotations:Array=data.get("head_rotations",[])
    var scales:Array=data.get("head_scales",[])
    if offsets.size()!=HEADS.size():offsets=[Vector3.ZERO,Vector3.ZERO]
    if rotations.size()!=HEADS.size():rotations=[Vector3.ZERO,Vector3.ZERO]
    if scales.size()!=HEADS.size():scales=[1.0,1.0]
    var off:Variant=data.get("head_offset",Vector3.ZERO)
    var rot:Variant=data.get("head_rotation",Vector3.ZERO)
    offsets[index]=off if off is Vector3 else Vector3.ZERO
    rotations[index]=rot if rot is Vector3 else Vector3.ZERO
    scales[index]=clampf(float(data.get("head_scale",1.0)),HEAD_SCALE_MIN,HEAD_SCALE_MAX)
    data["head_offsets"]=offsets
    data["head_rotations"]=rotations
    data["head_scales"]=scales

static func select_head(data:Dictionary,index:int)->void:
    remember_current_head(data)
    var selected:int=clampi(index,0,HEADS.size()-1)
    data["head"]=selected
    data["head_offset"]=data["head_offsets"][selected]
    data["head_rotation"]=data["head_rotations"][selected]
    data["head_scale"]=data["head_scales"][selected]

static func select_skin(data:Dictionary,index:int) -> void:
    var selected:=clampi(index,0,7)
    data["skin_slot"]=selected
    if selected>=6:
        var custom:Array=data.get("custom_skin",DEFAULT_CUSTOM_SKIN.duplicate())
        data["skin_color"]=custom[selected-6]

static func update_custom_skin(data:Dictionary,index:int,color:Color) -> void:
    var custom:Array=data.get("custom_skin",DEFAULT_CUSTOM_SKIN.duplicate())
    if custom.size()!=2:custom=DEFAULT_CUSTOM_SKIN.duplicate()
    custom[clampi(index,0,1)]=color
    data["custom_skin"]=custom
    data["skin_slot"]=clampi(index+6,6,7)
    data["skin_color"]=color

## Like hair, the currently selected ear style owns its manual trim.
## Legacy singleton ear settings migrate only to the selected ear style.
static func remember_current_ears(data: Dictionary) -> void:
    var selected:=clampi(int(data.get("ears",0)),0,EARS.size()-1)
    var offsets:Array=data.get("ear_offsets",[])
    if offsets.size()!=EARS.size():
        offsets=[]
        for i in range(EARS.size()):offsets.append(Vector3.ZERO)
    var sizes:Array=data.get("ear_scales",[])
    if sizes.size()!=EARS.size():
        sizes=[]
        for i in range(EARS.size()):sizes.append(1.0)
    var spacings:Array=data.get("ear_spacings",[])
    if spacings.size()!=EARS.size():
        spacings=[]
        for i in range(EARS.size()):spacings.append(1.0)
    var offset:Variant=data.get("ear_offset",Vector3.ZERO)
    offsets[selected]=offset if offset is Vector3 else Vector3.ZERO
    sizes[selected]=clampf(float(data.get("ear_scale",1.0)),EAR_SCALE_MIN,EAR_SCALE_MAX)
    spacings[selected]=clampf(float(data.get("ear_spacing",1.0)),EAR_SPACING_MIN,EAR_SPACING_MAX)
    data["ear_offsets"]=offsets
    data["ear_scales"]=sizes
    data["ear_spacings"]=spacings
    var rotations:Array=data.get("ear_rotations",[])
    if rotations.size()!=EARS.size():
        rotations=[]
        for i in range(EARS.size()):rotations.append(Vector3.ZERO)
    var raw_rotation:Variant=data.get("ear_rotation",Vector3.ZERO)
    var rotation:Vector3=raw_rotation if raw_rotation is Vector3 else Vector3.ZERO
    for axis in range(3):rotation[axis]=clampf(rotation[axis],-EAR_ROTATION_LIMIT,EAR_ROTATION_LIMIT)
    rotations[selected]=rotation
    data["ear_rotations"]=rotations

static func select_ears(data: Dictionary,index: int) -> void:
    remember_current_ears(data)
    var selected:=clampi(index,0,EARS.size()-1)
    data["ears"]=selected
    data["ear_offset"]=data["ear_offsets"][selected]
    data["ear_scale"]=data["ear_scales"][selected]
    data["ear_spacing"]=data["ear_spacings"][selected]
    data["ear_rotation"]=data["ear_rotations"][selected]

static func head_fit_presets(data: Dictionary, asset: String) -> Dictionary:
    var all_presets: Variant = data.get("head_fit_presets", {})
    if not all_presets is Dictionary: return {}
    var fits: Variant = all_presets.get(asset, {})
    return fits if fits is Dictionary else {}

static func save_head_fit_preset(data: Dictionary, asset: String, preset_name: String) -> bool:
    var name := preset_name.strip_edges()
    if asset.is_empty() or name.is_empty() or name.length() > 48: return false
    var fits := head_fit_presets(data, asset)
    if not fits.has(name) and fits.size() >= 24: return false
    fits[name] = {
        "head_offset": data.get("head_offset", Vector3.ZERO),
        "head_rotation": data.get("head_rotation", Vector3.ZERO),
        "head_scale": data.get("head_scale", 1.0),
    }
    var all_presets: Variant = data.get("head_fit_presets", {})
    if not all_presets is Dictionary: all_presets = {}
    all_presets[asset] = fits
    data["head_fit_presets"] = all_presets
    return true

static func load_head_fit_preset(data: Dictionary, asset: String, preset_name: String) -> bool:
    var fit: Variant = head_fit_presets(data, asset).get(preset_name)
    if not fit is Dictionary: return false
    var offset: Variant = fit.get("head_offset")
    var rotation: Variant = fit.get("head_rotation")
    var scale: Variant = fit.get("head_scale")
    if not offset is Vector3 or not rotation is Vector3 or not (scale is float or scale is int): return false
    if not offset.is_finite() or not rotation.is_finite() or not is_finite(float(scale)): return false
    var offset_limit := Vector3.ONE * HEAD_OFFSET_LIMIT
    var rotation_limit := Vector3.ONE * HEAD_ROTATION_LIMIT
    data["head_offset"] = offset.clamp(-offset_limit, offset_limit)
    data["head_rotation"] = rotation.clamp(-rotation_limit, rotation_limit)
    data["head_scale"] = clampf(float(scale), HEAD_SCALE_MIN, HEAD_SCALE_MAX)
    return true

static func save(data: Dictionary) -> void:
    remember_current_hair(data)
    remember_current_beard(data)
    remember_current_ears(data)
    remember_current_head(data)
    remember_gender_profile(data)
    var cfg := ConfigFile.new()
    for key in ["hair","beard","hair_offset","beard_offset","ears","ear_offset"]:
        cfg.set_value("appearance",key,data.get(key,Vector3.ZERO if key.ends_with("offset") else 0))
    cfg.set_value("appearance","hair_scale",data.get("hair_scale",1.0))
    cfg.set_value("appearance","ear_mapping_version",EAR_MAPPING_VERSION)
    cfg.set_value("appearance","beard_scale",data.get("beard_scale",DEFAULT_BEARD_SCALE))
    for i in range(BEARDS.size()):
        cfg.set_value("appearance","beard_offset_%d" % i,data["beard_offsets"][i])
        cfg.set_value("appearance","beard_scale_%d" % i,data["beard_scales"][i])
    var custom:Array=data.get("custom_skin",DEFAULT_CUSTOM_SKIN.duplicate())
    if custom.size()!=2:custom=DEFAULT_CUSTOM_SKIN.duplicate()
    for i in range(2):cfg.set_value("appearance","custom_skin_%d" % i,custom[i])
    cfg.set_value("appearance","skin_slot",clampi(int(data.get("skin_slot",6)),0,7))
    cfg.set_value("appearance","gender",str(data.get("gender","Female")))
    cfg.set_value("appearance","gender_positions",data.get("gender_positions",{}))
    cfg.set_value("appearance","head_fit_presets",data.get("head_fit_presets",{}))
    cfg.set_value("appearance","head",clampi(int(data.get("head",0)),0,HEADS.size()-1))
    for i in range(HEADS.size()):
        cfg.set_value("appearance","head_offset_%d" % i,data["head_offsets"][i])
        cfg.set_value("appearance","head_rotation_%d" % i,data["head_rotations"][i])
        cfg.set_value("appearance","head_scale_%d" % i,data["head_scales"][i])
    cfg.set_value("appearance","hair_color",hair_color(data))
    cfg.set_value("appearance","ear_scale",clampf(float(data.get("ear_scale",1.0)),EAR_SCALE_MIN,EAR_SCALE_MAX))
    cfg.set_value("appearance","ear_spacing",clampf(float(data.get("ear_spacing",1.0)),EAR_SPACING_MIN,EAR_SPACING_MAX))
    cfg.set_value("appearance","skin_color",skin_color(data))
    cfg.set_value("appearance","eye_color",face_color(data,"eye_color",DEFAULT_EYE_COLOR))
    cfg.set_value("appearance","lip_color",face_color(data,"lip_color",DEFAULT_LIP_COLOR))
    cfg.set_value("appearance","skin_pattern",clampi(int(data.get("skin_pattern",0)),0,SKIN_PATTERN_NAMES.size()-1))
    var pattern_color:Variant=data.get("skin_pattern_color",Color("#2e241e"))
    cfg.set_value("appearance","skin_pattern_color",pattern_color if pattern_color is Color else Color("#2e241e"))
    for entry in [["skin_pattern_scale",3.0,0.25,15.0],["skin_pattern_coverage",0.45,0.0,1.0],["skin_pattern_softness",0.08,0.005,0.35],["skin_pattern_intensity",1.0,0.0,1.0],["skin_pattern_seed",0.0,0.0,999.0]]:
        cfg.set_value("appearance",str(entry[0]),clampf(float(data.get(entry[0],entry[1])),float(entry[2]),float(entry[3])))
    cfg.set_value("appearance","fur_enabled",bool(data.get("fur_enabled",false)))
    cfg.set_value("appearance","fur_color",fur_color(data))
    cfg.set_value("appearance","fur_tiling",clampf(float(data.get("fur_tiling",DEFAULT_FUR_TILING)),2.0,40.0))
    cfg.set_value("appearance","fur_depth",clampf(float(data.get("fur_depth",DEFAULT_FUR_DEPTH)),0.0,2.0))
    for pair in [["fur_under_length",0.005,0.015],["fur_under_density",0.65,1.0],["fur_guard_length",0.035,0.14],["fur_guard_density",0.50,1.0]]:
        cfg.set_value("appearance",pair[0],clampf(float(data.get(pair[0],pair[1])),0.0,pair[2]))
    cfg.set_value("appearance","ear_rotation",data.get("ear_rotation",Vector3.ZERO))
    for i in range(EARS.size()):
        cfg.set_value("appearance","ear_offset_%d" % i,data["ear_offsets"][i])
        cfg.set_value("appearance","ear_scale_%d" % i,data["ear_scales"][i])
        cfg.set_value("appearance","ear_spacing_%d" % i,data["ear_spacings"][i])
        cfg.set_value("appearance","ear_rotation_%d" % i,data["ear_rotations"][i])
    for i in range(HAIR.size()):
        cfg.set_value("appearance","hair_offset_%d" % i,data["hair_offsets"][i])
        cfg.set_value("appearance","hair_scale_%d" % i,data["hair_scales"][i])
    for key in ["height_scale","frame_scale","weight_scale"]:
        cfg.set_value("appearance",key,data.get(key,1.0))
    # No pre-existing character is assigned a race automatically.
    # Per-race snapshots preserve manually adjusted appearance when switching.
    cfg.set_value("appearance","race",str(data.get("race","")))
    cfg.set_value("appearance","subrace",str(data.get("subrace","")))
    cfg.set_value("appearance","head_family",str(data.get("head_family","")))
    cfg.set_value("appearance","race_saved_states",data.get("race_saved_states",{}))
    cfg.set_value("appearance","race_last_subrace",data.get("race_last_subrace",{}))
    cfg.save(SAVE)
static func skin_color(data: Dictionary) -> Color:
    var candidate:Variant=data.get("skin_color",DEFAULT_SKIN_COLOR)
    return candidate if candidate is Color else DEFAULT_SKIN_COLOR

static func face_color(data:Dictionary,key:String,fallback:Color)->Color:
    var value:Variant=data.get(key,fallback)
    return value if value is Color else fallback

static func body_scale(data: Dictionary) -> Vector3:
    var height:=clampf(float(data.get("height_scale",1.0)),BODY_HEIGHT_MIN,BODY_HEIGHT_MAX)
    return Vector3(height*clampf(float(data.get("frame_scale",1.0)),BODY_FRAME_MIN,BODY_FRAME_MAX),height,height*clampf(float(data.get("weight_scale",1.0)),BODY_WEIGHT_MIN,BODY_WEIGHT_MAX))
static func _skeleton(parent: Node) -> Skeleton3D:
    if parent is Skeleton3D:return parent
    for child in parent.get_children():
        var found:=_skeleton(child)
        if found!=null:return found
    return null
static func _head_bone(skeleton: Skeleton3D) -> int:
    for i in range(skeleton.get_bone_count()):
        var name:=skeleton.get_bone_name(i).to_lower()
        if name=="head" or name.ends_with(":head") or name.ends_with("_head"):return i
    if skeleton.get_bone_count()==93:return skeleton.find_bone("Bone_011")
    return -1
static func _quad_variant(character: Node3D) -> String:
    match character.scene_file_path:
        "res://assets/female_topology_quad.glb": return "female"
        "res://assets/male_topology_quad.glb": return "male"
    return ""

static func _body_mesh(character: Node3D) -> MeshInstance3D:
    var mesh_name := "output_unwrapped" if _quad_variant(character) == "" else "Mesh0"
    return character.find_child(mesh_name, true, false) as MeshInstance3D

static func clear(character: Node3D) -> void:
    var original_body:=_body_mesh(character)
    if original_body!=null and original_body.has_meta("foh_original_body_mesh"):
        original_body.mesh=original_body.get_meta("foh_original_body_mesh") as Mesh
    var existing:=character.find_child("ModularAppearance",true,false)
    if existing!=null:
        existing.get_parent().remove_child(existing)
        existing.queue_free()
## Mesh asset coordinates are centered at their own bounding boxes, not at
## the player's scalp. These measured source-AABB Y maxima (meters) give us
## a stable crown/jaw fit without changing a single vertex or skeleton bone.
const MESH_TOP := {
    "hair": [0.0,0.9471683,0.7889832,0.9483418],
    "beard": [0.0,0.9541904]
}
## The head bone on the supplied 66-joint model is below the scalp crown.
## Face-forward is +Z (verified by the original "headfront" bone).
const SCALP_TOP := 0.19
const BEARD_TOP := 0.03
const OFFSET_LIMIT := 0.25
## Some source hairstyles use an entirely different mesh orientation and shape.
## Keep each style's calibrated attachment independent from the user's XYZ trim.
const HAIR_FIT_POSITION := [
    Vector3.ZERO,
    Vector3(0.0,0.0,-0.055),
    Vector3(0.0,0.0,-0.090),
    Vector3(0.0,0.0,-0.095),
]
## Manual offsets are applied after these mesh-specific defaults.
## The supplied meshes and their original orientations remain unchanged.
static func base_position(kind: String,index: int,factor: float) -> Vector3:
    var target_y:float=SCALP_TOP if kind=="hair" else BEARD_TOP
    var forward:float=0.120 if kind=="beard" else 0.0
    if kind=="hair":
        var calibration:Vector3=HAIR_FIT_POSITION[index]
        return Vector3(calibration.x,target_y-float(MESH_TOP[kind][index])*factor+calibration.y,calibration.z)
    return Vector3(0,target_y-float(MESH_TOP[kind][index])*factor,forward)

static func mesh_factor(kind: String,index: int,data: Dictionary) -> float:
    var dims:Vector3=DIMENSIONS[kind][index]
    var width:float=0.27 if kind=="hair" else 0.18
    var factor:float=width/maxf(dims.x,0.01)
    if kind=="hair":factor*=clampf(float(data.get("hair_scale",1.0)),0.5,3.0)
    if kind=="beard":factor*=clampf(float(data.get("beard_scale",DEFAULT_BEARD_SCALE)),BEARD_SCALE_MIN,BEARD_SCALE_MAX)
    return factor

static func update_placement(character: Node3D,data: Dictionary) -> void:
    update_ear_placement(character,data)
    update_head_placement(character,data)
    var attach:=character.find_child("ModularAppearance",true,false) as BoneAttachment3D
    if attach==null:return
    for kind in ["hair","beard"]:
        var instance:=attach.get_node_or_null(kind.capitalize()) as Node3D
        if instance==null:continue
        var index:=clampi(int(data.get(kind,0)),0,FILES[kind].size()-1)
        if index==0:continue
        var factor:=mesh_factor(kind,index,data)
        var raw_offset:Variant=data.get(kind+"_offset",Vector3.ZERO)
        var user_offset:Vector3=raw_offset if raw_offset is Vector3 else Vector3.ZERO
        user_offset.x=clampf(user_offset.x,-OFFSET_LIMIT,OFFSET_LIMIT)
        user_offset.y=clampf(user_offset.y,-OFFSET_LIMIT,OFFSET_LIMIT)
        user_offset.z=clampf(user_offset.z,-OFFSET_LIMIT,OFFSET_LIMIT)
        instance.scale=Vector3.ONE*factor
        instance.position=base_position(kind,index,factor)+user_offset

## Unique runtime overrides keep the original imported materials, maps and
## texture resolution intact; never recolor or replace source textures.
static func _tint_hair_meshes(node: Node, color: Color) -> void:
    if node is MeshInstance3D:
        var mesh_node:=node as MeshInstance3D
        if mesh_node.mesh!=null:
            for i in range(mesh_node.mesh.get_surface_count()):
                var source:Material=mesh_node.mesh.surface_get_material(i)
                var override:Material=mesh_node.get_surface_override_material(i)
                if override==null:
                    if source!=null:
                        override=source.duplicate()
                    else:
                        override=StandardMaterial3D.new()
                    mesh_node.set_surface_override_material(i,override)
                if override is BaseMaterial3D:
                    (override as BaseMaterial3D).albedo_color=color
    for child in node.get_children():
        _tint_hair_meshes(child,color)

## Only the skin overlay adjusts textured skin. Reset its underlying material
## to white so clothing, brows and eye details remain in original PBR colors.
## Never use this for hair: its separate tint control must remain functional.
static func _neutralize_textured_skin(node:Node)->void:
    if node is MeshInstance3D:
        var surface_node:=node as MeshInstance3D
        if surface_node.mesh!=null:
            for surface in range(surface_node.mesh.get_surface_count()):
                var mat:=surface_node.get_surface_override_material(surface) as BaseMaterial3D
                if mat!=null and mat.albedo_texture!=null:mat.albedo_color=Color.WHITE
    for child in node.get_children():_neutralize_textured_skin(child)

static func update_hair_color(character: Node3D,data: Dictionary) -> void:
    var attach:=character.find_child("ModularAppearance",true,false) as BoneAttachment3D
    if attach==null:return
    var hair:=attach.get_node_or_null("Hair")
    if hair!=null:_tint_hair_meshes(hair,hair_color(data))
    var head:=attach.get_node_or_null("Head")
    if head!=null:
        var rig:=_skeleton(character)
        _update_race_head_face(head,data,rig!=null and rig.get_bone_count()==82)

## Ear geometry stays as a complete left/right pair. Attach the same pair to
## the verified original head bone as hair; no new bone or skeleton is created.
static func _ear_instance_mesh(node: Node) -> MeshInstance3D:
    if node is MeshInstance3D:return node as MeshInstance3D
    for child in node.get_children():
        var found:=_ear_instance_mesh(child)
        if found!=null:return found
    return null

static func _place_ears(ear_root: Node3D,data: Dictionary) -> void:
    var left:=ear_root.get_node_or_null("Left") as Node3D
    var right:=ear_root.get_node_or_null("Right") as Node3D
    if left==null or right==null:return
    var lm:=_ear_instance_mesh(left)
    var rm:=_ear_instance_mesh(right)
    if lm==null or rm==null or lm.mesh==null or rm.mesh==null:return
    var span:float=maxf(maxf(lm.get_aabb().end.x,rm.get_aabb().end.x)-minf(lm.get_aabb().position.x,rm.get_aabb().position.x),0.001)
    var factor:float=EAR_BASE_WIDTH/span*clampf(float(data.get("ear_scale",1.0)),EAR_SCALE_MIN,EAR_SCALE_MAX)
    var spacing:float=clampf(float(data.get("ear_spacing",1.0)),EAR_SPACING_MIN,EAR_SPACING_MAX)
    var offset:Vector3=data.get("ear_offset",Vector3.ZERO)
    offset.x=clampf(offset.x,-OFFSET_LIMIT,OFFSET_LIMIT)
    offset.y=clampf(offset.y,-OFFSET_LIMIT,OFFSET_LIMIT)
    offset.z=clampf(offset.z,-OFFSET_LIMIT,OFFSET_LIMIT)
    ear_root.scale=Vector3.ONE*factor
    ear_root.position=Vector3(0,EAR_HEAD_Y,EAR_HEAD_Z)+offset
    # Move each complete ear mesh rigidly outward/inward relative to its
    # original source coordinates. No source geometry, UV or PBR map changes.
    var half_span:float=span*0.5
    # Imported meshes have identity transforms and source-space coordinates.
    # Position the pivot at each ear's *inner* edge (head attachment area),
    # then counter-translate its mesh. With zero rotation this exactly
    # preserves previous placements; with rotation the root stays anchored
    # at the seam instead of orbiting the character's head center.
    var left_bounds:AABB=lm.get_aabb()
    var right_bounds:AABB=rm.get_aabb()
    var left_pivot:=Vector3(left_bounds.end.x,left_bounds.get_center().y,left_bounds.get_center().z)
    var right_pivot:=Vector3(right_bounds.position.x,right_bounds.get_center().y,right_bounds.get_center().z)
    lm.position=-left_pivot
    rm.position=-right_pivot
    left.position=left_pivot+Vector3(half_span*(1.0-spacing),0,0)
    right.position=right_pivot+Vector3(half_span*(spacing-1.0),0,0)
    # Source meshes, UVs, PBR maps and the supplied skeleton are untouched.
    var raw_rotation:Variant=data.get("ear_rotation",Vector3.ZERO)
    var rotation:Vector3=raw_rotation if raw_rotation is Vector3 else Vector3.ZERO
    for axis in range(3):rotation[axis]=clampf(rotation[axis],-EAR_ROTATION_LIMIT,EAR_ROTATION_LIMIT)
    left.rotation_degrees=rotation
    # Mirror yaw and roll so a symmetrical source pair folds inward/outward
    # together. Pitch remains the same on both sides.
    right.rotation_degrees=Vector3(rotation.x,-rotation.y,-rotation.z)

static func update_ear_placement(character: Node3D,data: Dictionary) -> void:
    var attach:=character.find_child("ModularAppearance",true,false) as BoneAttachment3D
    if attach==null:return
    var ear_root:=attach.get_node_or_null("Ears") as Node3D
    if ear_root!=null:_place_ears(ear_root,data)

static func update_head_placement(character:Node3D,data:Dictionary)->void:
    var attach:=character.find_child("ModularAppearance",true,false) as BoneAttachment3D
    if attach==null:return
    var head:=attach.get_node_or_null("Head") as Node3D
    if head==null:return
    var is_race:bool=bool(head.get_meta("foh_race_head",false))
    var i:int=clampi(int(data.get("head",0)),0,HEADS.size()-1)
    if not is_race and i==0:return
    var off:Vector3=data.get("head_offset",Vector3.ZERO)
    var rotation:Vector3=data.get("head_rotation",Vector3.ZERO)
    for axis in range(3):
        off[axis]=clampf(off[axis],-HEAD_OFFSET_LIMIT,HEAD_OFFSET_LIMIT)
        rotation[axis]=clampf(rotation[axis],-HEAD_ROTATION_LIMIT,HEAD_ROTATION_LIMIT)
    head.position=(head.get_meta("foh_head_fit_origin",Vector3.ZERO) as Vector3)+off if is_race else off
    head.basis=(head.get_meta("foh_head_fit_basis",Basis.IDENTITY) as Basis)*Basis.from_euler(rotation * PI / 180.0)
    var factor:float=float(head.get_meta("foh_head_fit_scale",1.0)) if is_race else HEAD_SOURCE_SCALES[i]
    head.scale=Vector3.ONE*(factor*clampf(float(data.get("head_scale",1.0)),HEAD_SCALE_MIN,HEAD_SCALE_MAX))

static func _head_meshes(character:Node3D)->Array[MeshInstance3D]:
    var result:Array[MeshInstance3D]=[]
    var attach:=character.find_child("ModularAppearance",true,false) as BoneAttachment3D
    if attach!=null:
        var head:=attach.get_node_or_null("Head")
        if head!=null:_collect_ear_meshes(head,result)
    return result

## Keep every original vertex, bone index and weight. Only remove rendered
## triangle indices above a neck plane in an in-memory optional mesh. This is
## NOT a new skeleton and never edits the source GLB or its textures.
const HEADLESS_FEMALE_RESOURCE := "res://assets/appearance/heads/female_body_without_head.res"

static func _headless_body_mesh(original:Mesh)->Mesh:
    if original==null or not ResourceLoader.exists(HEADLESS_FEMALE_RESOURCE):return null
    var key:int=original.get_instance_id()
    if _headless_mesh_cache.has(key):return _headless_mesh_cache[key]
    var prepared:=load(HEADLESS_FEMALE_RESOURCE) as Mesh
    if prepared==null or prepared.get_surface_count()!=original.get_surface_count():return null
    for i in range(original.get_surface_count()):
        var before:Array=original.surface_get_arrays(i)
        var after:Array=prepared.surface_get_arrays(i)
        var before_vertices:PackedVector3Array=before[Mesh.ARRAY_VERTEX]
        var after_vertices:PackedVector3Array=after[Mesh.ARRAY_VERTEX]
        if before_vertices!=after_vertices:return null
        var before_joints:PackedInt32Array=before[Mesh.ARRAY_BONES]
        var after_joints:PackedInt32Array=after[Mesh.ARRAY_BONES]
        if before_joints!=after_joints:return null
        var before_weights:PackedFloat32Array=before[Mesh.ARRAY_WEIGHTS]
        var after_weights:PackedFloat32Array=after[Mesh.ARRAY_WEIGHTS]
        if before_weights!=after_weights:return null
        var old_indices:PackedInt32Array=before[Mesh.ARRAY_INDEX]
        var new_indices:PackedInt32Array=after[Mesh.ARRAY_INDEX]
        if new_indices.is_empty() or new_indices.size()>=old_indices.size():return null
    _headless_mesh_cache[key]=prepared
    return prepared

static func _generate_headless_body_mesh_source(original:Mesh)->Mesh:
    if original==null:return null
    var key:int=original.get_instance_id()
    if _headless_mesh_cache.has(key):return _headless_mesh_cache[key]
    var trimmed:=ArrayMesh.new()
    for surface_idx in range(original.get_surface_count()):
        if original.surface_get_primitive_type(surface_idx)!=Mesh.PRIMITIVE_TRIANGLES:return null
        var arrays:Array=original.surface_get_arrays(surface_idx)
        var vertices:PackedVector3Array=arrays[Mesh.ARRAY_VERTEX]
        var indices:PackedInt32Array=arrays[Mesh.ARRAY_INDEX]
        if vertices.is_empty() or indices.is_empty() or indices.size()%3!=0:return null
        var kept:=PackedInt32Array()
        for t in range(0,indices.size(),3):
            var a:int=indices[t]
            var b:int=indices[t+1]
            var c:int=indices[t+2]
            if maxf(vertices[a].y,maxf(vertices[b].y,vertices[c].y))<HEAD_NECK_CUT_Y:
                kept.append_array(PackedInt32Array([a,b,c]))
        if kept.size()<=0 or kept.size()>=indices.size():return null
        arrays[Mesh.ARRAY_INDEX]=kept
        var flags:int=0
        var bones:PackedInt32Array=arrays[Mesh.ARRAY_BONES]
        if bones.size()==vertices.size()*8:flags=Mesh.ARRAY_FLAG_USE_8_BONE_WEIGHTS
        trimmed.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays,[],{},flags)
        trimmed.surface_set_material(surface_idx,original.surface_get_material(surface_idx))
    _headless_mesh_cache[key]=trimmed
    return trimmed

## Fit static, unskinned heads by attaching the complete original GLB rigidly
## to the existing head bone. Their mesh, UVs, maps, and skeleton are not modified.
static func _head_bounds_points(node:Node3D,parent:Transform3D,points:Array[Vector3])->void:
    var xf:Transform3D=parent*node.transform
    if node is MeshInstance3D:
        var mesh_node:=node as MeshInstance3D
        if mesh_node.mesh!=null:
            var bb:AABB=mesh_node.get_aabb()
            for corner in range(8):points.append(xf*bb.get_endpoint(corner))
    for child in node.get_children():
        if child is Node3D:_head_bounds_points(child,xf,points)

static func _race_head_fit(instance:Node3D,path:String)->Dictionary:
    if _race_head_fit_cache.has(path):return _race_head_fit_cache[path]
    var points:Array[Vector3]=[]
    _head_bounds_points(instance,Transform3D.IDENTITY,points)
    if points.is_empty():return {}
    var low:Vector3=points[0]
    var high:Vector3=points[0]
    for point in points:
        low=low.min(point)
        high=high.max(point)
    var size:Vector3=high-low
    if size.x<0.001 or size.y<0.001:return {}
    # Match the original 1.7m humanoid head envelope, not the authored 2m
    # standalone head mesh size. Leave the user's per-head fit controls active.
    var factor:float=minf(0.30/size.y,0.29/size.x)
    var fit:Dictionary={"scale":factor,"offset":Vector3(0,0.035,0)-(low+high)*0.5*factor}
    _race_head_fit_cache[path]=fit
    return fit

static func _quad_head_fit(instance: Node3D, body: MeshInstance3D, skeleton: Skeleton3D, bone: int, path: String) -> Dictionary:
    if _race_head_fit_cache.has(path): return _race_head_fit_cache[path]
    var points: Array[Vector3] = []
    _head_bounds_points(instance, Transform3D.IDENTITY, points)
    if points.is_empty() or not body.mesh.has_meta("neck_center"): return {}
    var bounds := AABB(points[0], Vector3.ZERO)
    for point in points: bounds = bounds.expand(point)
    if bounds.size.y < 0.001: return {}
    var seam: Vector3 = body.mesh.get_meta("neck_center")
    var overlap := 0.028
    var factor := (1.70 - seam.y + overlap) / bounds.size.y
    var rest := (skeleton.global_transform * skeleton.get_bone_global_rest(bone)).affine_inverse() * body.global_transform
    var head_bottom := Vector3(bounds.get_center().x, bounds.position.y, bounds.get_center().z)
    var meshes: Array[MeshInstance3D] = []
    _collect_ear_meshes(instance, meshes)
    var collar := AABB()
    var found := false
    for piece in meshes:
        var transform := Transform3D.IDENTITY
        var node: Node3D = piece
        while node != instance:
            transform = node.transform * transform
            node = node.get_parent() as Node3D
        for surface in piece.mesh.get_surface_count():
            var vertices: PackedVector3Array = piece.mesh.surface_get_arrays(surface)[Mesh.ARRAY_VERTEX]
            for vertex in vertices:
                var point := transform * vertex
                if point.y > bounds.position.y + bounds.size.y * 0.11: continue
                collar = collar.expand(point) if found else AABB(point, Vector3.ZERO)
                found = true
    if found:
        head_bottom.x = collar.get_center().x
        head_bottom.z = collar.get_center().z
    var fit := {"scale": factor, "offset": rest * (seam - Vector3(0.0, overlap, 0.0) - head_bottom * factor),
        "basis": rest.basis.orthonormalized()}
    _race_head_fit_cache[path] = fit
    return fit

static func _sync_head(character:Node3D,attachment:BoneAttachment3D,skeleton:Skeleton3D,bone:int,data:Dictionary)->void:
    var body:=_body_mesh(character)
    var quad := _quad_variant(character)
    var race_path:String=RACE_HEADS.asset_for(data) if quad == "" else RACE_HEADS.textured_asset_for(data)
    var legacy_index:int=clampi(int(data.get("head",0)),0,HEADS.size()-1)
    var path:String=race_path if race_path!="" else HEAD_FILES[legacy_index]
    var is_race:bool=race_path!=""
    var expected_bone:bool=skeleton.get_bone_name(bone)=="mixamorig_Head"
    var supported_rig:bool=skeleton.get_bone_count() in [66,82] or (quad != "" and skeleton.get_bone_count() == 28)
    var valid:bool=path!="" and expected_bone and supported_rig and ResourceLoader.exists(path)
    if not is_race:
        valid=valid and str(data.get("gender","Female"))=="Female" and skeleton.get_bone_count()==66
    if body==null:valid=false
    if body!=null:
        if not body.has_meta("foh_original_body_mesh"):
            body.set_meta("foh_original_body_mesh",body.mesh)
        var original:Mesh=body.get_meta("foh_original_body_mesh") as Mesh
        if valid:
            var replacement: Mesh
            if quad != "":
                var prepared_path := "res://assets/appearance/heads/%s_quad_headless.res" % quad
                replacement = load(prepared_path) as Mesh if ResourceLoader.exists(prepared_path) else null
            else:
                replacement = _headless_body_mesh(original) if skeleton.get_bone_count() == 66 else _generate_headless_body_mesh_source(original)
            if replacement==null:
                push_error("Race head import stopped: matching headless body unavailable for "+path)
                valid=false
            else:
                body.mesh=replacement
        if not valid:body.mesh=original
    var old_head:=attachment.get_node_or_null("Head") as Node3D
    if not valid:
        if old_head!=null:
            attachment.remove_child(old_head)
            old_head.queue_free()
        if is_race and path!="" and not supported_rig:
            push_error("Race head rejected for unsupported skeleton bone count: "+str(skeleton.get_bone_count()))
        return
    if old_head==null or str(old_head.get_meta("appearance_asset_path",""))!=path:
        if old_head!=null:
            attachment.remove_child(old_head)
            old_head.queue_free()
        var scene:=load(path) as PackedScene
        if scene==null:return
        var instance:=scene.instantiate() as Node3D
        if instance==null:return
        instance.name="Head"
        instance.set_meta("appearance_asset_path",path)
        instance.set_meta("foh_race_head",is_race)
        if is_race:
            var fit:Dictionary={}
            if path==RACE_HEADS.EXISTING_FEMALE_GOBLIN:
                fit={"scale":HEAD_SOURCE_SCALES[1],"offset":Vector3.ZERO}
            elif quad != "":
                fit = _quad_head_fit(instance, body, skeleton, bone, path)
                instance.set_meta("foh_head_fit_basis", fit.get("basis", Basis.IDENTITY))
            else:
                fit=_race_head_fit(instance,path)
            if fit.is_empty():
                push_error("Race head has invalid geometry: "+path)
                instance.free()
                body.mesh=body.get_meta("foh_original_body_mesh") as Mesh
                return
            instance.set_meta("foh_head_fit_scale",float(fit.scale))
            instance.set_meta("foh_head_fit_origin",fit.offset)
        attachment.add_child(instance)
        if path==RACE_HEADS.EXISTING_FEMALE_GOBLIN:
            # Preserve the verified original female Goblin material and UV map.
            var color_texture:=load(HEAD_MATCHED_ALBEDO) as Texture2D
            if color_texture!=null:
                var meshes:Array[MeshInstance3D]=[]
                _collect_ear_meshes(instance,meshes)
                for head_mesh in meshes:
                    for surface_idx in range(head_mesh.mesh.get_surface_count()):
                        var original_mat:=head_mesh.mesh.surface_get_material(surface_idx) as BaseMaterial3D
                        if original_mat==null:continue
                        var unique_mat:=original_mat.duplicate() as BaseMaterial3D
                        unique_mat.albedo_texture=color_texture
                        head_mesh.set_surface_override_material(surface_idx,unique_mat)
    update_head_placement(character,data)

static func fur_color(data: Dictionary) -> Color:
    var candidate:Variant=data.get("fur_color",DEFAULT_FUR_COLOR)
    return candidate if candidate is Color else DEFAULT_FUR_COLOR

## The original PBR material remains untouched: pattern color uses a transparent
## extra pass over the original skinned body and retains source skin albedo/normal.
## No extra bones, per-variant meshes, or resampled texture files are required.
static func _collect_ear_meshes(node:Node,result:Array[MeshInstance3D])->void:
    if node is MeshInstance3D:result.append(node as MeshInstance3D)
    for child in node.get_children():
        if not String(child.name).begins_with("FurShellLayers"):
            _collect_ear_meshes(child,result)

static func _ear_meshes(character:Node3D)->Array[MeshInstance3D]:
    var result:Array[MeshInstance3D]=[]
    var attach:=character.find_child("ModularAppearance",true,false) as BoneAttachment3D
    if attach==null:return result
    var ears:=attach.get_node_or_null("Ears")
    if ears!=null:_collect_ear_meshes(ears,result)
    return result

static func _pattern_on_mesh(mesh:MeshInstance3D,data:Dictionary,is_ear:bool,skin_reference:Color=HEAD_FEMALE_BODY_BASE,olive_head:bool=false,recolor_skin:bool=false)->void:
    if mesh==null or mesh.mesh==null:return
    var kind:int=clampi(int(data.get("skin_pattern",0)),0,SKIN_PATTERN_NAMES.size()-1)
    for i in range(mesh.mesh.get_surface_count()):
        var material:=mesh.get_surface_override_material(i) as BaseMaterial3D
        if material==null:continue
        var top:=material.next_pass as ShaderMaterial
        var has_pattern:=top!=null and bool(top.get_meta("foh_skin_pattern",false))
        # Keep a single reusable skin pass even when markings are disabled.
        # This pass maps the original peach skin atlas to the selected color,
        # while masking clothing, lips and eyes; original PBR maps stay intact.
        if material.albedo_texture==null or (kind==0 and not recolor_skin):
            if has_pattern:material.next_pass=top.next_pass
            continue
        if not has_pattern:
            if material.next_pass!=null and not (top!=null and bool(top.get_meta("foh_fur_overlay",false))):
                continue
            var overlay:=ShaderMaterial.new()
            overlay.shader=SKIN_PATTERN_SHADER
            overlay.set_meta("foh_skin_pattern",true)
            overlay.next_pass=material.next_pass
            material.next_pass=overlay
            top=overlay
        top.set_shader_parameter("skin_texture",material.albedo_texture)
        top.set_shader_parameter("skin_tint",skin_color(data))
        top.set_shader_parameter("skin_reference",skin_reference)
        top.set_shader_parameter("olive_head",olive_head)
        top.set_shader_parameter("recolor_skin",recolor_skin)
        top.set_shader_parameter("source_normal",material.normal_texture)
        top.set_shader_parameter("use_source_normal",material.normal_enabled and material.normal_texture!=null)
        top.set_shader_parameter("pattern_type",kind)
        top.set_shader_parameter("ear_surface",is_ear)
        top.set_shader_parameter("pattern_color",data.get("skin_pattern_color",Color("#2e241e")))
        top.set_shader_parameter("pattern_scale",clampf(float(data.get("skin_pattern_scale",3.0)),0.25,15.0))
        top.set_shader_parameter("pattern_coverage",clampf(float(data.get("skin_pattern_coverage",0.45)),0.0,1.0))
        top.set_shader_parameter("pattern_softness",clampf(float(data.get("skin_pattern_softness",0.08)),0.005,0.35))
        top.set_shader_parameter("pattern_intensity",clampf(float(data.get("skin_pattern_intensity",1.0)),0.0,1.0))
        top.set_shader_parameter("pattern_seed",clampf(float(data.get("skin_pattern_seed",0.0)),0.0,999.0))

static func update_skin_pattern(character: Node3D,data: Dictionary) -> void:
    var quad:String=_quad_variant(character)
    var head_root:=character.find_child("Head",true,false) as Node3D
    var asset_path:String=str(head_root.get_meta("appearance_asset_path","")) if head_root!=null else ""
    var olive_head:bool=asset_path.ends_with("_goblin.glb") and asset_path.contains("/textured/")
    # Every textured quad body needs calibrated recoloring, not only Goblins.
    # The separate overlay preserves original clothing, makeup and PBR maps.
    var recolor_textured:bool=quad!=""
    var body:=_body_mesh(character)
    if body!=null:
        _pattern_on_mesh(body,data,false,QUAD_MALE_SKIN_REFERENCE if quad=="male" else QUAD_FEMALE_SKIN_REFERENCE if quad=="female" else HEAD_FEMALE_BODY_BASE,false,recolor_textured)
    # Ears have independent supplied geometry/PBR UV atlases. Pattern fields
    # use each ear's fixed UVs; they cannot slide while the head bone animates.
    for ear in _ear_meshes(character):
        _pattern_on_mesh(ear,data,true)
    for head in _head_meshes(character):
        _pattern_on_mesh(head,data,false,QUAD_GOBLIN_SKIN_REFERENCE if olive_head else HEAD_MALE_BODY_BASE if quad=="male" else HEAD_FEMALE_BODY_BASE,olive_head,recolor_textured)

## A second transparent draw pass blends the original textured 2048px fur tile
## onto the user's existing original full-PBR body mesh. No skeleton/UV/material
## image is replaced. The mask uses the provided base skin atlas pigmentation
## so its black/background and eye-white regions do not receive fur.
static func update_fur(character: Node3D,data: Dictionary) -> void:
    var main_mesh:=_body_mesh(character)
    if main_mesh==null or main_mesh.mesh==null:return
    var enabled:bool=bool(data.get("fur_enabled",false))
    var detail:Texture2D=load(FUR_MAP) as Texture2D if enabled else null
    var fur_normal:Texture2D=load(FUR_NORMAL_MAP) as Texture2D if enabled else null
    for i in range(main_mesh.mesh.get_surface_count()):
        var material:=main_mesh.get_surface_override_material(i) as BaseMaterial3D
        if material==null:continue
        var top:=material.next_pass as ShaderMaterial
        var owner:Material=top if top!=null and bool(top.get_meta("foh_skin_pattern",false)) else material
        var previous:=owner.next_pass as ShaderMaterial
        if not enabled or detail==null:
            if previous!=null and bool(previous.get_meta("foh_fur_overlay",false)):
                owner.next_pass=null
            FUR_SHELLS.clear(main_mesh)
            continue
        if previous==null or not bool(previous.get_meta("foh_fur_overlay",false)):
            # Never overwrite an unrelated authored next_pass material.
            if owner.next_pass!=null:continue
            previous=ShaderMaterial.new()
            previous.shader=FUR_SHADER
            previous.set_meta("foh_fur_overlay",true)
            owner.next_pass=previous
        previous.set_shader_parameter("fur_texture",detail)
        if fur_normal!=null:previous.set_shader_parameter("fur_normal_texture",fur_normal)
        previous.set_shader_parameter("fur_depth",clampf(float(data.get("fur_depth",DEFAULT_FUR_DEPTH)),0.0,2.0))
        previous.set_shader_parameter("skin_texture",material.albedo_texture)
        previous.set_shader_parameter("fur_color",fur_color(data))
        previous.set_shader_parameter("fur_tiling",clampf(float(data.get("fur_tiling",DEFAULT_FUR_TILING)),2.0,40.0))
        if i==0:FUR_SHELLS.configure(main_mesh,material,data)
    # Fur is a real surface overlay + rigid shell geometry on both ear meshes.
    # The front-facing inner ear has 20% of the outer ear fur coverage.
    _update_ear_fur(character,data,detail,fur_normal)
    _update_head_fur(character,data,detail,fur_normal)

static func _update_ear_fur(character:Node3D,data:Dictionary,detail:Texture2D,fur_normal:Texture2D)->void:
    var enabled:bool=bool(data.get("fur_enabled",false))
    for ear in _ear_meshes(character):
        for i in range(ear.mesh.get_surface_count()):
            var material:=ear.get_surface_override_material(i) as BaseMaterial3D
            if material==null or material.albedo_texture==null:continue
            var top:=material.next_pass as ShaderMaterial
            var owner:Material=top if top!=null and bool(top.get_meta("foh_skin_pattern",false)) else material
            var previous:=owner.next_pass as ShaderMaterial
            if not enabled or detail==null:
                if previous!=null and bool(previous.get_meta("foh_fur_overlay",false)):
                    owner.next_pass=null
                FUR_SHELLS.clear(ear)
                continue
            if previous==null or not bool(previous.get_meta("foh_fur_overlay",false)):
                if owner.next_pass!=null:continue
                previous=ShaderMaterial.new()
                previous.shader=FUR_SHADER
                previous.set_meta("foh_fur_overlay",true)
                owner.next_pass=previous
            previous.set_shader_parameter("fur_texture",detail)
            if fur_normal!=null:previous.set_shader_parameter("fur_normal_texture",fur_normal)
            previous.set_shader_parameter("fur_depth",clampf(float(data.get("fur_depth",DEFAULT_FUR_DEPTH)),0.0,2.0))
            previous.set_shader_parameter("skin_texture",material.albedo_texture)
            previous.set_shader_parameter("fur_color",fur_color(data))
            previous.set_shader_parameter("fur_tiling",clampf(float(data.get("fur_tiling",DEFAULT_FUR_TILING)),2.0,40.0))
            previous.set_shader_parameter("ear_surface",true)
            previous.set_shader_parameter("inner_ear_fur_multiplier",0.2)
            if i==0:
                var ear_config:Dictionary=data.duplicate()
                ear_config["_is_ear"]=true
                FUR_SHELLS.configure(ear,material,ear_config)

static func _update_head_fur(character:Node3D,data:Dictionary,detail:Texture2D,fur_normal:Texture2D)->void:
    var enabled:bool=bool(data.get("fur_enabled",false))
    for head in _head_meshes(character):
        for i in range(head.mesh.get_surface_count()):
            var material:=head.get_surface_override_material(i) as BaseMaterial3D
            # The supplied race heads are mostly untextured; unlike body/ears,
            # head fur must be allowed without an albedo texture. Eyes and lips
            # use the same local-space exclusion as the facial pigment shader.
            if material==null:continue
            var top:=material.next_pass as ShaderMaterial
            var owner:Material=top if top!=null and (bool(top.get_meta("foh_skin_pattern",false)) or bool(top.get_meta("foh_race_facial_pigment",false))) else material
            var previous:=owner.next_pass as ShaderMaterial
            if not enabled or detail==null:
                if previous!=null and bool(previous.get_meta("foh_fur_overlay",false)):owner.next_pass=null
                FUR_SHELLS.clear(head)
                continue
            if previous==null or not bool(previous.get_meta("foh_fur_overlay",false)):
                if owner.next_pass!=null:continue
                previous=ShaderMaterial.new()
                previous.shader=FUR_SHADER
                previous.set_meta("foh_fur_overlay",true)
                owner.next_pass=previous
            previous.set_shader_parameter("fur_texture",detail)
            if fur_normal!=null:previous.set_shader_parameter("fur_normal_texture",fur_normal)
            previous.set_shader_parameter("fur_depth",clampf(float(data.get("fur_depth",DEFAULT_FUR_DEPTH)),0.0,2.0))
            previous.set_shader_parameter("skin_texture",material.albedo_texture)
            previous.set_shader_parameter("fur_color",fur_color(data))
            previous.set_shader_parameter("fur_tiling",clampf(float(data.get("fur_tiling",DEFAULT_FUR_TILING)),2.0,40.0))
            previous.set_shader_parameter("head_surface",true)
            var head_root:=head.get_parent()
            while head_root!=null and not head_root.has_meta("appearance_asset_path"):
                head_root=head_root.get_parent()
            var head_asset:String=str(head_root.get_meta("appearance_asset_path","")) if head_root!=null else ""
            var vertical:float=1.0 if head_asset == RACE_HEADS.ASSET_FOLDER + "female_gith.glb" else 0.0
            previous.set_shader_parameter("gith_vertical_axis",vertical)
            if i==0:
                var head_config:Dictionary=data.duplicate()
                head_config["_is_head"]=true
                head_config["_gith_vertical_axis"]=vertical
                FUR_SHELLS.configure(head,material,head_config)

# Match untextured race-head albedo to actual torso-back skin, not white.
# A separate transparent detail pass paints eyes and lips in head-local space,
# allowing player-picked color changes without altering any supplied GLB/UV.
static func _update_race_head_face(head:Node,data:Dictionary,male:bool)->void:
    var base:Color=HEAD_MALE_BODY_BASE if male else HEAD_FEMALE_BODY_BASE
    var tint:Color=skin_color(data)
    var matched:=Color(base.r*tint.r,base.g*tint.g,base.b*tint.b,tint.a)
    var meshes:Array[MeshInstance3D]=[]
    _collect_ear_meshes(head,meshes)
    for head_mesh in meshes:
        if head_mesh.mesh==null:continue
        for surface_idx in range(head_mesh.mesh.get_surface_count()):
            var material:=head_mesh.get_surface_override_material(surface_idx) as BaseMaterial3D
            # The original textured Goblin face retains its authored eyes/lips
            # and 2048px matched albedo, normals and metallic/roughness maps.
            if material==null or material.albedo_texture!=null:continue
            material.albedo_color=matched
            var overlay:=material.next_pass as ShaderMaterial
            if overlay==null or overlay.shader!=FACIAL_COLORS_SHADER:
                overlay=ShaderMaterial.new()
                overlay.shader=FACIAL_COLORS_SHADER
                overlay.set_meta("foh_race_facial_pigment",true)
                material.next_pass=overlay
            overlay.set_shader_parameter("iris_tint",face_color(data,"eye_color",DEFAULT_EYE_COLOR))
            overlay.set_shader_parameter("lip_tint",face_color(data,"lip_color",DEFAULT_LIP_COLOR))
            var style:int=clampi(int(data.get("hair",0)),0,HAIR_SCALP_BASE.size()-1)
            var source_color:Color=HAIR_SCALP_BASE[style]
            var hair_pick:Color=hair_color(data)
            overlay.set_shader_parameter("hair_present",1.0 if style>0 else 0.0)
            overlay.set_shader_parameter("hair_tint",Color(source_color.r*hair_pick.r,source_color.g*hair_pick.g,source_color.b*hair_pick.b,1.0))
            overlay.set_shader_parameter("hairline_height",0.38)
            overlay.set_shader_parameter("gith_vertical_axis",1.0 if str(head.get_meta("appearance_asset_path","")).ends_with("female_gith.glb") else 0.0)

static func _calibrate_skin_tint(target:Color,source_reference:Color)->Color:
    # Preserve all existing PBR texture pixels; normalize differing baked skin
    # palettes through per-instance material multipliers instead of re-baking.
    return Color(target.r/maxf(source_reference.r,0.01),
        target.g/maxf(source_reference.g,0.01),
        target.b/maxf(source_reference.b,0.01),target.a)

static func update_skin_color(character: Node3D,data: Dictionary) -> void:
    var tint:Color=skin_color(data)
    var attach:=character.find_child("ModularAppearance",true,false) as BoneAttachment3D
    var head:Node3D=attach.get_node_or_null("Head") as Node3D if attach!=null else null
    var path:String=str(head.get_meta("appearance_asset_path","")) if head!=null else ""
    var quad:String=_quad_variant(character)
    # Textured body/face recoloring is handled by a masked UV pass, while
    # the original PBR maps and non-skin pixels keep their authored colors.
    var recolor_textured:bool=quad!=""
    var body_tint:Color=Color.WHITE if recolor_textured else tint
    var head_tint:Color=Color.WHITE if recolor_textured and path.contains("/textured/") else tint
    var index:=clampi(int(data.get("ears",0)),0,EARS.size()-1)
    var balance:Color=EAR_SKIN_BALANCE[index]
    # Separate ear surfaces still use their authored UVs and need the chosen
    # palette color even when the quad body is white beneath its skin overlay.
    var matched:=Color(tint.r*balance.r,tint.g*balance.g,tint.b*balance.b,tint.a)
    if attach!=null:
        var ear:=attach.get_node_or_null("Ears")
        if ear!=null:_tint_hair_meshes(ear,matched)
        if head!=null:
            _tint_hair_meshes(head,head_tint)
            if recolor_textured:_neutralize_textured_skin(head)
    # Only shade the user's body skin meshes. Imported source texture, normal,
    # metallic and roughness maps remain intact via cloned surface overrides.
    var main_mesh:=_body_mesh(character)
    if main_mesh!=null:
        _tint_hair_meshes(main_mesh,body_tint)
        if recolor_textured:_neutralize_textured_skin(main_mesh)
    update_skin_pattern(character,data)
    if attach!=null:
        var selected_head:=attach.get_node_or_null("Head")
        if selected_head!=null:
            var rig:=_skeleton(character)
            _update_race_head_face(selected_head,data,rig!=null and rig.get_bone_count()==82)
    # The face pigment pass must be installed before fur. Otherwise the head
    # fur pass is skipped or replaced on textureless race-head materials.
    update_fur(character,data)

static func apply(character: Node3D,data: Dictionary={}) -> void:
    if data.is_empty():data=settings()
    RACE_HEADS.enforce(data)
    var skeleton:=_skeleton(character)
    if skeleton==null:return
    var bone:=_head_bone(skeleton)
    if bone<0:return
    var attachment:=character.find_child("ModularAppearance",true,false) as BoneAttachment3D
    if attachment==null or attachment.get_parent()!=skeleton or attachment.bone_idx!=bone:
        clear(character)
        attachment=BoneAttachment3D.new()
        attachment.name="ModularAppearance"
        skeleton.add_child(attachment)
        attachment.bone_idx=bone
    _sync_head(character,attachment,skeleton,bone,data)
    for kind in ["hair","beard"]:
        var index:=clampi(int(data.get(kind,0)),0,FILES[kind].size()-1)
        var path:String=FILES[kind][index]
        var name:String=kind.capitalize()
        var existing:=attachment.get_node_or_null(name) as Node3D
        if index==0 or not ResourceLoader.exists(path):
            if existing!=null:
                attachment.remove_child(existing)
                existing.queue_free()
            continue
        if existing!=null and str(existing.get_meta("appearance_asset_path",""))==path:
            continue
        if existing!=null:
            attachment.remove_child(existing)
            existing.queue_free()
        var instance:Node3D=(load(path) as PackedScene).instantiate()
        instance.name=name
        instance.set_meta("appearance_asset_path",path)
        attachment.add_child(instance)
    var ear_index:=clampi(int(data.get("ears",0)),0,EARS.size()-1)
    if attachment.get_node_or_null("Head")!=null:ear_index=0
    var ear_path:String=EAR_COLLECTION
    var old_ears:=attachment.get_node_or_null("Ears") as Node3D
    if ear_index==0 or not ResourceLoader.exists(ear_path):
        if old_ears!=null:
            attachment.remove_child(old_ears)
            old_ears.queue_free()
    elif old_ears==null or int(old_ears.get_meta("ear_style_index",-1))!=ear_index:
        if old_ears!=null:
            attachment.remove_child(old_ears)
            old_ears.queue_free()
        var library:Node3D=(load(ear_path) as PackedScene).instantiate()
        var ears:=Node3D.new()
        ears.name="Ears"
        ears.set_meta("ear_style_index",ear_index)
        for side in ["Left","Right"]:
            var node_name:String="Ears_%s_%s" % [EAR_MESH_NAMES[ear_index],side]
            var source:=library.find_child(node_name,true,false) as MeshInstance3D
            if source==null:continue
            var pair:=Node3D.new()
            pair.name=side
            var mesh_instance:=MeshInstance3D.new()
            mesh_instance.name="Mesh"
            mesh_instance.mesh=source.mesh
            mesh_instance.transform=source.transform
            mesh_instance.material_override=source.material_override
            pair.add_child(mesh_instance)
            ears.add_child(pair)
        library.free()
        attachment.add_child(ears)
    update_ear_placement(character,data)
    update_placement(character,data)
    update_hair_color(character,data)
    update_skin_color(character,data)
