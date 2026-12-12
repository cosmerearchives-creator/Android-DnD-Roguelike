extends RefCounted
## Sections (the Forest, the Old Sewers, and more to come) are each a stack of
## levels. Finishing a level lets you go down, and each level you descend moves
## the world clock on one hour. Every section is planned as ten levels; only the
## ones listed under "floors" are built so far.
const SAVE:="user://expedition.cfg"
const HOURS_PER_FLOOR:=1.0
const DUNGEONS:={
	"forest":{
		"name":"The Forest",
		"scene":"res://forest_area.tscn",
		"total":10,
		"floors":[
			{"name":"Goblin Hollow","boss":""},
		],
	},
	"graveyard":{
		"name":"The Graveyard",
		"scene":"res://graveyard_area.tscn",
		"total":10,
		"floors":[
			{"name":"Restless Grounds","boss":""},
		],
	},
	"sewer":{
		"name":"The Old Sewers",
		"scene":"res://sewer_area.tscn",
		"total":10,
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
static func total_floors(dungeon:String)->int:
	return int(DUNGEONS[dungeon].get("total",floor_count(dungeon)))

## The sewers keep their original save key; other sections use their own.
static func _run_key(dungeon:String)->String:
	return "floor" if dungeon=="sewer" else "floor_"+dungeon

static func current_floor(dungeon:String="sewer")->int:
	var cfg:=ConfigFile.new()
	cfg.load(SAVE)
	return maxi(1,int(cfg.get_value("run",_run_key(dungeon),1)))

static func set_current_floor(floor_number:int,dungeon:String="sewer")->void:
	var cfg:=ConfigFile.new()
	cfg.load(SAVE)
	cfg.set_value("run",_run_key(dungeon),maxi(1,floor_number))
	var deepest:int=int(cfg.get_value("best","deepest_"+dungeon,1))
	if floor_number>deepest:cfg.set_value("best","deepest_"+dungeon,floor_number)
	if cfg.save(SAVE)!=OK:push_error("Could not save the expedition floor")

## The deepest floor of the sewers reached on any run.
static func deepest(dungeon:String)->int:
	var cfg:=ConfigFile.new()
	cfg.load(SAVE)
	return clampi(int(cfg.get_value("best","deepest_"+dungeon,1)),1,floor_count(dungeon))
