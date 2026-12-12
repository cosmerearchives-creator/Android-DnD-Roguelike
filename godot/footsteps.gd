extends RefCounted
## Footsteps for the player, creatures and companions. The player's follow the walk and run
## animations (two footfalls per loop); everyone else's follow the ground they cover.
const SOUND:=preload("res://combat_sound.gd")
const VOICES:=preload("res://creature_voices.gd")
const HEAR_M:=14.0
const SNEAK_DB:=-13.0
const RUN_DB:=4.0
## kind -> [metres per step, sound ("" = the ground's own), loudness]
const CREATURES:={"Axe Ogre":[1.15,"heavy",9.0],"Boulder Ogre":[1.15,"heavy",9.0],"Skeleton Archer":[0.7,"bone",0.0],
	"Fire Beetle":[0.16,"skitter",-5.0],"Twig Blight":[0.4,"twig",-3.0],"Wolf":[0.5,"",-5.0],"Kobold":[0.45,"",-4.0],"Hobgoblin":[0.75,"",3.0]}

static func surface(game:Node,at:Vector3)->String:
	if bool(game.sewer_mode) and str(game.dungeon)=="sewer":return "water" if at.y< -0.1 else "stone"
	return "grass"

## Called every frame with what the player's body is doing.
static func player(game:Node,state:String)->void:
	if state not in ["walk","run","sneak"] or not game.player.is_on_floor() or game.player.velocity.length_squared()<0.05:
		game.player.set_meta("step_index",-1)
		return
	var beat:=0.0
	var anim:AnimationPlayer=game.origin_source_anim
	if is_instance_valid(anim) and anim.is_playing() and anim.current_animation in ["Walking","Running"]:
		beat=anim.current_animation_position/maxf(0.01,anim.current_animation_length)*2.0
	else:
		beat=Time.get_ticks_msec()/1000.0/(0.32 if state=="run" else 0.52)
	var index:=int(floorf(beat))
	if index==int(game.player.get_meta("step_index",-1)):return
	game.player.set_meta("step_index",index)
	if preload("res://more_spells.gd").silenced(game,game.player.global_position):return
	SOUND.play(game,"step",surface(game,game.player.global_position),SNEAK_DB if state=="sneak" else RUN_DB if state=="run" else 0.0)

## A creature or companion moved. `data` keeps its own running count.
static func moved(game:Node,data:Dictionary,at:Vector3,kind:String)->void:
	var before:Vector3=data.get("step_from",at)
	data["step_from"]=at
	var gone:=Vector2(at.x-before.x,at.z-before.z).length()
	if gone<0.0005 or gone>1.5:return
	var row:Array=CREATURES.get(kind,[0.7,"",-2.0])
	var covered:float=float(data.get("step_gone",0.0))+gone
	if covered<float(row[0]):
		data["step_gone"]=covered
		return
	data["step_gone"]=0.0
	if not is_instance_valid(game.player):return
	var away:float=at.distance_to(game.player.global_position)
	if away>HEAR_M or preload("res://more_spells.gd").silenced(game,at):return
	SOUND.play(game,"step",surface(game,at) if str(row[1])=="" else str(row[1]),float(row[2])-3.0-away*1.1)

## A creature has just noticed the player.
static func noticed(game:Node,kind:String,at:Vector3)->void:
	if not is_instance_valid(game.player) or preload("res://more_spells.gd").silenced(game,at):return
	SOUND.play(game,"notice",VOICES.voice_for(kind),-minf(14.0,at.distance_to(game.player.global_position)*0.6))
