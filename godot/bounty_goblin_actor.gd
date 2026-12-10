extends RefCounted
## Native supplied models/rigs/clips only. Reuses normal enemy AI and combat.
const MODELS=["res://assets/quest_creatures/ironclaw_queen.glb","res://assets/quest_creatures/razorclaw.glb"]
const NAMES=["Ironclaw Goblin Queen","Goblin Razorclaw"]
const COMBAT=preload("res://creature_combat_stats.gd")
const ACTIONS=preload("res://combat_action_rules.gd")
static func spawn(enemies:Node3D,variant:int,at:Vector3,slot:int)->CharacterBody3D:
	var model:Node3D=(load(MODELS[variant]) as PackedScene).instantiate()
	var rig:Skeleton3D=model.find_child("Skeleton3D",true,false) as Skeleton3D
	var anim:AnimationPlayer=model.find_child("AnimationPlayer",true,false) as AnimationPlayer
	if rig==null or rig.get_bone_count()!=28 or anim==null:
		model.free()
		push_error("STOP: supplied bounty goblin rig missing")
		return null
	for clip in ["Walking","Running","Triple_Combo_Attack"]:
		if not anim.has_animation(clip):
			model.free()
			push_error("STOP: supplied bounty goblin clip missing: "+clip)
			return null
	# Each instance owns loop settings; original imported resources stay intact.
	for library_name in anim.get_animation_library_list():
		var library:AnimationLibrary=anim.get_animation_library(library_name).duplicate(true)
		anim.remove_animation_library(library_name)
		anim.add_animation_library(library_name,library)
	anim.get_animation("Walking").loop_mode=Animation.LOOP_LINEAR
	anim.get_animation("Running").loop_mode=Animation.LOOP_LINEAR
	anim.get_animation("Triple_Combo_Attack").loop_mode=Animation.LOOP_NONE
	var body=CharacterBody3D.new()
	body.name="BountyGoblin%d" % slot
	body.collision_layer=2
	body.collision_mask=1|4 # layer 3: Eclipsed Wilds trees and rocks
	body.set_meta("bounty_slot",slot)
	enemies.add_child(body)
	body.position=at
	model.name="CharacterVisual"
	model.rotation.y=PI
	body.add_child(model)
	var collision=CollisionShape3D.new()
	var capsule=CapsuleShape3D.new()
	capsule.radius=0.26
	capsule.height=1.39
	collision.shape=capsule
	collision.position.y=capsule.height/2.0
	body.add_child(collision)
	var stats:Dictionary=COMBAT.get_monster("Goblin Warrior")
	stats["creature_type"]="humanoid"
	stats["attack_label"]="Claws"
	stats["attack_interval"]=ACTIONS.ROUND_SECONDS
	enemies.mobs.append({"body":body,"animator":anim,"layered":null,"kind":"Goblin Warrior",
		"native_bounty":true,"variant":variant,"variant_name":NAMES[variant],"race":"Goblin","subrace":"",
		"racial_profile":{},"weapon":"","stats":stats,"hp":7,"max_hp":7,"base_max_hp":7,
		"conditions":[],"actions":ACTIONS.initial(),"standing_left":0.0,"concentration":{},
		"grappling_player":false,"provoked":false,"attack_cooldown":1.0,"attack_anim":0.0,
		"hidden":false,"stealth_total":-1,"spotted_by_player":false,"player_detected":false,
		"awareness":"unaware","awareness_timer":0.0,"last_known":at,"search_cooldown":0.0,
		"visual_rest_position":model.position,"mobile_anim_sleeping":false,"mobile_anim_elapsed":0.0,
		"last_anim_state":"","direction":Vector3.ZERO,"timer":1.0,"speed":30.0*0.3048/6.0})
	animate(enemies.mobs.back(),"idle")
	return body

static func animate(mob:Dictionary,state:String)->void:
	var anim:AnimationPlayer=mob.animator
	if state!="attack" and str(mob.get("last_anim_state",""))==state:return
	mob["last_anim_state"]=state
	if state=="attack":
		anim.play("Triple_Combo_Attack")
	elif state=="walk":
		anim.play("Walking",0.15)
	else:
		# No idle clip was supplied. Hold an authored walking pose without adding
		# or substituting any skeleton/animation from a different character.
		anim.play("Walking")
		anim.seek(0.0,true)
		anim.pause()
