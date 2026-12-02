extends RefCounted
## Persisted active-play world time; game seconds are independent of rendered animation.
const SECONDS_PER_DAY := 86400.0
const START_SECONDS := 8.0 * 3600.0
const SAVE_PATH := "user://world_clock.cfg"

var elapsed:float = 0.0
var speed:int = 1

func advance(real_delta:float,active:bool=true)->float:
    if not active:return 0.0
    var passed:float=maxf(0.0,real_delta)*float(speed)
    elapsed+=passed
    return passed

func wait_seconds(seconds:float)->void:
    elapsed+=maxf(0.0,seconds)

func seconds_today()->float:
    return fposmod(START_SECONDS+elapsed,SECONDS_PER_DAY)

func hour()->float:
    return seconds_today()/3600.0

func day()->int:
    return 1+int(floor((START_SECONDS+elapsed)/SECONDS_PER_DAY))

func formatted()->String:
    var whole:int=int(floor(seconds_today()))
    var hour_value:int=whole/3600
    var minute:int=(whole%3600)/60
    return "Day %d %d:%02d %s" % [day(),12 if hour_value%12==0 else hour_value%12,minute,"AM" if hour_value<12 else "PM"]

func set_speed(value:int)->void:
    speed=clampi(value,1,3)

func load_state(owner_key:String="",path:String=SAVE_PATH)->void:
    var cfg:=ConfigFile.new()
    if cfg.load(path)!=OK:return
    if str(cfg.get_value("clock","owner_key",""))!=owner_key:return
    elapsed=maxf(0.0,float(cfg.get_value("clock","elapsed",0.0)))
    speed=clampi(int(cfg.get_value("clock","speed",1)),1,3)

func save_state(owner_key:String="",path:String=SAVE_PATH)->void:
    var cfg:=ConfigFile.new()
    cfg.set_value("clock","owner_key",owner_key)
    cfg.set_value("clock","elapsed",elapsed)
    cfg.set_value("clock","speed",speed)
    cfg.save(path)
