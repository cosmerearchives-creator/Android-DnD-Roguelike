extends "res://encounter.gd"
## A strange plant. Nature tells which berries heal; a sharper mind finds more of them.
const NAME:="Strange Plant"
const BERRY:="healing_berry"
const MOST:=5
const RED:=Color(1.0,0.28,0.42)
var berries:Node3D

func prompt()->String:return "Examine the strange plant"

func _build()->void:
	var leaf:=_material(Color(0.12,0.34,0.22))
	var dark:=_material(Color(0.20,0.14,0.10))
	_cylinder(0.05,0.09,0.55,7,dark,self,Vector3.UP*0.27)
	for i in 11:
		var angle:=TAU*i/11.0+rng.randf_range(-0.2,0.2)
		var out:=rng.randf_range(0.18,0.46)
		var clump:=_mesh(SphereMesh.new(),leaf,self)
		var ball:=clump.mesh as SphereMesh
		ball.radius=rng.randf_range(0.16,0.26)
		ball.height=ball.radius*1.2
		ball.radial_segments=8
		ball.rings=4
		clump.position=Vector3(cos(angle)*out,rng.randf_range(0.35,0.8),sin(angle)*out)
	berries=Node3D.new()
	berries.name="Berries"
	add_child(berries)
	var fruit:=_material(RED,1.6)
	for i in 14:
		var angle:=TAU*i/14.0
		var dot:=_mesh(SphereMesh.new(),fruit,berries)
		var ball:=dot.mesh as SphereMesh
		ball.radius=0.045
		ball.height=0.09
		ball.radial_segments=8
		ball.rings=4
		var out:=rng.randf_range(0.42,0.62)
		dot.position=Vector3(cos(angle)*out,rng.randf_range(0.4,0.92),sin(angle)*out)
	_light(RED,berries,0.9)
	_column(RED,berries)

## One, and one more for each point of Intelligence bonus, up to five.
func found_count()->int:
	var score:int=game.CHAR_PROFILE.score(game.player_character,"INT")
	return clampi(1+floori((score-10)/2.0),1,MOST)

func _use()->void:
	TALK.open(game,NAME,"A low plant unlike anything around it, heavy with small bright berries.",
		[skill_choice("Work out what it is",_pick),["Leave it be."]])

func _pick()->void:
	state="done"
	solved()
	berries.hide()
	var count:=found_count()
	var bag=game.INVENTORY.new()
	for i in count:bag.add_item(BERRY)
	game.get_node("TalkBox").say("Nature","You know this one: its ripe berries close wounds, if you can tell them from the ones that sicken. You pick the good ones.\n\n%d x Healing Berry (each restores 5 hit points)" % count,[["Take them"]])
