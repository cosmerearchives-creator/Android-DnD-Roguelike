extends Node3D
## The guard archer found hurt in the Old Sewers. Helped up with the Medicine skill he follows
## the player and fights with his bow; brought out alive he lives in town from then on.
## If he falls, or is left behind, he is lying somewhere down there again on the next visit.
const MODEL:="res://assets/wounded_archer/wounded_archer_playable.scn"
const SEWER:=preload("res://sewer_level.gd")
const SPAWNS:=preload("res://sewer_enemies.gd").SPAWNS
const STORY:=preload("res://story_progress.gd")
const TALK:=preload("res://talk_box.gd")
const FOOTSTEPS:=preload("res://footsteps.gd")
const SOUND:=preload("res://combat_sound.gd")
const SAVED_FLAG:="archer_rescued"
const HP_KEY:="archer_hp" # his hit points while he is travelling with the player between levels
const NAME:="Wounded Archer"
const TOWN_NAME:="Rescued Archer"
const CLIPS:={"hurt":"Groan_Holding_Stomach_in_Sleep","rise":"Stand_Up3","idle":"Idle_4","talk":"Talk_with_Left_Hand_on_Hip","walk":"Walking","run":"Running","shoot":"Archery_Shot_1"}
## A 2014 Scout: Armor Class 13, 16 hit points, two longbow shots each round.
const MAX_HP:=16
const AC:=13
const SHOT:={"attack_bonus":4,"damage_dice":1,"damage_sides":8,"damage_bonus":2,"attack_type":"piercing","melee":false,"conditions":[],"weapon":"Longbow"}
const SHOT_SECONDS:=3.0
const RELEASE_SECONDS:=0.55
const RANGE_M:=18.0
const TALK_M:=2.8
const WITH_YOU_M:=12.0
const SIZE:=1.12
var game:Node
var state:="hurt" # hurt, rising, follow, fallen, town
var hp:=MAX_HP
var ac:=AC
var anim:AnimationPlayer
var label:Label3D
var trail:Array[Vector3]=[]
var steps:={}
var shot_wait:=0.0
var release:=-1.0
var aim:CharacterBody3D
var arrow:MeshInstance3D
var arrow_target:CharacterBody3D
var groan_wait:=0.0

static func rescued()->bool:
	return STORY.flag(SAVED_FLAG)

static func find(owner_game:Node)->Node3D:
	return owner_game.get_node_or_null("WoundedArcher") as Node3D

## Puts him where he belongs for this level (or in town). Returns null when he is not here.
static func place(owner_game:Node,floor_number:int=1,rng:RandomNumberGenerator=null)->Node3D:
	if owner_game.hub_mode:
		return _make(owner_game,"town",_town_spot()) if rescued() else null
	if not owner_game.sewer_mode or owner_game.dungeon!="sewer" or rescued():return null
	if floor_number==1:
		var spot:Vector3=random_spot(owner_game.get_node("SewerLevel"),rng)
		return _make(owner_game,"hurt",Transform3D(Basis(Vector3.UP,randf()*TAU),spot)) if spot!=Vector3.INF else null
	var carried:int=int(STORY.value(HP_KEY,0))
	if carried<=0:return null
	var made:=_make(owner_game,"follow",Transform3D(Basis.IDENTITY,owner_game.player.global_position+Vector3(0.8,0.0,0.8)))
	made.hp=carried
	made._refresh_label()
	return made

