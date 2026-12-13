extends "res://encounter.gd"
## A chest with no lock. History recalls how its kind was opened. The finer the chest, the more
## Intelligence it takes and the better what is inside.
const LOOT:=preload("res://encounter_pickpocket.gd")
## kind picks the reward, on the same three steps as picking pockets. weight is how often.
const TIERS:=[
	{"name":"Weathered Chest","kind":"commoner","intelligence":0,"weight":60,"trim":Color(0.35,0.33,0.32),
		"recall":"Merchants' road chests. The two end bands are a latch in disguise: press them together and the lid comes free."},
	{"name":"Banded Chest","kind":"clergy","intelligence":12,"weight":30,"trim":Color(0.68,0.50,0.22),
		"recall":"Temple strongboxes. Each stud stands for one of the founders, and they give way only when pressed in the order those founders lived."},
	{"name":"Gilded Chest","kind":"adventurer","intelligence":16,"weight":10,"trim":Color(1.0,0.82,0.28),
		"recall":"Reliquaries of a fallen court. The crests must be turned to follow the line of succession, ending on the heir who was never crowned."}]
## Tests choose the chest with Engine.set_meta("wilds_chest",index). Keep static variables out
## of these event scripts: with them, Godot 4.5.1 could crash while quitting.
var tier:=0
var lid:Node3D

func prompt()->String:return "Examine the %s" % str(TIERS[tier].name).to_lower()

func _build()->void:
	tier=int(Engine.get_meta("wilds_chest",-1))
	if tier<0:tier=_roll_tier()
	var wood:=_material(Color(0.28,0.17,0.09))
	var metal:=_material(TIERS[tier].trim)
	var chest:=Node3D.new()
	chest.name="Chest"
	add_child(chest)
	chest.scale=Vector3.ONE*1.3
	_box(Vector3(0.8,0.4,0.5),wood,chest,Vector3(0,0.21,0))
	# One more band for each step up.
	var bands:=[[-0.3,0.3],[-0.3,0.0,0.3],[-0.33,-0.11,0.11,0.33]][tier] as Array
	for x in bands:_box(Vector3(0.06,0.42,0.52),metal,chest,Vector3(x,0.21,0))
	lid=Node3D.new()
	lid.position=Vector3(0,0.41,-0.25)
	chest.add_child(lid)
	_box(Vector3(0.82,0.16,0.52),wood,lid,Vector3(0,0.08,0.26))
	for x in bands:_box(Vector3(0.06,0.18,0.54),metal,lid,Vector3(x,0.08,0.26))
	var toward:=preload("res://wilds_encounters.gd").LANDING-Vector2(position.x,position.z)
	chest.rotation.y=atan2(toward.x,toward.y)
	_light(TIERS[tier].trim,chest,0.9)
	_column(TIERS[tier].trim,chest)

func _roll_tier()->int:
	var pick:=rng.randi_range(1,100)
	for i in TIERS.size():
		pick-=int(TIERS[i].weight)
		if pick<=0:return i
	return 0

func intelligence_needed()->int:
	return int(TIERS[tier].intelligence)

func _use()->void:
	var words:="Remember how it opens"
	var needed:=intelligence_needed()
	var choice:Array=skill_choice(words,_recall)
	if trained() and needed>0 and game.CHAR_PROFILE.score(game.player_character,"INT")<needed:
		choice=["%s  (History, needs Intelligence %d)" % [words,needed],_recall,false]
	TALK.open(game,str(TIERS[tier].name),"An old chest sits half sunk in the moss. You can find no keyhole, latch or seam that gives.",[choice,["Leave it be."]])

func _recall()->void:
	game.get_node("TalkBox").say("History","You have read about these in an old textbook.\n\n%s" % TIERS[tier].recall,[["Open it",_open]])

func _open()->void:
	state="done"
	solved()
	lid.rotation.x=-1.9
	var shifter:bool=str(game.player_character.get("race",""))=="Shifter"
	var loot:Array=LOOT.loot_for(str(TIERS[tier].kind),shifter,rng)
	var bag=game.INVENTORY.new()
	bag.add_item(loot[0],0,loot[1])
	var named:=str(bag.detail(loot[0]).get("name",loot[0]))+(" +%d" % loot[1] if int(loot[1])>0 else "")
	game.get_node("TalkBox").say(str(TIERS[tier].name),"The lid lifts. Inside you find: %s." % named,[["Take it"]])
