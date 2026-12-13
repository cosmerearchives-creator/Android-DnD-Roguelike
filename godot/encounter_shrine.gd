extends "res://encounter.gd"
## A rare Wilds event: a corrupted shrine. A character with the Religion skill knows the words
## to cleanse it, and gains the benefit of a short rest with no time passing.
const NAME:="Corrupted Shrine"
const FOUL:=Color(0.62,0.12,0.7)
const PURE:=Color(1.0,0.88,0.5)
var stone:StandardMaterial3D
var heart:StandardMaterial3D
var light:OmniLight3D
var column:MeshInstance3D
var shards:Node3D

func _build()->void:
	stone=_material(Color(0.13,0.1,0.14))
	heart=_material(FOUL,2.0)
	_cylinder(0.85,0.95,0.18,8,stone,self,Vector3.UP*0.09)
	_cylinder(0.55,0.62,0.2,8,stone,self,Vector3.UP*0.28)
	_box(Vector3(0.34,1.3,0.34),stone,self,Vector3.UP*1.02)
	_box(Vector3(0.62,0.16,0.5),stone,self,Vector3.UP*1.72)
	var orb:=SphereMesh.new()
	orb.radius=0.16
	orb.height=0.32
	_mesh(orb,heart,self).position=Vector3.UP*2.0
	# Dark splinters around its foot, gone once it is clean.
	shards=Node3D.new()
	add_child(shards)
	var dark:=_material(Color(0.2,0.03,0.24),0.6)
	for i in 7:
		var angle:=TAU*float(i)/7.0+rng.randf()*0.4
		var at:=Vector3(cos(angle),0.0,sin(angle))*rng.randf_range(0.9,1.3)
		var tall:=rng.randf_range(0.4,0.8)
		var shard:=_cylinder(0.0,0.1,tall,5,dark,shards,at+Vector3.UP*(_ground(at)+tall*0.4))
		shard.rotation=Vector3(rng.randf_range(-0.4,0.4),0.0,rng.randf_range(-0.4,0.4))
	light=_light(FOUL,self,2.0)
	column=_column(FOUL,self)

func prompt()->String:
	return "Approach the corrupted shrine"

func _use()->void:
	TALK.open(game,NAME,"A shrine stands here, its stone blackened. Something has fouled it, and the air around it tastes of iron.",
		[skill_choice("Speak the words of cleansing",_words),["Leave it be."]])

func _words()->void:
	var box:=game.get_node("TalkBox")
	box.say(skill(),"You know the rite, and the correct words for it. You speak them steadily, and the blackness draws back from the stone.",
		[["Finish the rite",_cleanse]])

func _cleanse()->void:
	state="done"
	stone.albedo_color=Color(0.72,0.7,0.66)
	heart.albedo_color=PURE
	heart.emission=PURE
	light.light_color=PURE
	(column.material_override as StandardMaterial3D).albedo_color=Color(PURE,0.16)
	(column.material_override as StandardMaterial3D).emission=PURE
	shards.hide()
	solved()
	# The rest menu opens once the talking is over.
	_bless.call_deferred()

func _bless()->void:
	game.rest_recovery.grant_short_rest("The shrine's peace settles on you: a short rest, and no time has passed.")
