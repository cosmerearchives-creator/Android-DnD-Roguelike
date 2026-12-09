extends RefCounted
## Persist a separate Eclipsed Wilds detailed-terrain residency preference.
## Camera draw distance and the 2km coarse mountain relief stay independent.
const STORAGE:="user://expedition_terrain.cfg"
const DEFAULT_CHUNKS:int=49
const CHOICES:=[9,25,49]

static func chunks_from_radius(radius:int)->int:
    return (2*radius+1)*(2*radius+1)

static func radius_from_chunks(chunks:int)->int:
    match chunks:
        9:return 1
        25:return 2
        49:return 3
    return -1

static func current_chunks()->int:
    var cfg:=ConfigFile.new()
    if cfg.load(STORAGE)!=OK:return DEFAULT_CHUNKS
    var choice:int=int(cfg.get_value("graphics","terrain_chunks",DEFAULT_CHUNKS))
    return choice if choice in CHOICES else DEFAULT_CHUNKS

static func save_chunks(count:int)->bool:
    if count not in CHOICES:return false
    var cfg:=ConfigFile.new()
    if cfg.load(STORAGE)!=OK:cfg=ConfigFile.new()
    cfg.set_value("graphics","terrain_chunks",count)
    return cfg.save(STORAGE)==OK
