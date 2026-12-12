extends RefCounted
## Who lives in the Old Sewers, and where. Positions are in the concept
## picture's pixels, the same as sewer_level.gd. They use the normal enemy AI
## and combat: they hold their spot until they see or are hit by the player.
const SEWER:=preload("res://sewer_level.gd")
const COMBAT:=preload("res://creature_combat_stats.gd")
const ACTIONS:=preload("res://combat_action_rules.gd")
const KOBOLD_CLIPS:=preload("res://kobold_animations.gd")
const MODELS:={"Kobold":"res://assets/kobold/kobold.glb","Hobgoblin":"res://assets/sewer_boss/hob_boss.glb",
	"Axe Ogre":"res://assets/ogres/axe_ogre_playable.scn","Boulder Ogre":"res://assets/ogres/boulder_ogre_playable.scn"}
const CLIPS:={
	"Kobold":{"idle":"Idle","walk":"Walk","attack":"Attack"},
	"Hobgoblin":{"idle":"Idle","walk":"Walking","attack":"Shield_Push_Left"},
	"Axe Ogre":{"idle":"Idle","walk":"Walk","attack":"Attack"},
	"Boulder Ogre":{"idle":"Idle","walk":"Walk","attack":"Attack","throw":"Throw"}}
const THROW_SECONDS:=3.0
const LARGE:=["Axe Ogre","Boulder Ogre"]
const SPAWNS:=[
	# Top path: three, spread out.
	["Kobold",600,222],["Kobold",810,110],["Kobold",1070,272],
	# Middle passage: four in a bunch.
	["Kobold",885,448],["Kobold",900,470],["Kobold",925,447],["Kobold",942,468],
	# Bottom path: four, spread out.
	["Kobold",440,626],["Kobold",668,770],["Kobold",862,826],["Kobold",1062,666],
	# The round chamber: the hobgoblin and his three.
	["Hobgoblin",1505,452],["Kobold",1445,390],["Kobold",1445,516],["Kobold",1548,396],
]
static var _kobold_library:AnimationLibrary

static func populate(enemies:Node3D,floor_number:int=1)->int:
	var made:=0
	var list:Array=SPAWNS if floor_number!=2 else SEWER.FLOOR2.SPAWNS
	for i in list.size():
		var row:Array=list[i]
		if spawn(enemies,row[0],SEWER.spot(row[1],row[2],0.05),i)!=null:made+=1
		# Floor 1 holds twice the kobolds: each one has a twin standing beside it.
		if floor_number==1 and row[0]=="Kobold":
			var side:float=22.0 if i%2==0 else -22.0
			if spawn(enemies,"Kobold",SEWER.spot(float(row[1])+side,float(row[2])+16.0,0.05),i+100)!=null:made+=1
	return made

## Eclipsed Wilds test encounter: fixed spots in view of the landing, beyond each ogre's
## notice range. (Random placement comes later.) [kind, x, z, facing the landing]
const WILDS_OGRES:=[["Axe Ogre",-14.0,-9.0],["Boulder Ogre",16.0,-25.0]]

static func spawn_wilds_ogres(enemies:Node3D)->int:
	var made:=0
	for i in WILDS_OGRES.size():
		var row:Array=WILDS_OGRES[i]
		var ground:float=preload("res://procedural_expedition_data.gd").height_at(float(row[1]),float(row[2]))
		var body:=spawn(enemies,str(row[0]),Vector3(float(row[1]),ground+0.3,float(row[2])),i)
		if body!=null:
			body.rotation.y=atan2(-float(row[1]),9.5-float(row[2]))+PI
			made+=1
	return made

