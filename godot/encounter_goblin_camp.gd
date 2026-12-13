extends "res://encounter.gd"
## Goblina's camp of friendly goblins, only ever found near monsters. Deception, Performance or
## Intimidation gets her to send up to three of them to fight alongside you.
const ALLY:=preload("res://goblin_ally.gd")
const GOBLINA:="res://assets/wilds_people/recurring_gob_playable.scn"
const NAME:="Goblina"
const SKILLS:=["Deception","Performance","Intimidation"]
const CAMP_SIZE:=5
const MOST:=3
## Monsters this close to the camp are the ones the goblins are sent after.
const TARGET_M:=40.0
const PITCH:={
	"Deception":"You spin a tale: the monster next door has been boasting that it eats goblins first, and it has already picked which ones.",
	"Performance":"You act out the battle to come, with every goblin in it as the hero. By the end half the camp is on its feet.",
	"Intimidation":"You make it very clear which would be worse to have angry at the camp: the monster, or you."}
var goblina:Node3D
var goblins:Array=[]
var joined:=0

## Without either model there is no camp.
static func available()->bool:
	return ResourceLoader.exists(ALLY.MODEL) and ResourceLoader.exists(GOBLINA)

func prompt()->String:return "Talk to Goblina"

func can_use()->bool:
	return state=="closed" and super()

func _build()->void:
	goblina=(load(GOBLINA) as PackedScene).instantiate()
	goblina.name="Goblina"
	add_child(goblina)
	(goblina.find_child("AnimationPlayer",true,false) as AnimationPlayer).play("Idle_4")
	var toward:=preload("res://wilds_encounters.gd").LANDING-Vector2(position.x,position.z)
	goblina.rotation.y=atan2(toward.x,toward.y)
	# A small cook fire with the others around it.
	var fire:=Vector3(0,0,-2.0)
	var wood:=_material(Color(0.24,0.15,0.08))
	for i in 4:
		var log_piece:=_box(Vector3(0.6,0.1,0.1),wood,self,fire+Vector3.UP*(_ground(fire)+0.08))
		log_piece.rotation.y=PI*i/4.0
	_cylinder(0.02,0.18,0.45,7,_material(Color(1.0,0.55,0.15),2.5),self,fire+Vector3.UP*(_ground(fire)+0.3))
	_light(Color(1.0,0.6,0.25),self,1.6)
	for i in CAMP_SIZE:
		var angle:=TAU*(i+0.5)/CAMP_SIZE
		var at:=fire+Vector3(cos(angle),0,sin(angle))*1.6
		at.y=_ground(at)
		var goblin:=Node3D.new()
		goblin.set_script(ALLY)
		goblin.name="CampGoblin%d" % i
		goblin.position=at
		add_child(goblin)
		goblin.setup(game)
		goblin.rotation.y=atan2(fire.x-at.x,fire.z-at.z)
		goblins.append(goblin)
	var label:=Label3D.new()
	label.billboard=BaseMaterial3D.BILLBOARD_ENABLED
	label.pixel_size=0.005
	label.font_size=32
	label.outline_size=8
	label.no_depth_test=true
	label.position.y=1.9
	label.text="Goblina"
	add_child(label)

## Living monsters near the camp.
func monsters()->Array:
	return game.enemies.mobs.filter(func(mob:Dictionary)->bool:
		return int(mob.hp)>0 and is_instance_valid(mob.body) and mob.body.global_position.distance_to(global_position)<TARGET_M
		).map(func(mob:Dictionary):return mob.body)

func trained_in(wanted:String)->bool:
	return wanted in game.CHAR_PROFILE.skills_for(game.player_character)

## Charisma bonus plus proficiency.
func modifier()->int:
	return game.CORE.modifier(game.CHAR_PROFILE.score(game.player_character,"CHA"))+game.CORE.proficiency_bonus(1)

## One goblin, two from +4, three from +6.
func willing()->int:
	return clampi(floori(modifier()/2.0),1,MOST)

func _use()->void:
	if monsters().is_empty():
		TALK.open(game,NAME,"\"Nothing left to fight round here. Sit, if you like. Don't touch the pot.\"",[["Leave."]])
		return
	var choices:Array=[]
	var known:=MAP.requirement_known(event_id())
	for wanted:String in SKILLS:
		if trained_in(wanted):choices.append(["Win her over  (%s)" % wanted,_ask.bind(wanted),true])
		elif known:choices.append(["Win her over  (needs the %s skill)" % wanted,_ask.bind(wanted),false])
	if choices.is_empty():choices.append(["Win her over  (you don't know how)",_ask.bind(""),false])
	choices.append(["Leave them to their dinner."])
	TALK.open(game,NAME,"\"That big one over there keeps stomping through our camp. Somebody should do something. Not us, though.\"",choices)

func _ask(wanted:String)->void:
	joined=willing()
	state="done"
	solved()
	var targets:=monsters()
	for i in joined:
		goblins[i].slot=i
		goblins[i].recruit(targets)
	var count:="One goblin grabs an axe" if joined==1 else "%d goblins grab their axes" % joined
	game.get_node("TalkBox").say(wanted,"%s\n\n\"Fine! Go on, you lot, before I change my mind.\"\n\n%s to fight beside you." % [PITCH[wanted],count],[["Let's go."]])

func _process(delta:float)->void:
	super(delta)
	# Recruits stay visible however far the fight carries them from the camp.
	if joined>0:visible=true
