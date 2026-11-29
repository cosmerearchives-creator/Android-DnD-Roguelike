from pathlib import Path
p=Path(r"G:\ChatGPT Projects\Forests of Hell\ForestsOfHellSource\godot\character_appearance.gd")
s=p.read_text(encoding="utf-8")
def rep(a,b):
 global s
 assert s.count(a)==1,(s.count(a),a[:80])
 s=s.replace(a,b)
# Retain UI labels; fix the actual imported mesh mapping (v211 extraction naming was reversed).
rep('const EAR_MESH_NAMES := ["", "Human", "StandardPoint", "Elven", "Goblinoid", "Aquatic", "Bovine"]',
    'const EAR_MESH_NAMES := ["", "Aquatic", "StandardPoint", "Elven", "Goblinoid", "Human", "Bovine"]')
rep('''    "", "res://assets/appearance/ears/ears_human_side_thumbnail.png",''',
    '''    "", "res://assets/appearance/ears/ears_aquatic_side_thumbnail.png",''')
rep('''    "res://assets/appearance/ears/ears_goblinoid_side_thumbnail.png",
    "res://assets/appearance/ears/ears_aquatic_side_thumbnail.png",''',
    '''    "res://assets/appearance/ears/ears_goblinoid_side_thumbnail.png",
    "res://assets/appearance/ears/ears_human_side_thumbnail.png",''')
rep('''    Color(1.24,1.24,1.15),
    Color(1.02,1.17,1.21),''',
    '''    Color(1.28,1.24,1.18),
    Color(1.02,1.17,1.21),''')
rep('''    Color(1.03,1.22,1.27),
    Color(1.28,1.24,1.18),''',
    '''    Color(1.03,1.22,1.27),
    Color(1.24,1.24,1.15),''')
rep('const DEFAULT_HAIR_COLOR := Color("#ffffff")','''const DEFAULT_HAIR_COLOR := Color("#ffffff")
const DEFAULT_BEARD_SCALE := 1.0
const BEARD_SCALE_MIN := 0.5
const BEARD_SCALE_MAX := 3.0
const EAR_MAPPING_VERSION := 2
const PRESET_SKIN_COLORS := [
    Color("#cba589"),Color("#d7b29b"),Color("#ab806b"),
    Color("#845c4b"),Color("#b7a18a"),Color("#e2cbb5")
]
const DEFAULT_CUSTOM_SKIN := [Color.WHITE,Color("#c4a185")]''')
rep('''    var selected_ears:=clampi(int(cfg.get_value("appearance","ears",0)),0,EARS.size()-1)''','''    var selected_ears:=clampi(int(cfg.get_value("appearance","ears",0)),0,EARS.size()-1)
    var old_mapping:=int(cfg.get_value("appearance","ear_mapping_version",1))
    # Legacy Human was actually the Aquatic mesh and vice versa.
    # Migrate indices + complete fitting profiles, not just display labels.
    if old_mapping<EAR_MAPPING_VERSION:
        if selected_ears==1:selected_ears=5
        elif selected_ears==5:selected_ears=1''')
rep('''    return {"hair":selected,
        "beard":clampi(int(cfg.get_value("appearance","beard",0)),0,BEARDS.size()-1),''','''    if old_mapping<EAR_MAPPING_VERSION:
        for values in [ear_offsets,ear_sizes,ear_spacings,ear_rotations]:
            var original:Variant=values[1]
            values[1]=values[5]
            values[5]=original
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
    return {"hair":selected,
        "beard":selected_beard,
        "beard_scale":beard_scales[selected_beard],
        "beard_scales":beard_scales,
        "beard_offset":beard_offsets[selected_beard],
        "beard_offsets":beard_offsets,
        "skin_slot":clampi(int(cfg.get_value("appearance","skin_slot",6)),0,7),
        "custom_skin":custom_skin,
        "ear_mapping_version":EAR_MAPPING_VERSION,''')
rep('''        "beard_offset":_read_offset(cfg,"beard_offset"),
        "ears":selected_ears,''','''        "ears":selected_ears,''')
# ensure return dict legacy trailing slots etc fine
anchor='''## Like hair, the currently selected ear style owns its manual trim.'''
new='''## Each beard saves independent XYZ fitting and uniform scale.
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

'''
assert s.count(anchor)==1
s=s.replace(anchor,new+anchor)
rep('''    remember_current_hair(data)
    remember_current_ears(data)''','''    remember_current_hair(data)
    remember_current_beard(data)
    remember_current_ears(data)''')
rep('''    cfg.set_value("appearance","hair_scale",data.get("hair_scale",1.0))''','''    cfg.set_value("appearance","hair_scale",data.get("hair_scale",1.0))
    cfg.set_value("appearance","ear_mapping_version",EAR_MAPPING_VERSION)
    cfg.set_value("appearance","beard_scale",data.get("beard_scale",DEFAULT_BEARD_SCALE))
    for i in range(BEARDS.size()):
        cfg.set_value("appearance","beard_offset_%d" % i,data["beard_offsets"][i])
        cfg.set_value("appearance","beard_scale_%d" % i,data["beard_scales"][i])
    var custom:Array=data.get("custom_skin",DEFAULT_CUSTOM_SKIN.duplicate())
    if custom.size()!=2:custom=DEFAULT_CUSTOM_SKIN.duplicate()
    for i in range(2):cfg.set_value("appearance","custom_skin_%d" % i,custom[i])
    cfg.set_value("appearance","skin_slot",clampi(int(data.get("skin_slot",6)),0,7))''')
rep('''    if kind=="hair":factor*=clampf(float(data.get("hair_scale",1.0)),0.5,3.0)
    return factor''','''    if kind=="hair":factor*=clampf(float(data.get("hair_scale",1.0)),0.5,3.0)
    if kind=="beard":factor*=clampf(float(data.get("beard_scale",DEFAULT_BEARD_SCALE)),BEARD_SCALE_MIN,BEARD_SCALE_MAX)
    return factor''')
p.write_text(s,encoding="utf-8")
print("APPEARANCE_MIGRATION_AND_BEARD_SCALE_PATCH_OK")