static func _animations(kind:String,model:Node3D)->AnimationPlayer:
	if kind=="Kobold":
		# Generated once, then shared by every kobold.
		if _kobold_library==null:
			var first:AnimationPlayer=KOBOLD_CLIPS.install(model)
			if first!=null:_kobold_library=first.get_animation_library("")
			return first
		var player:=AnimationPlayer.new()
		player.name="KoboldAnimations"
		model.add_child(player)
		player.root_node=player.get_path_to(model)
		player.add_animation_library("",_kobold_library)
		return player
	var anim:=model.find_child("AnimationPlayer",true,false) as AnimationPlayer
	if anim==null:return null
	# Own copy of the loop settings; the imported file stays as it is.
	var library:AnimationLibrary=anim.get_animation_library("").duplicate(true)
	anim.remove_animation_library("")
	anim.add_animation_library("",library)
	for state in ["idle","walk"]:
		if anim.has_animation(CLIPS[kind][state]):anim.get_animation(CLIPS[kind][state]).loop_mode=Animation.LOOP_LINEAR
	anim.get_animation(CLIPS[kind].attack).loop_mode=Animation.LOOP_NONE
	return anim

static func spawn(enemies:Node3D,kind:String,at:Vector3,slot:int)->CharacterBody3D:
	var model:Node3D=(load(MODELS[kind]) as PackedScene).instantiate()
	var anim:AnimationPlayer=_animations(kind,model)
	if anim==null or not anim.has_animation(CLIPS[kind].attack):
		model.free()
		push_error("STOP: sewer enemy animations missing for "+kind)
		return null
	var stats:Dictionary=COMBAT.get_monster(kind)
	var body:=CharacterBody3D.new()
	body.name="Sewer%s%d" % [kind,slot]
	body.collision_layer=2
	body.collision_mask=1|4
	enemies.add_child(body)
	body.position=at
	body.rotation.y=PI/2.0 # facing back toward the entrance
	model.name="CharacterVisual"
	model.rotation.y=PI
	body.add_child(model)
	var capsule:=CapsuleShape3D.new()
	capsule.radius=0.26 if kind=="Kobold" else 0.7 if kind in LARGE else 0.38
	capsule.height=0.9 if kind=="Kobold" else 2.9 if kind in LARGE else 1.85
	var collision:=CollisionShape3D.new()
	collision.shape=capsule
	collision.position.y=capsule.height/2.0
	body.add_child(collision)
	var hp:=int(stats.hp)
	# "native_bounty" gives guard behaviour: no wandering and no despawning.
	enemies.mobs.append({"body":body,"animator":anim,"layered":null,"kind":kind,
		"native_bounty":true,"sewer_clips":CLIPS[kind],"race":kind,"subrace":"",
		"racial_profile":{},"weapon":"","stats":stats,"hp":hp,"max_hp":hp,"base_max_hp":hp,
		"conditions":[],"actions":ACTIONS.initial(),"standing_left":0.0,"concentration":{},
		"grappling_player":false,"provoked":false,"attack_cooldown":1.0,"attack_anim":0.0,
		"hidden":false,"stealth_total":-1,"spotted_by_player":false,"player_detected":false,
		"awareness":"unaware","awareness_timer":0.0,"last_known":at,"search_cooldown":0.0,
		"visual_rest_position":model.position,"mobile_anim_sleeping":false,"mobile_anim_elapsed":0.0,
		"last_anim_state":"","direction":Vector3.ZERO,"timer":1.0,
		"speed":float(stats.speed_ft)*0.3048/6.0})
	animate(enemies.mobs.back(),"idle")
	return body

static func animate(mob:Dictionary,state:String)->void:
	var anim:AnimationPlayer=mob.animator
	if not is_instance_valid(anim):return
	if state!="attack" and state!="throw" and str(mob.get("last_anim_state",""))==state:return
	mob["last_anim_state"]=state
	var clip:String=mob.sewer_clips.get(state,mob.sewer_clips.idle)
	if state=="throw":
		# The whole pick-up-and-throw takes THROW_SECONDS.
		anim.stop()
		anim.play(clip,-1.0,anim.get_animation(clip).length/THROW_SECONDS)
	elif state=="attack":
		# Fit a long swing into the creature's attack interval.
		var interval:float=float(mob.stats.get("attack_interval",1.5))
		anim.stop()
		anim.play(clip,-1.0,maxf(1.0,anim.get_animation(clip).length/interval))
	else:anim.play(clip,0.15)
