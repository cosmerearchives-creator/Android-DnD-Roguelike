extends RefCounted
## Random events in the Eclipsed Wilds. Each event of a visit rolls a rarity, then one event of
## that rarity. The first is a short walk from the landing, the rest are further out. To add an
## event, add it to EVENTS with the skill it needs and the map symbol it gets once solved. The script needs a
## `setup(game)` and an `interact()->bool`, and calls MAP.solve() when it is solved.
const DATA:=preload("res://procedural_expedition_data.gd")

## How often each rarity comes up, compared with the others. A rarity with no events yet is
## left out of the roll.
const RARITIES:={"common":70,"uncommon":22,"rare":7,"very rare":1}
const EVENTS:=[
	{"id":"rune_circle","rarity":"common","skill":"Arcana","icon":"rune","script":"res://encounter_rune_circle.gd"},
	{"id":"trapped_traveller","rarity":"common","skill":"Survival","icon":"trap","script":"res://encounter_trapped.gd"},
	{"id":"wanderer","rarity":"common","skill":"Persuasion","icon":"talk","script":"res://encounter_persuade.gd"},
	{"id":"pickpocket","rarity":"common","skill":"Sleight of Hand","icon":"purse","script":"res://encounter_pickpocket.gd"},
	{"id":"trapped_wolf","rarity":"common","skill":"Animal Handling","icon":"paw","script":"res://encounter_wolf.gd"},
	{"id":"healing_plant","rarity":"common","skill":"Nature","icon":"leaf","script":"res://encounter_berries.gd"},
	{"id":"old_chest","rarity":"common","skill":"History","icon":"book","script":"res://encounter_old_chest.gd"},
	{"id":"goblin_camp","rarity":"uncommon","skill":"Deception, Performance or Intimidation","icon":"goblin","camp":true,"script":"res://encounter_goblin_camp.gd"},
	{"id":"corrupted_shrine","rarity":"rare","skill":"Religion","icon":"shrine","script":"res://encounter_shrine.gd"},
]
## Tests get only the events they name with Engine.set_meta("wilds_only",ids). Not a static
## variable: with those in the event scripts, Godot 4.5.1 could crash while quitting.
const PER_VISIT:=3

const LANDING:=Vector2(0.0,9.5)
## Trees only grow 35 m or more from the middle, so inside this ring the spot stays open.
const NEAR_M:=18.0
const FAR_M:=33.0
## How far beyond an ogre's notice an event stands, so that even a strolling one leaves it be.
const OGRE_GAP_M:=7.0
## Where the other events of a visit can be.
const WIDE_NEAR_M:=60.0
const WIDE_FAR_M:=240.0
const APART_M:=50.0
## Room an event needs around it.
const RING_CLEAR_M:=2.0

static func roll(rng:RandomNumberGenerator)->Dictionary:
	var total:=0
	for rarity in RARITIES:
		if not of_rarity(rarity).is_empty():total+=int(RARITIES[rarity])
	if total<=0:return {}
	var pick:=rng.randi_range(1,total)
	for rarity in RARITIES:
		var found:=of_rarity(rarity)
		if found.is_empty():continue
		pick-=int(RARITIES[rarity])
		if pick<=0:return found[rng.randi_range(0,found.size()-1)]
	return {}

static func of_rarity(rarity:String)->Array:
	var only:Array=Engine.get_meta("wilds_only",[])
	return EVENTS.filter(func(event:Dictionary)->bool:return event.rarity==rarity and (only.is_empty() or event.id in only))

static func icon(id:String)->String:
	return _field(id,"icon","?")

static func skill(id:String)->String:
	return _field(id,"skill","")

static func _field(id:String,key:String,fallback:String)->String:
	for event in EVENTS:
		if event.id==id:return str(event[key])
	return fallback

## Dry, fairly level ground away from the portal and the ogres, with no tree or boulder on it.
static func spot(rng:RandomNumberGenerator,wide:=false,world:Node=null,taken:Array=[])->Vector3:
	var ogres:Array=preload("res://sewer_enemies.gd").WILDS_OGRES
	for attempt in 200:
		var at:=Vector2.from_angle(rng.randf()*TAU)*rng.randf_range(WIDE_NEAR_M if wide else NEAR_M,WIDE_FAR_M if wide else FAR_M)
		if at.distance_to(LANDING)<14.0 or DATA.is_water(at.x,at.y) or DATA.slope_at(at.x,at.y)>0.35:continue
		var clear:=true
		for row in ogres:
			if at.distance_to(Vector2(float(row[1]),float(row[2])))<float(preload("res://creature_combat_stats.gd").get_monster(str(row[0])).notice_m)+OGRE_GAP_M:clear=false
		for other in taken:
			if at.distance_to(other)<APART_M:clear=false
		if clear and world!=null and _blocked(world,at):clear=false
		if clear:return Vector3(at.x,DATA.height_at(at.x,at.y),at.y)
	return Vector3(-22.0,DATA.height_at(-22.0,14.0),14.0)

