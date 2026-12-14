extends Node3D
## A friendly camp goblin. It idles at its camp until recruited, then stays near the player and
## attacks the monsters it was sent after once the fight has started. A recruit is one of the
## spawner's "decoys", so monsters fight back against it: hit points and AC of a Goblin Warrior.
## A copy of goblin_warrior.glb: release builds leave out every asset with "goblin" in its path.
const MODEL:="res://assets/wilds_people/camp_grunt.glb"
const SHARED:=preload("res://humanoid_shared_animations.gd")
const COMBAT:=preload("res://creature_combat_stats.gd")
const DATA:=preload("res://procedural_expedition_data.gd")
const DEATH:=preload("res://humanoid_death_animation.gd")
const ACTIONS:=preload("res://combat_action_rules.gd")
const HEIGHT:=1.22
const REACH_M:=1.9
const FOLLOW_M:=3.5
const IDLE:="Idle"
const WALK:="Movement_WalkMale_01_Standard"
const ATTACK:="Axe_Spin_Attack"
var game:Node3D
var anim:AnimationPlayer
var joined:=false
var targets:Array=[]
var home:=Vector3.ZERO
var cooldown:=0.0
var slot:=0
var speed:=1.5
var hp:=7
var max_hp:=7
var ac:=15
var model:Node3D

func setup(owner_game:Node3D)->void:
	game=owner_game
	var stats:Dictionary=COMBAT.get_monster("Goblin Warrior")
	hp=int(stats.hp)
	max_hp=hp
	ac=int(stats.ac)
	model=(load(MODEL) as PackedScene).instantiate() as Node3D
	add_child(model)
	var bounds:Vector2=game.enemies._bounds(model,Transform3D.IDENTITY)
	if bounds.y>bounds.x+0.01:
		model.scale*=HEIGHT/(bounds.y-bounds.x)
		model.position.y=-bounds.x*model.scale.y
	anim=SHARED.attach(model,true,false)
	preload("res://breathing_idle.gd").install(anim,model.find_child("Skeleton3D",true,false) as Skeleton3D,"Walking",0.0,true)
	speed=float(COMBAT.get_monster("Goblin Warrior").speed_ft)*0.3048/6.0
	home=global_position
	_play(IDLE)

func _play(clip:String)->void:
	if not is_instance_valid(anim) or not anim.has_animation(clip):return
	if anim.current_animation==clip and anim.is_playing():return
	anim.get_animation(clip).loop_mode=Animation.LOOP_NONE if clip==ATTACK else Animation.LOOP_LINEAR
	anim.play(clip,0.2)

func recruit(monsters:Array)->void:
	joined=true
	targets=monsters
	game.enemies.decoys.append(self)

func _exit_tree()->void:
	if is_instance_valid(game) and is_instance_valid(game.enemies):game.enemies.decoys.erase(self)

## A monster attacked this goblin.
func take_hit(damage:int,attacker:String,landed:bool)->void:
	if hp<=0:return
	if not landed or damage<=0:
		game._show_combat_notice("%s misses a goblin" % attacker)
		return
	hp=maxi(0,hp-damage)
	if hp>0:
		game._show_combat_notice("%s hits a goblin for %d (%d left)" % [attacker,damage,hp])
		return
	game._show_combat_notice("%s kills a goblin" % attacker)
	game.enemies.decoys.erase(self)
	if is_instance_valid(anim):anim.stop()
	if not DEATH.play(model):
		model.rotation.z=1.4
		model.position.y+=0.2

## The nearest monster left, and only once it has noticed the player or been hurt.
func _foe()->CharacterBody3D:
	var best:CharacterBody3D=null
	var near:=INF
	for body in targets:
		if not is_instance_valid(body) or not game.enemies.target_is_alive(body):continue
		var mob:Dictionary=game.enemies.mob_for_target(body)
		if not bool(mob.get("provoked",false)) and str(mob.get("awareness",""))!="detected":continue
		var distance:=global_position.distance_to(body.global_position)
		if distance<near:
			near=distance
			best=body
	return best

func any_left()->bool:
	return targets.any(func(body)->bool:return is_instance_valid(body) and game.enemies.target_is_alive(body))

func _face(way:Vector3)->void:
	if Vector2(way.x,way.z).length()>0.01:rotation.y=atan2(way.x,way.z)

func _walk(to:Vector3,delta:float)->void:
	var way:=to-global_position
	way.y=0.0
	var next:=global_position+way.normalized()*minf(speed*delta,way.length())
	next.y=DATA.height_at(next.x,next.z)
	global_position=next
	_face(way)
	_play(WALK)

func _process(delta:float)->void:
	if hp<=0 or not joined or not is_instance_valid(game) or not is_instance_valid(game.player):return
	# Paused, or a menu is open: monsters stand still, so the goblins do too.
	if game._simulation_blocked():return
	delta*=float(game.enemies.gameplay_speed)
	cooldown=maxf(0.0,cooldown-delta)
	if anim!=null and anim.current_animation==ATTACK and anim.is_playing():return
	var foe:=_foe() if game.player_hp>0 else null
	if foe!=null:
		var way:=foe.global_position-global_position
		# Each takes its own side of the monster.
		var spot:=foe.global_position+Vector3.RIGHT.rotated(Vector3.UP,TAU*slot/3.0)*(REACH_M*0.8)
		if Vector2(way.x,way.z).length()>REACH_M:
			_walk(spot,delta)
			return
		_face(way)
		if cooldown>0.0:
			_play(IDLE)
			return
		var stats:Dictionary=COMBAT.get_monster("Goblin Warrior")
		# One attack a round, like everything else.
		cooldown=ACTIONS.ROUND_SECONDS
		anim.stop()
		_play(ATTACK)
		game.enemies.ally_strike(foe,stats)
		return
	# Stay by the player while monsters remain; go home once they are dead.
	var goal:=home
	if any_left():
		goal=game.player.global_position+Vector3.BACK.rotated(Vector3.UP,(slot-1)*1.0)*2.2
		if global_position.distance_to(game.player.global_position)<FOLLOW_M:
			_play(IDLE)
			return
	if Vector2(goal.x-global_position.x,goal.z-global_position.z).length()>0.3:_walk(goal,delta)
	else:_play(IDLE)
