extends "res://encounter_person.gd"
## Someone lies hurt with a trap closed on their leg. Survival gets it off: they stand, thank you,
## walk away, and you earn Essence.
const BANK:=preload("res://hub_essence_bank.gd")
const REWARD:=15.0
## Model name -> what they say when you stop.
const LINES:={
	"clergyman":"Bless you for stopping. I was saying my prayers as I walked and never saw the thing.",
	"female_archer":"Don't laugh. I was watching the trees for game and stepped right in it.",
	"battle_wizard":"I can set a field on fire, but I can't get this wretched thing off without losing the foot.",
	"female_peasant_01":"Please... it's been biting into me since morning. I can't pull it apart.",
	"recurring_gob":"Well? Stop staring. Get this thing off my leg and I'll owe you.",
	"male_peasant_01":"Oh, thank goodness. My leg, friend. Somebody left this out for a bear.",
	"male_peasant_02":"Help me, would you? I only stepped off the path for a moment.",
	"male_peasant_03":"Careful, there may be more of them. This one has me good and tight.",
	"peasant_girl_2":"I was only gathering herbs... please, don't leave me out here.",
	"short_adventurer":"Of all the ways to go, it won't be to a rusty trap. Give me a hand?"}
const RISE:="Stand_Up3"
const RISE_SPEED:=1.6
var trap:Node3D
var chain:Node3D

func prompt()->String:return "Help the trapped %s" % called().to_lower()

func _build()->void:
	_person("Groan_Holding_Stomach_in_Sleep","\"Help! My leg!\"",1.2)
	trap=_trap()

## Keeps the trap on the left ankle, and pegs its chain into the ground the first time.
func _hold_leg()->void:
	var knee:=_bone("LeftLeg")
	var foot:=_bone("LeftFoot")
	var shin:=(foot-knee).normalized()
	if shin.length()<0.5:return
	var upright:=Vector3.UP if absf(shin.y)<0.98 else Vector3.RIGHT
	trap.global_transform=Transform3D(Basis.looking_at(shin,upright),knee.lerp(foot,0.88))
	if chain!=null:return
	chain=_peg_chain(to_local(trap.global_position),shin.cross(Vector3.UP).normalized())

func _use()->void:
	TALK.open(game,called(),str(LINES[who]),
		[skill_choice("Work the trap open",_examine),["I'll come back for you." if trained() else "I don't know how to get that off.",_leave]],_closed)

func _leave()->void:
	game.get_node("TalkBox").say(called(),"Then find someone who does. Please. I'm not going anywhere.",[["Hold on."]])

func _examine()->void:
	game.get_node("TalkBox").say("Survival","You have seen traps like this. You follow the chain to the peg, find the two springs, and put your weight on both at once. The jaws creak apart and you lift the leg clear.",
		[["Help them up",_free]])

func _free()->void:
	state="rising"
	trap.hide()
	if chain!=null:chain.hide()
	label.hide()
	solved()
	BANK.credit_gp(REWARD,"wilds trapped traveller")
	game.get_node("TalkBox").say(called(),"I can stand... I can walk. Thank you. Take this, you've earned it.\n\n(+%d Essence)" % int(REWARD),[["Safe travels."]])

## They get up once the talking is over.
func _closed()->void:
	if state!="rising":return
	game._show_combat_notice("+%d Essence" % int(REWARD))
	anim.play(RISE,0.5,RISE_SPEED)

func _process(delta:float)->void:
	super(delta)
	if not is_instance_valid(game) or not is_instance_valid(model):return
	if state=="closed":_hold_leg()
	elif state=="rising" and (anim.current_animation!=RISE or not anim.is_playing()):_set_off()