## A dry, open spot in the half of the level nearest the entrance, away from where creatures stand.
static func random_spot(level:Node,rng:RandomNumberGenerator=null)->Vector3:
	var dice:=rng
	if dice==null:
		dice=RandomNumberGenerator.new()
		dice.randomize()
	var open:Array[Vector3]=[]
	for cell in level._walk:
		if level._walk[cell]!=0:continue
		var at:=Vector3(cell.x+0.5,0.05,cell.y+0.5)
		var picture_x:float=at.x*SEWER.PPM+SEWER.CENTRE.x
		if picture_x>SEWER.CENTRE.x or picture_x<230.0:continue
		var roomy:=true
		for dx in range(-1,2):
			for dz in range(-1,2):
				if level._walk.get(Vector2i(cell.x+dx,cell.y+dz),1)!=0:roomy=false
		if not roomy:continue
		for row in SPAWNS:
			if SEWER.spot(row[1],row[2]).distance_to(at)<6.0:roomy=false;break
		if roomy:open.append(at)
	return open[dice.randi_range(0,open.size()-1)] if not open.is_empty() else Vector3.INF

## Beside the path from the portal, or wherever a marker named RescuedArcher has been put.
static func _town_spot()->Transform3D:
	return preload("res://hub_layout.gd").archer()

static func _make(owner_game:Node,as_state:String,at:Transform3D)->Node3D:
	var made:=Node3D.new()
	made.set_script(load("res://wounded_archer.gd"))
	made.name="WoundedArcher"
	made.game=owner_game
	made.state=as_state
	owner_game.add_child(made)
	made.global_transform=at
	return made

func _ready()->void:
	var model:Node3D=(load(MODEL) as PackedScene).instantiate()
	model.name="CharacterVisual"
	model.scale=Vector3.ONE*SIZE
	add_child(model)
	anim=model.find_child("AnimationPlayer",true,false) as AnimationPlayer
	label=Label3D.new()
	label.billboard=BaseMaterial3D.BILLBOARD_ENABLED
	label.pixel_size=0.005
	label.font_size=32
	label.outline_size=8
	label.no_depth_test=true
	label.position.y=2.15
	add_child(label)
	if state=="follow":_join()
	_play(CLIPS.hurt if state=="hurt" else CLIPS.idle,0.0)
	_refresh_label()

func _exit_tree()->void:
	if is_instance_valid(game) and is_instance_valid(game.enemies):game.enemies.decoys.erase(self)
	if is_instance_valid(arrow):arrow.queue_free()

func _refresh_label()->void:
	label.visible=state!="rising"
	match state:
		"hurt":label.text="\"Can you give me a hand?\""
		"follow":label.text="Archer %d/%d" % [hp,MAX_HP]
		"fallen":label.text=""
		"town":label.text=TOWN_NAME

func _play(clip:String,blend:float=0.2)->void:
	if anim.current_animation!=clip or not anim.is_playing():anim.play(clip,blend)

func _face(at:Vector3,weight:float=1.0)->void:
	var way:=at-global_position
	if Vector2(way.x,way.z).length()>0.05:rotation.y=lerp_angle(rotation.y,atan2(way.x,way.z),weight)

# ---- Talking ----
func can_talk()->bool:
	return state in ["hurt","town"] and is_instance_valid(game.player) and global_position.distance_to(game.player.global_position)<=TALK_M

func prompt()->String:
	return "Help the wounded archer" if state=="hurt" else "Talk to the archer"

func talk()->void:
	if not can_talk() or TALK.is_open(game):return
	game.stick=Vector2.ZERO
	# The game is paused while talking, but he keeps moving.
	anim.process_mode=Node.PROCESS_MODE_ALWAYS
	if state=="town":
		_face(game.player.global_position)
		_play(CLIPS.talk)
		TALK.open(game,TOWN_NAME,"It's you! I'd have died down there if you hadn't come along. Thank you for saving me.",
			[["Glad you made it out."]],_stop_talking)
		return
	var trained:bool="Medicine" in game.CHAR_PROFILE.skills_for(game.player_character)
	TALK.open(game,NAME,"Nngh... you there. Can you give me a hand? It's my stomach. I can't get up.",
		[["Find out what is wrong  (Medicine)" if trained else "Find out what is wrong  (needs the Medicine skill)",_examine,trained],
		["I don't know how to treat this." if not trained else "I'll come back for you.",_leave]],_stop_talking)

