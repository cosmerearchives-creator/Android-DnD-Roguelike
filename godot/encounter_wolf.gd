extends "res://encounter.gd"
## A wolf with its foreleg in a trap. Animal Handling calms it long enough to open the jaws, and
## it slips off into the trees.
const MODEL:="res://assets/wilds_wolf/wolf_playable.scn"
const NAME:="Wolf"
const WALK_SPEED:=1.1
const LEAVE_M:=9.0
var model:Node3D
var anim:AnimationPlayer
var skeleton:Skeleton3D
var trap:Node3D
var chain:Node3D
var label:Label3D
var away:=Vector3.ZERO
var walked:=0.0

func prompt()->String:return "Approach the trapped wolf"

func can_use()->bool:
	return state=="closed" and super()

func _build()->void:
	model=(load(MODEL) as PackedScene).instantiate()
	model.rotation.y=rng.randf()*TAU
	add_child(model)
	anim=model.find_child("AnimationPlayer",true,false) as AnimationPlayer
	skeleton=model.find_child("Skeleton3D",true,false) as Skeleton3D
	anim.play("wolf_alert")
	trap=_trap()
	trap.scale=Vector3.ONE*0.75
	label=Label3D.new()
	label.billboard=BaseMaterial3D.BILLBOARD_ENABLED
	label.pixel_size=0.005
	label.font_size=32
	label.outline_size=8
	label.no_depth_test=true
	label.position.y=1.25
	label.text="*Grrr...*"
	add_child(label)

## Bone names may or may not keep their dots through an import.
func _bone(part:String)->Vector3:
	var index:=skeleton.find_bone(part)
	if index<0:index=skeleton.find_bone(part.replace("_L_",".L_"))
	return skeleton.global_transform*skeleton.get_bone_global_pose(index).origin

## Keeps the trap on the left forepaw.
func _hold_leg()->void:
	var shin:=_bone("frontLeg_L_03")
	var ankle:=_bone("frontLeg_L_04")
	var way:=(ankle-shin).normalized()
	if way.length()<0.5:return
	var upright:=Vector3.UP if absf(way.y)<0.98 else Vector3.RIGHT
	trap.global_transform=Transform3D(Basis.looking_at(way,upright).scaled(Vector3.ONE*0.75),ankle)
	if chain==null:chain=_peg_chain(to_local(ankle),way.cross(Vector3.UP).normalized())

func _use()->void:
	TALK.open(game,NAME,"A wolf is caught by the foreleg in an iron trap. Its hackles rise and it bares its teeth as you come close.",
		[skill_choice("Calm it and open the trap",_calm),["Back away."]],_closed)

func _calm()->void:
	game.get_node("TalkBox").say("Animal Handling","You keep low, turn your shoulder to it and talk softly until the growling stops. It watches you the whole time you work the springs.",
		[["Lift its paw free",_free]])

func _free()->void:
	state="freed"
	trap.hide()
	if chain!=null:chain.hide()
	label.hide()
	solved()
	game.get_node("TalkBox").say(NAME,"The wolf tests its paw, looks at you for a long moment, and turns for the trees.",[["Watch it go."]])

func _closed()->void:
	if state!="freed":return
	state="leaving"
	away=model.global_position-game.player.global_position
	away.y=0.0
	away=away.normalized() if away.length()>0.1 else Vector3.FORWARD
	model.rotation.y=atan2(away.x,away.z)
	anim.play("walk",0.4)

func _process(delta:float)->void:
	super(delta)
	if not is_instance_valid(game) or not is_instance_valid(model):return
	if state=="closed":_hold_leg()
	elif state=="leaving":
		var step:=WALK_SPEED*delta
		walked+=step
		model.position+=away*step
		model.position.y=_ground(model.position)
		if walked>=LEAVE_M:
			state="done"
			model.hide()
