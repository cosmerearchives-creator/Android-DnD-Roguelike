extends "res://encounter.gd"
## What the events about a person share: one of the random-encounter people, picked anew each
## time, a line over their head, and walking away once they are on their way.
const FOLDER:="res://assets/wilds_people/"
## Model name -> what the talk box calls them, and what sort of person they are.
const PEOPLE:={
	"female_peasant_01":{"name":"Woman","kind":"commoner"},
	"male_peasant_01":{"name":"Old Peasant","kind":"commoner"},
	"male_peasant_02":{"name":"Peasant","kind":"commoner"},
	"male_peasant_03":{"name":"Traveller","kind":"commoner"},
	"peasant_girl_2":{"name":"Young Woman","kind":"commoner"},
	"clergyman":{"name":"Clergyman","kind":"clergy"},
	"female_archer":{"name":"Archer","kind":"adventurer"},
	"battle_wizard":{"name":"Battle Wizard","kind":"adventurer"},
	"short_adventurer":{"name":"Adventurer","kind":"adventurer"},
	"recurring_gob":{"name":"Goblin Woman","kind":"adventurer"}}
const WALK_SPEED:=1.4
const LEAVE_M:=9.0
## Tests choose who is met with Engine.set_meta("wilds_person",name). Keep static variables out
## of these event scripts: with them, Godot 4.5.1 could crash while quitting.
var who:=""
var model:Node3D
var anim:AnimationPlayer
var skeleton:Skeleton3D
var label:Label3D
var away:=Vector3.ZERO
var walked:=0.0

func called()->String:
	return str(PEOPLE[who].name)

func kind()->String:
	return str(PEOPLE[who].kind)

func can_use()->bool:
	return state=="closed" and super()

## Puts someone here playing `clip`, with `words` over their head.
func _person(clip:String,words:String,label_height:float)->void:
	who=str(Engine.get_meta("wilds_person",""))
	if who=="":who=_someone()
	model=(load(FOLDER+who+"_playable.scn") as PackedScene).instantiate()
	model.name="Person"
	model.rotation.y=rng.randf()*TAU
	add_child(model)
	anim=model.find_child("AnimationPlayer",true,false) as AnimationPlayer
	skeleton=model.find_child("Skeleton3D",true,false) as Skeleton3D
	anim.play(clip)
	label=Label3D.new()
	label.billboard=BaseMaterial3D.BILLBOARD_ENABLED
	label.pixel_size=0.005
	label.font_size=32
	label.outline_size=8
	label.no_depth_test=true
	label.position.y=label_height
	label.text=words
	add_child(label)

## Anyone who is not already somewhere else on this visit.
func _someone()->String:
	var taken:Array=[]
	for other in game.get_children():
		if other!=self and str(other.name).begins_with("WildsEncounter") and other.get("who")!=null:taken.append(other.get("who"))
	var free_to_pick:=PEOPLE.keys().filter(func(id:String)->bool:return id not in taken)
	return free_to_pick[rng.randi_range(0,free_to_pick.size()-1)]

func _bone(part:String)->Vector3:
	var index:=skeleton.find_bone("mixamorig_"+part)
	return skeleton.global_transform*skeleton.get_bone_global_pose(index).origin

## Turns away from the player and starts for home.
func _set_off()->void:
	state="leaving"
	label.hide()
	away=model.global_position-game.player.global_position
	away.y=0.0
	away=away.normalized() if away.length()>0.1 else Vector3.FORWARD
	model.rotation.y=atan2(away.x,away.z)
	anim.process_mode=Node.PROCESS_MODE_INHERIT
	anim.play("Walking",0.4)

func _process(delta:float)->void:
	super(delta)
	if state!="leaving" or not is_instance_valid(model):return
	var step:=WALK_SPEED*delta
	walked+=step
	model.position+=away*step
	model.position.y=_ground(model.position)
	if walked>=LEAVE_M:
		state="done"
		model.hide()