func _stop_talking()->void:
	anim.process_mode=Node.PROCESS_MODE_INHERIT
	if state=="town":_play(CLIPS.idle)

func _leave()->void:
	var box:=game.get_node("TalkBox")
	box.say(NAME,"Please... if you know anyone who understands medicine, send them. I'm not going anywhere.",[["Hold on."]])

func _examine()->void:
	var box:=game.get_node("TalkBox")
	box.say("Medicine","You press carefully around his stomach. A kobold's blade went in, but not deep. The real trouble is the sewer water: the cut has gone bad, and the fever is what keeps him down.\n\nYou wash it out, pack it with herbs and bind it tight.",
		[["Help him to his feet",_help_up]])

func _help_up()->void:
	var box:=game.get_node("TalkBox")
	box.say(NAME,"The burning's stopped... I think I can stand. I'm not staying down here alone. Let me come with you. I can still draw a bow.",[["Stay close to me.",_rise]])

func _rise()->void:
	state="rising"
	_refresh_label()
	anim.process_mode=Node.PROCESS_MODE_INHERIT
	_play(CLIPS.rise,0.5)

func _join()->void:
	state="follow"
	if is_instance_valid(game.enemies) and self not in game.enemies.decoys:game.enemies.decoys.append(self)
	trail.clear()

# ---- Getting home ----
func with_player()->bool:
	return state=="follow" and hp>0 and global_position.distance_to(game.player.global_position)<=WITH_YOU_M

# ---- Fighting ----
## A hostile creature attacked him (same call as the artificer's companions).
func take_hit(damage:int,attacker:String,landed:bool)->void:
	if state!="follow":return
	if not landed or damage<=0:
		game._show_combat_notice("%s misses the archer" % attacker)
		return
	hp=maxi(0,hp-damage)
	_refresh_label()
	if hp>0:
		game._show_combat_notice("%s hits the archer for %d (%d left)" % [attacker,damage,hp])
		return
	state="fallen"
	game.enemies.decoys.erase(self)
	_refresh_label()
	game._show_combat_notice("The archer has fallen")
	# He sinks back down the way he got up.
	anim.play(CLIPS.rise,0.15,-2.6,true)

func _target()->CharacterBody3D:
	var best:CharacterBody3D=null
	var nearest:=RANGE_M
	for mob in game.enemies.mobs:
		# He only shoots what is already after the two of you; he starts no fights.
		if int(mob.get("hp",0))<=0 or str(mob.get("awareness",""))!="detected" and not bool(mob.get("provoked",false)):continue
		var body:CharacterBody3D=mob.body
		if not is_instance_valid(body):continue
		var away:=global_position.distance_to(body.global_position)
		if away>=nearest or not _clear_shot(body):continue
		nearest=away
		best=body
	return best

func _clear_shot(body:CharacterBody3D)->bool:
	var ray:=PhysicsRayQueryParameters3D.create(global_position+Vector3.UP*1.3,body.global_position+Vector3.UP*0.7,1)
	ray.exclude=[game.player.get_rid(),body.get_rid()]
	return game.get_world_3d().direct_space_state.intersect_ray(ray).is_empty()

func _loose()->void:
	if not is_instance_valid(aim) or not game.enemies.target_is_alive(aim):return
	SOUND.swing(game,"piercing",true)
	arrow=MeshInstance3D.new()
	var shaft:=CylinderMesh.new()
	shaft.top_radius=0.015
	shaft.bottom_radius=0.015
	shaft.height=0.9
	arrow.mesh=shaft
	var wood:=StandardMaterial3D.new()
	wood.albedo_color=Color(0.55,0.42,0.28)
	arrow.material_override=wood
	game.add_child(arrow)
	arrow.global_position=global_position+Vector3.UP*1.35+global_transform.basis.z*0.5
	arrow_target=aim

