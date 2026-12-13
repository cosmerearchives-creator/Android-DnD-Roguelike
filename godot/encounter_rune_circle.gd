extends "res://encounter.gd"
## A common Wilds event: a ring of small stones around a rune. A character with the Arcana
## skill can read the rune, which brings up a chest holding healing potions.
const POTIONS:=preload("res://healing_potions.gd")
const NAME:="Rune Circle"
const GLOW:=Color(0.35,0.75,1.0)
const STONES:=11
const RING_M:=1.35
var rune:Node3D
var chest:Node3D
var lid:Node3D

func _build()->void:
	var stone:=_material(Color(0.34,0.35,0.37))
	for i in STONES:
		var angle:=TAU*float(i)/STONES
		var at:=Vector3(cos(angle)*RING_M,0.0,sin(angle)*RING_M)
		var rock:=_mesh(SphereMesh.new(),stone,self)
		var ball:=rock.mesh as SphereMesh
		ball.radius=rng.randf_range(0.2,0.3)
		ball.height=ball.radius*1.9
		ball.radial_segments=7
		ball.rings=3
		rock.position=at+Vector3.UP*(_ground(at)+ball.radius*0.6)
		rock.rotation=Vector3(rng.randf_range(-0.3,0.3),rng.randf()*TAU,rng.randf_range(-0.3,0.3))
	_build_rune()

## A flat stone with one glowing mark on it.
func _build_rune()->void:
	rune=Node3D.new()
	rune.name="Rune"
	add_child(rune)
	_cylinder(0.42,0.48,0.34,9,_material(Color(0.22,0.23,0.26)),rune,Vector3.UP*0.17)
	var glow:=_material(GLOW,2.2)
	# [x, z, length, turn]
	for line in [[0.0,0.0,0.56,0.0],[0.08,-0.15,0.24,0.9],[0.08,0.03,0.24,0.9],[-0.09,0.15,0.22,-0.9]]:
		var mark:=_box(Vector3(0.04,0.015,line[2]),glow,rune,Vector3(line[0],0.348,line[1]))
		mark.rotation.y=line[3]
	_light(GLOW,rune,0.8)
	_column(GLOW,rune)

func _build_chest()->void:
	chest=Node3D.new()
	chest.name="Chest"
	add_child(chest)
	chest.scale=Vector3.ONE*1.3
	var wood:=_material(Color(0.33,0.2,0.1))
	var iron:=_material(Color(0.62,0.48,0.2))
	_box(Vector3(0.8,0.4,0.5),wood,chest,Vector3(0,0.31,0))
	for x in [-0.28,0.28]:_box(Vector3(0.07,0.42,0.52),iron,chest,Vector3(x,0.31,0))
	# The lid hinges at the back.
	lid=Node3D.new()
	lid.position=Vector3(0,0.51,-0.25)
	chest.add_child(lid)
	_box(Vector3(0.82,0.16,0.52),wood,lid,Vector3(0,0.08,0.26))
	for x in [-0.28,0.28]:_box(Vector3(0.07,0.18,0.54),iron,lid,Vector3(x,0.08,0.26))
	_box(Vector3(0.12,0.14,0.04),iron,lid,Vector3(0,0.02,0.53))
	var toward:=preload("res://wilds_encounters.gd").LANDING-Vector2(position.x,position.z)
	chest.rotation.y=atan2(toward.x,toward.y)

func prompt()->String:
	return "Study the rune circle" if state=="closed" else "Open the chest"

func _use()->void:
	if state=="chest":
		_open_chest()
		return
	TALK.open(game,NAME,"Small stones sit in a neat circle. In the middle is a flat stone with a rune cut into it, faintly glowing.",
		[skill_choice("Read the rune",_read),["Leave it be."]])

func _read()->void:
	var box:=game.get_node("TalkBox")
	box.say(skill(),"You know this mark: a rune of keeping, used to hide something where it stands. You trace it and speak the word that lets go.",
		[["Speak the word",_reveal]])

func _reveal()->void:
	state="chest"
	rune.hide()
	_build_chest()
	solved()
	game._show_combat_notice("A chest appears inside the circle")

func _open_chest()->void:
	state="done"
	lid.rotation.x=-1.9
	var found:=POTIONS.roll_chest(rng)
	var bag=game.INVENTORY.new()
	var lines:=PackedStringArray()
	for id in found:
		for i in int(found[id]):bag.add_item(id)
		lines.append("%d x %s" % [int(found[id]),str(bag.detail(id).get("name",id))])
	TALK.open(game,"Chest","Inside you find:\n\n"+"\n".join(lines),[["Take them"]])
