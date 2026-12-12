extends RefCounted
## Who lives in the Graveyard: five Skeleton Archers, standing somewhere different on
## every visit. They use the normal enemy AI and combat: each holds its spot until it
## sees you or is hit, then shoots from range and draws a sword when you close in.
const SEWER_ENEMIES:=preload("res://sewer_enemies.gd")
const ARCHERS:=5

static func populate(enemies:Node3D,level:Node3D,_level_number:int=1,rng:RandomNumberGenerator=null)->int:
	var dice:=rng if rng!=null else RandomNumberGenerator.new()
	if rng==null:dice.randomize()
	var made:=0
	var spots:Array=level.random_archer_spots(dice,ARCHERS)
	for i in spots.size():
		var at:Vector3=level.ground_spot(float(spots[i][0]),float(spots[i][1]),0.3)
		var body:=SEWER_ENEMIES.spawn(enemies,"Skeleton Archer",at,i)
		if body!=null:
			body.rotation.y=dice.randf()*TAU
			made+=1
	return made