func _fly(delta:float)->void:
	if not is_instance_valid(arrow):return
	if not is_instance_valid(arrow_target) or not game.enemies.target_is_alive(arrow_target):
		arrow.queue_free()
		return
	var way:Vector3=arrow_target.global_position+Vector3.UP*0.7-arrow.global_position
	var reach:float=26.0*delta
	if way.length()>maxf(reach,0.4):
		arrow.global_transform.basis=Basis(Quaternion(Vector3.UP,way.normalized()))
		arrow.global_position+=way.normalized()*reach
		return
	arrow.queue_free()
	var result:Dictionary=game.enemies.damage_target(arrow_target,SHOT.duplicate())
	game._show_combat_notice("The archer hits for %d" % int(result.get("damage",0)) if bool(result.get("hit",false)) else "The archer misses")

# ---- Every frame ----
func _process(delta:float)->void:
	if not is_instance_valid(game) or not is_instance_valid(game.player):return
	match state:
		"hurt":
			groan_wait-=delta
			if groan_wait<=0.0:
				groan_wait=randf_range(4.5,7.5)
				var away:float=global_position.distance_to(game.player.global_position)
				if away<16.0:SOUND.play(game,"notice","Groan",-4.0-away*0.9)
		"rising":
			if anim.current_animation!=CLIPS.rise or not anim.is_playing():
				_join()
				_refresh_label()
				_play(CLIPS.idle)
		"fallen":
			if not anim.is_playing() and anim.assigned_animation==CLIPS.rise:
				anim.play(CLIPS.hurt,0.4)
				anim.seek(0.1,true)
				anim.speed_scale=0.0
		"follow":_follow(delta)
	_fly(delta)

func _follow(delta:float)->void:
	if game.player_hp<=0:
		_play(CLIPS.idle)
		return
	_drop_crumb()
	var pace:float=delta*float(game.enemies.gameplay_speed)
	shot_wait=maxf(0.0,shot_wait-pace)
	if release>=0.0:
		release-=pace
		if is_instance_valid(aim):_face(aim.global_position,0.3)
		if release<0.0:_loose()
		return
	if anim.current_animation==CLIPS.shoot and anim.is_playing():return
	var behind:float=_distance_behind()
	if behind<WITH_YOU_M:
		var foe:=_target()
		if foe!=null:
			_face(foe.global_position,0.25)
			if shot_wait<=0.0:
				aim=foe
				shot_wait=SHOT_SECONDS
				release=RELEASE_SECONDS
				anim.play(CLIPS.shoot,0.12)
			else:_play(CLIPS.idle)
			return
	_walk(delta,behind)

## He walks exactly where the player walked, so he never runs into a wall.
func _drop_crumb()->void:
	var at:Vector3=game.player.global_position
	if trail.is_empty() or trail.back().distance_to(at)>0.5:trail.append(at)

func _distance_behind()->float:
	var total:=0.0
	var from:=global_position
	for crumb in trail:
		total+=from.distance_to(crumb)
		from=crumb
	return total

func _walk(delta:float,behind:float)->void:
	while trail.size()>1 and global_position.distance_to(trail[0])<0.3:trail.pop_front()
	if behind<2.2 or trail.is_empty():
		_play(CLIPS.idle)
		return
	var running:bool=behind>5.0
	var speed:float=maxf(3.4,game.player.velocity.length()*1.15) if running else maxf(1.5,minf(game.player.velocity.length(),3.0))
	var left:=speed*delta
	while left>0.0 and not trail.is_empty():
		var way:=trail[0]-global_position
		if way.length()>left:
			global_position+=way.normalized()*left
			break
		left-=way.length()
		global_position=trail[0]
		if trail.size()==1:break
		trail.pop_front()
	_face(trail[0] if not trail.is_empty() else game.player.global_position,minf(1.0,delta*9.0))
	_play(CLIPS.run if speed>2.6 else CLIPS.walk)
	FOOTSTEPS.moved(game,steps,global_position,"Archer")