## Trees and boulders are laid out from the world's seed, so any place can be asked about,
## near or far.
static func _blocked(world:Node,at:Vector2)->bool:
	var here:=Vector2i(floori(at.x/DATA.CHUNK),floori(at.y/DATA.CHUNK))
	for dx in range(-1,2):
		for dz in range(-1,2):
			var key:=here+Vector2i(dx,dz)
			var origin:=Vector2(key)*DATA.CHUNK
			# Only the sectors this spot could reach into.
			if at.x<origin.x-5.0 or at.x>origin.x+DATA.CHUNK+5.0 or at.y<origin.y-5.0 or at.y>origin.y+DATA.CHUNK+5.0:continue
			var data:={}
			world._populate_data(data,key,origin,false)
			for obstacle in data.obstacles:
				var centre:Vector3
				var girth:=0.6
				if obstacle.kind=="boulder":
					centre=obstacle.xform.origin
					girth=obstacle.xform.basis.get_scale().x*1.2
				else:centre=obstacle.at
				if at.distance_to(origin+Vector2(centre.x,centre.z))<RING_CLEAR_M+girth:return true
	return false

## The monsters a camp can stand beside: the ones that have spawned.
static func camps(game:Node3D)->Array:
	if not is_instance_valid(game.enemies):return []
	var names:Array=preload("res://sewer_enemies.gd").WILDS_OGRES.map(func(row:Array)->String:return str(row[0]))
	return game.enemies.mobs.filter(func(mob:Dictionary)->bool:return str(mob.kind) in names and int(mob.hp)>0 and is_instance_valid(mob.body))

## Near one of them, but beyond the reach of any monster's notice, even when it strolls. Vector3.INF when there is
## nowhere to put it.
static func camp_spot(game:Node3D,rng:RandomNumberGenerator)->Vector3:
	var near:=camps(game)
	if near.is_empty():return Vector3.INF
	for attempt in 300:
		var mob:Dictionary=near[rng.randi_range(0,near.size()-1)]
		var from:Vector3=mob.get("home",mob.body.global_position)
		var at:=Vector2(from.x,from.z)+Vector2.from_angle(rng.randf()*TAU)*rng.randf_range(18.0,34.0)
		if at.distance_to(LANDING)<14.0 or DATA.is_water(at.x,at.y) or DATA.slope_at(at.x,at.y)>0.35:continue
		if near.any(func(other:Dictionary)->bool:return at.distance_to(Vector2(other.get("home",other.body.global_position).x,other.get("home",other.body.global_position).z))<float(other.stats.notice_m)+game.enemies.WANDER_M+1.0):continue
		if _blocked(game.procedural_expedition,at):continue
		return Vector3(at.x,DATA.height_at(at.x,at.y),at.y)
	return Vector3.INF

## Puts this visit's events into the world, with the map, and returns the events.
static func populate(game:Node3D,rng:RandomNumberGenerator=null)->Array[Node3D]:
	var dice:=rng
	if dice==null:
		dice=RandomNumberGenerator.new()
		dice.randomize()
	# Whatever is in the bag now is all that comes home as items.
	preload("res://wilds_loot.gd").depart()
	var made:Array[Node3D]=[]
	var taken:Array=[]
	var camped:=false
	for i in PER_VISIT:
		var event:=roll(dice)
		var at:=Vector3.INF
		# A camp event needs monsters to stand beside, and there is only one camp.
		for again in 20:
			if event.is_empty() or not event.get("camp",false):break
			if not camped and load(event.script).available():at=camp_spot(game,dice)
			if at!=Vector3.INF:break
			event=roll(dice)
		if event.is_empty() or (event.get("camp",false) and at==Vector3.INF):continue
		if event.get("camp",false):camped=true
		var node:=Node3D.new()
		node.set_script(load(event.script))
		node.name="WildsEncounter%d" % i
		node.set_meta("event",str(event.id))
		node.position=at if at!=Vector3.INF else spot(dice,i>0,game.procedural_expedition,taken)
		taken.append(Vector2(node.position.x,node.position.z))
		game.add_child(node)
		node.setup(game)
		made.append(node)
	var map:CanvasLayer=load("res://wilds_map.gd").new()
	map.name="WildsMap"
	game.add_child(map)
	map.setup(game,made,dice)
	return made
## The E key: hand it to whichever event the player is standing at.
static func interact(game:Node3D)->bool:
	for child in game.get_children():
		if child.name.begins_with("WildsEncounter") and child.interact():return true
	return false
