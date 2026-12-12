extends RefCounted
## Six hub characters, each with independent hero and combat snapshots.
## No generated character permanently replaces the player's customized defaults.
const SAVE:String="user://hub_party_roster.cfg"
const PROFILE=preload("res://character_profile.gd")
const RACES=preload("res://racial_rules.gd")
const ABILITIES=["STR","DEX","CON","INT","WIS","CHA"]
const ENTRIES=[
    {"id":"unknown_tiefling","name":"Unknown Tiefling","race":"Tiefling","subrace":"Asmodeus Tiefling","class":"Cleric","subclass":"Light Domain","background":"Acolyte","scores":[10,14,13,8,15,12],"skills":["Medicine","Religion"],"position":Vector3(-5,0,-5),"asset":"res://assets/tiefling_cleric/tiefling_cleric_playable.scn"},
    {"id":"unknown_aasimar","name":"Unknown Aasimar","race":"Aasimar","subrace":"Fallen Aasimar","class":"Paladin","background":"Unselected","scores":[15,10,13,8,12,14],"skills":["Athletics","Intimidation"],"position":Vector3(0,0,-8),"asset":"res://assets/aasimar_paladin/aasimar_paladin_playable.scn"},
    {"id":"unknown_sea_elf_archer","name":"Unknown Sea Elf (Male)","race":"Elf","subrace":"Sea Elf","class":"Rogue","background":"Unselected","scores":[8,15,13,12,14,10],"skills":["Stealth","Acrobatics","Investigation","Insight"],"position":Vector3(-8,0,5),"asset":"res://assets/sea_elf_rogue/sea_elf_rogue_playable.scn"},
    {"id":"unknown_gnome","name":"Unknown Gnome","race":"Gnome","subrace":"Forest Gnome","class":"Wizard","background":"Hermit","scores":[8,15,14,15,10,8],"skills":["Arcana","Investigation"],"position":Vector3(-3,0,7),"asset":"res://assets/gnome_staff/gnome_playable.scn"},
    {"id":"unknown_shifter","name":"Unknown Shifter","race":"Shifter","subrace":"Longtooth","class":"Monk","background":"Hermit","scores":[12,15,13,8,14,10],"skills":["Insight","Religion"],"position":Vector3(12,0,-5),"asset":"res://assets/shifter_v2/shifter_v2_playable.scn"},
    {"id":"unknown_sea_elf","name":"Unknown Sea Elf","race":"Elf","subrace":"Sea Elf","class":"Artificer","background":"Guild Artisan","scores":[8,14,13,15,12,10],"skills":["Arcana","Investigation"],"position":Vector3(-13,0,-5),"asset":"res://assets/sea_elf_artificer/sea_elf_artificer_playable.scn"}
]
static func entry(id:String)->Dictionary:
    for row in ENTRIES:
        if str(row.id)==id:return row
    return {}
static func ids()->Array[String]:
    var result:Array[String]=[]
    for row in ENTRIES:result.append(str(row.id))
    return result
static func baseline(id:String)->Dictionary:
    var row:Dictionary=entry(id)
    if row.is_empty():return {}
    var options:Array=[]
    match str(row.id):
        "unknown_tiefling","unknown_aasimar":options=[0,0]
        "unknown_sea_elf_archer","unknown_sea_elf":options=[0,0,0]
    var equipment:Dictionary=PROFILE.equipment_from_choices(str(row["class"]),options,str(row["background"])) if not options.is_empty() else {}
    if id=="unknown_gnome":equipment={"mindcrystal_staff":1}
    var data:Dictionary={
        "origin_id":id,"name":str(row.name),"generation":"hub-character:"+id,
        "race":str(row.race),"subrace":str(row.subrace),"class":str(row["class"]),
        "subclass":str(row.get("subclass","")),"background":str(row.background),"level":1,
        "rolled_scores":(row.scores as Array).duplicate(),"assigned_scores":(row.scores as Array).duplicate(),
        "racial_choices":{"skills":[],"tools":[],"weapons":[],"abilities":[],"languages":[]},
        "class_skills":(row.skills as Array).duplicate(),"racial_skills":[],
        "background_skill_replacements":[],"fighting_style":"Defense",
        "starting_equipment":equipment,"cantrips":[],"spellbook":[],"prepared_spells":[]
    }
    if id=="unknown_shifter":
        data["racial_skills"]=["Intimidation"]
        data["background_skill_replacements"]=["Survival"]
    if id=="unknown_sea_elf_archer":data["expertise"]=["Stealth","Thieves' Tools"]
    return data
static func _read_hero()->Dictionary:
    var cfg:=ConfigFile.new()
    if cfg.load("user://hero.cfg")!=OK:return {}
    var result:Dictionary={}
    for key in cfg.get_section_keys("hero"):result[key]=cfg.get_value("hero",key)
    return result
