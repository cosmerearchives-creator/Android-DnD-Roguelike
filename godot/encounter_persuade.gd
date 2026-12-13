extends "res://encounter_person.gd"
## Someone who should not be out here. Talk them into going back: a commoner listens to anyone
## trained in Persuasion, clergy also want Charisma 12, seasoned adventurers Charisma 16.
const CHARISMA_NEEDED:={"commoner":0,"clergy":12,"adventurer":16}
## Model name -> why they are here, and what they say when they give in.
const LINES:={
	"female_peasant_01":["I'm not doing any harm. The berries grow thick out here.","...You're right. Berries are no good to me if I'm dead. I'll go back."],
	"male_peasant_01":["Sixty years I've walked wherever I pleased. Why stop now?","Hm. My old legs wouldn't outrun much, would they? Home it is."],
	"male_peasant_02":["Good wood out here, and nobody else cutting it.","Nobody else cutting it for a reason, eh? All right, I'm going."],
	"male_peasant_03":["Just passing through. I'm sure it's quicker this way.","Quicker to the grave, the way you tell it. I'll take the long road."],
	"peasant_girl_2":["I can't go back yet. My mother needs these herbs.","She needs me more than the herbs. Thank you. I'll go home."],
	"clergyman":["I was called to pray over this cursed ground. I will not abandon my vigil.","Perhaps I can pray just as well from somewhere with walls. You argue kindly. I will return."],
	"female_archer":["Go back? I've tracked something big for two days.","You make a fair case. It can wait until I have friends with me."],
	"battle_wizard":["Run along. I have survived far worse than this place.","Nobody has talked me out of anything in years. Very well. You've earned that much."],
	"short_adventurer":["I didn't sharpen this sword to sit by a fire.","Ha! Fine. The monsters can keep until tomorrow."],
	"recurring_gob":["Go back? And let you have all the good loot?","Ugh, you're annoyingly convincing. Fine. This time."]}

func prompt()->String:return "Talk to the %s" % called().to_lower()

func _build()->void:
	_person("Idle_4","",2.25)

func charisma_needed()->int:
	return int(CHARISMA_NEEDED[kind()])

## The persuading answer: hidden skill until learned, then Charisma on top.
func _persuasion_choice()->Array:
	var words:="Convince them to head back"
	var needed:=charisma_needed()
	if trained() and needed>0 and game.CHAR_PROFILE.score(game.player_character,"CHA")<needed:
		return ["%s  (Persuasion, needs Charisma %d)" % [words,needed],_persuade,false]
	return skill_choice(words,_persuade)

func _use()->void:
	model.rotation.y=atan2(game.player.global_position.x-global_position.x,game.player.global_position.z-global_position.z)
	# The game is paused while talking, but they keep moving.
	anim.process_mode=Node.PROCESS_MODE_ALWAYS
	anim.play("Talk_with_Left_Hand_on_Hip",0.3)
	TALK.open(game,called(),str(LINES[who][0]),[_persuasion_choice(),["Suit yourself."]],_closed)

func _persuade()->void:
	state="agreed"
	solved()
	game.get_node("TalkBox").say(called(),str(LINES[who][1]),[["Safe travels."]])

func _closed()->void:
	if state=="agreed":
		_set_off()
		return
	anim.process_mode=Node.PROCESS_MODE_INHERIT
	anim.play("Idle_4",0.3)
