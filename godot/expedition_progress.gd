extends RefCounted
## Dungeons are a stack of floors. Finishing a floor lets you go down, and each
## floor you descend moves the world clock on one hour. Only the Old Sewers
## exist so far; the other dungeons and the checkpoint floors are still to come.
const SAVE:="user://expedition.cfg"
const HOURS_PER_FLOOR:=1.0
const DUNGEONS:={
	"sewer":{
		"name":"The Old Sewers",
		"scene":"res://sewer_area.tscn",
		"floors":[
			{"name":"Kobold Tunnels","boss":"Hobgoblin"},
			{"name":"Flooded Crossings","boss":""},
		],
	},
}

static func floor_count(dungeon:String)->int:
	return (DUNGEONS[dungeon].floors as Array).size()

static func has_floor(dungeon:String,floor_number:int)->bool:
	return floor_number>=1 and floor_number<=floor_count(dungeon)

static func floor_name(dungeon:String,floor_number:int)->String:
	if not has_floor(dungeon,floor_number):return "Unexplored"
	return str(DUNGEONS[dungeon].floors[floor_number-1].name)

## The floor the character is on right now (1 when a run starts).
static func current_floor()->int:
	var cfg:=ConfigFile.new()
	cfg.load(SAVE)
	return maxi(1,int(cfg.get_value("run","floor",1)))

static func set_current_floor(floor_number:int)->void:
	var cfg:=ConfigFile.new()
	cfg.load(SAVE)
	cfg.set_value("run","floor",maxi(1,floor_number))
	var deepest:int=int(cfg.get_value("best","deepest_sewer",1))
	if floor_number>deepest:cfg.set_value("best","deepest_sewer",floor_number)
	if cfg.save(SAVE)!=OK:push_error("Could not save the expedition floor")

## The deepest floor of the sewers reached on any run.
static func deepest(dungeon:String)->int:
	var cfg:=ConfigFile.new()
	cfg.load(SAVE)
	return clampi(int(cfg.get_value("best","deepest_"+dungeon,1)),1,floor_count(dungeon))