static func _write_hero(hero:Dictionary)->bool:
    var cfg:=ConfigFile.new()
    for key in hero:cfg.set_value("hero",str(key),hero[key])
    return cfg.save("user://hero.cfg")==OK
static func initialize()->void:
    var cfg:=ConfigFile.new()
    cfg.load(SAVE)
    var changed:=false
    for row in ENTRIES:
        var id:String=str(row.id)
        if not cfg.has_section_key(id,"hero"):
            cfg.set_value(id,"hero",baseline(id))
            cfg.set_value(id,"hp",-1)
            cfg.set_value(id,"temp_hp",0)
            cfg.set_value(id,"level",1)
            changed=true
    if changed and cfg.save(SAVE)!=OK:push_error("Hub party roster could not be saved")
    var current:Dictionary=_read_hero()
    var chosen:String=str(current.get("origin_id",""))
    if entry(chosen).is_empty():
        chosen=str(cfg.get_value("party","active","unknown_gnome"))
        if entry(chosen).is_empty():chosen="unknown_gnome"
        if not _write_hero(hero(chosen)):push_error("Hub party could not initialize active hero")
    elif str(current.get("generation",""))!="":
        cfg.set_value(chosen,"hero",current)
        cfg.set_value("party","active",chosen)
        cfg.save(SAVE)
static func active()->String:
    var h:Dictionary=_read_hero()
    if not entry(str(h.get("origin_id",""))).is_empty():return str(h.origin_id)
    var cfg:=ConfigFile.new()
    cfg.load(SAVE)
    return str(cfg.get_value("party","active","unknown_gnome"))
static func hero(id:String)->Dictionary:
    var cfg:=ConfigFile.new()
    cfg.load(SAVE)
    var value:Variant=cfg.get_value(id,"hero",baseline(id))
    return (value as Dictionary).duplicate(true) if value is Dictionary else baseline(id)
## Has this character been played yet? Until then the player is asked whether to use the
## default level 1 character or make their own.
static func is_set_up(id:String)->bool:
    var cfg:=ConfigFile.new()
    cfg.load(SAVE)
    if bool(cfg.get_value(id,"set_up",false)) or int(cfg.get_value(id,"hp",-1))>=0:return true
    return str(hero(id).get("generation",""))!="hub-character:"+id

static func mark_set_up(id:String)->void:
    var cfg:=ConfigFile.new()
    cfg.load(SAVE)
    cfg.set_value(id,"set_up",true)
    cfg.save(SAVE)

static func stats(id:String)->Dictionary:
    var cfg:=ConfigFile.new()
    cfg.load(SAVE)
    return {"hp":int(cfg.get_value(id,"hp",-1)),"temp_hp":int(cfg.get_value(id,"temp_hp",0)),
        "level":int(cfg.get_value(id,"level",1))}
static func save_hero(id:String,data:Dictionary,hp:int=-1,temp_hp:int=0,level:int=1)->void:
    if entry(id).is_empty():return
    var cfg:=ConfigFile.new()
    cfg.load(SAVE)
    cfg.set_value(id,"hero",data.duplicate(true))
    cfg.set_value(id,"hp",hp)
    cfg.set_value(id,"temp_hp",temp_hp)
    cfg.set_value(id,"level",level)
    if cfg.save(SAVE)!=OK:push_error("Hub party character save failed "+id)
static func choose(id:String)->bool:
    if entry(id).is_empty():return false
    var profile:Dictionary=hero(id)
    if not _write_hero(profile):return false
    var cfg:=ConfigFile.new()
    cfg.load(SAVE)
    cfg.set_value("party","active",id)
    return cfg.save(SAVE)==OK
static func read_profile(id:String)->Dictionary:
    var values:Dictionary=hero(id)
    var cfg:=ConfigFile.new()
    for key in values:cfg.set_value("hero",str(key),values[key])
    var resolved:Dictionary=PROFILE.read(cfg)
    if not bool(resolved.get("complete",false)):
        var base:Dictionary={}
        var row:Dictionary=entry(id)
        for i in 6:base[ABILITIES[i]]=int((values.get("assigned_scores",row.scores) as Array)[i])
        resolved["scores"]=preload("res://predefined_shifter.gd").profile(values.get("assigned_scores",row.scores)).get("scores",base) if id=="unknown_shifter" else RACES.adjusted_abilities(base,str(values.get("race",row.race)),str(values.get("subrace",row.subrace)),[])
        resolved["complete"]=true
    resolved["origin_id"]=id
    resolved["generation"]=str(values.get("generation","hub-character:"+id))
    resolved["level"]=int(values.get("level",1))
    return resolved
