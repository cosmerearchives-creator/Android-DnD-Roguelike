extends RefCounted
## Who lives in the Forest. Goblins stand where the level lists them and use the
## normal enemy AI and combat: they hold their spot until they see or are hit.
const FOREST:=preload("res://forest_level.gd")
const ACTOR:=preload("res://bounty_goblin_actor.gd")

## Level 1 holds eight goblins; the ruins hold two together.
static func populate(enemies:Node3D,level:Node3D,_level_number:int=1)->int:
	var made:=0
	var slot:=0
	for place in FOREST.GOBLIN_SPOTS:
		for g in place:
			# The Ironclaw queen leads the pair at the ruins; the rest are razorclaws.
			var variant:int=0 if (place as Array).size()>1 and g==(place as Array)[0] else 1
			var at:Vector3=level.ground_spot(float(g[0]),float(g[1]),0.3)
			var body:=ACTOR.spawn(enemies,variant,at,slot)
			if body!=null:
				body.rotation.y=randf()*TAU
				made+=1
			slot+=1
	return made
