extends Node
## Existing player behavior extracted without changing world tick order.
var game:Node3D
const HUB_LAYOUT=preload("res://hub_layout.gd")

func _ready()->void:
	game=get_parent()

func _step_up_portal(motion:Vector3)->void:
	if motion.length_squared()<0.000001 or game.player.velocity.y>0.0:return
	# All around the platform, wherever the portal has been placed.
	var center:Vector3=HUB_LAYOUT.place("Portal").origin
	if Vector2(game.player.position.x-center.x,game.player.position.z-center.z).length()>7.2:return
	var blocked:=KinematicCollision3D.new()
	if not game.player.test_move(game.player.global_transform,motion,blocked):return
	var lift=Vector3.UP*0.31
	if game.player.test_move(game.player.global_transform,lift):return
	var raised=game.player.global_transform
	raised.origin+=lift
	if game.player.test_move(raised,motion):return
	raised.origin+=motion
	# Probe the tread in front of the capsule, not its rounded lower edge.
	# A rounded-edge sweep returns a wall-like normal before reaching the tread.
	# Look straight into the edge being touched, so a slanted approach still
	# finds the tread.
	var into:Vector3=-blocked.get_normal()
	into.y=0.0
	if into.length_squared()<0.01:into=motion
	var ahead:Vector3=game.player.global_position+into.normalized()*0.34
	var ray=PhysicsRayQueryParameters3D.create(ahead+Vector3.UP*0.31,ahead-Vector3.UP*0.02,1)
	ray.exclude=[game.player.get_rid()]
	var contact=game.get_world_3d().direct_space_state.intersect_ray(ray)
	if contact.is_empty() or (contact.normal as Vector3).dot(Vector3.UP)<0.7:return
	var height:float=contact.position.y-game.player.global_position.y
	if height>0.005 and height<=0.305:
		game.player.global_position.y+=height+0.001

func _sync_crouch_stance()->void:
	game.sneaking=game.manual_crouch or game.player_hidden
	if is_instance_valid(game.hud):
		game.hud.toggles["Crouch"]=game.sneaking
		game.hud.queue_redraw()

## Moving against the direction the character is looking (backpedalling, or
## running away from a locked target) halves speed. Attacking never changes it.
const BACKPEDAL_DOT:=-0.3
const BACKPEDAL_FACTOR:=0.5

func _look_vector()->Vector3:
	if is_instance_valid(game.locked_target) and game.lock_enabled:
		var toward:Vector3=game.locked_target.global_position-game.player.global_position
		toward.y=0.0
		if toward.length_squared()>0.001:return toward.normalized()
	if game.pc_mode or game.first_person:
		return Vector3(0,0,-1).rotated(Vector3.UP,game.camera_yaw)
	return Vector3.ZERO

func move_player(dt:float,time_delta:float)->Dictionary:
	var input_stick= game.stick
	if game.pc_mode:
		input_stick = Vector2(float(Input.is_key_pressed(KEY_D))-float(Input.is_key_pressed(KEY_A)),
			float(Input.is_key_pressed(KEY_S))-float(Input.is_key_pressed(KEY_W))).limit_length()
	if game.player_hp<=0 or is_instance_valid(game.inventory_panel) or (is_instance_valid(game.menu_panel) and game.menu_panel.visible):
		input_stick = Vector2.ZERO
	var direction= Vector3(input_stick.x,0,input_stick.y).rotated(Vector3.UP,game.camera_yaw if game.pc_mode or game.first_person else game.yaw)
	# On PC, Shift spends the Dash action instead of sprinting for free.
	var stick_running= false if game.pc_mode else game.stick.length() >= game.RUN_STICK_THRESHOLD
	var is_running= (game.running or stick_running) and not game.sneaking and not game.CONDITIONS.has_condition(game.player_conditions,"prone")
	var vertical= game.player.velocity.y
	if game.player.is_on_floor() and vertical<=0.0:game.empowered_jump_in_flight=false
	var speed_multiplier= game.SNEAK_SPEED_FACTOR if game.sneaking and not game.CONDITIONS.has_condition(game.player_conditions,"prone") else 2.0 if is_running else 1.0
	var speed_ft:int=int(game.player_racial_profile.get("speed_ft",30))-game.player_speed_penalty_ft
	if game.class_effect_active("Longstrider"):speed_ft+=10
	speed_ft+=preload("res://artificer_features.gd").speed_bonus_ft(game)
	# Monk Unarmored Movement (level 2): +10 ft without armor or a shield.
	if game._hero_class=="Monk" and int(game.player_character.get("level",1))>=2:
		var kit=game.INVENTORY.new()
		if kit.equipped_id("Body")=="" and not str(kit.equipped_id("Off Hand")).contains("shield") and not str(kit.equipped_id("Off Hand")).contains("aegis"):speed_ft+=10
	var walking_speed:float=float(speed_ft)*game.FOOT/6.0
	walking_speed*=game.grease_movement_factor(game.player.global_position)
	walking_speed*=game.CONDITIONS.movement_factor(game.player_conditions,game.player_actions,game.CONDITIONS.has_condition(game.player_conditions,"prone"))
	if is_instance_valid(game.player_grappled_enemy):
		walking_speed*=game.ACTIONS.dragged_speed_factor(game._player_size(),str(game.enemies.get_target_stats(game.player_grappled_enemy).get("size","Medium")))
	if game.player_stand_left>0.0:walking_speed=0.0
	# Frightened creatures cannot voluntarily approach the particular source.
	if game.CONDITIONS.has_condition(game.player_conditions,"frightened") and is_instance_valid(game.enemies):
		for fear in game.CONDITIONS.sources(game.player_conditions,"frightened"):
			var source_id:String=str(fear.get("source",""))
			if not source_id.begins_with("enemy:"):continue
			for mob in game.enemies.mobs:
				var creature:CharacterBody3D=mob.get("body",null)
				if not is_instance_valid(creature) or str(creature.get_instance_id())!=source_id.trim_prefix("enemy:"):continue
				var towards:Vector3=creature.global_position-game.player.global_position
				towards.y=0.0
				if direction.dot(towards)>0.0:direction=Vector3.ZERO
	if game.empowered_jump_in_flight:speed_multiplier*=sqrt(3.0)
	# Thief, Second-Story Work (level 3): running jumps carry a Dexterity modifier further.
	if game._hero_class=="Rogue" and int(game.player_character.get("level",1))>=3 and str(game.player_character.get("subclass","")).begins_with("Thief") and is_instance_valid(game.player) and not game.player.is_on_floor():
		speed_multiplier*=1.0+0.15*maxi(0,game.CORE.modifier(int(game.player_character.get("scores",{}).get("DEX",10))))
	var look:Vector3=_look_vector()
	if direction.length_squared()>0.01 and look!=Vector3.ZERO and direction.normalized().dot(look)<BACKPEDAL_DOT:
		walking_speed*=BACKPEDAL_FACTOR
	game.player.velocity.x = direction.x * walking_speed * speed_multiplier
	game.player.velocity.z = direction.z * walking_speed * speed_multiplier
	game.player.velocity.y = -0.5 if game.player.is_on_floor() and vertical <= 0.0 else vertical - 9.8*dt
	var before_step:Vector3=game.player.global_position
	if game.hub_mode:game._step_up_portal(direction*walking_speed*speed_multiplier*dt)
	game.player.move_and_slide()
	var dashing:bool=float(game.player_actions.get("dash",0.0))>0.0 and not game.sneaking
	var shown_running:bool=is_running or dashing
	if is_instance_valid(game.enemies) and time_delta>0.0:
		game._footstep_noise_elapsed+=dt
		if direction.length_squared()>0.02 and game._footstep_noise_elapsed>=0.7:
			game._footstep_noise_elapsed=0.0
			game.enemies.register_player_noise("sneak" if game.sneaking else "run" if shown_running else "walk")
	if is_instance_valid(game.enemies):
		game.enemies.resolve_player_movement(before_step,game.player.global_position,
			float(game.player_actions.get("disengage",0.0))>0.0)
	if is_instance_valid(game.player_grappled_enemy) and is_instance_valid(game.enemies):
		var gap:Vector3=game.player.global_position-game.player_grappled_enemy.global_position
		gap.y=0.0
		if gap.length()>4.5*game.FOOT:
			game.player_grappled_enemy.move_and_collide(gap.normalized()*(gap.length()-4.5*game.FOOT))
	return {"direction":direction,"is_running":shown_running}

func animate_player(dt:float,direction:Vector3,is_running:bool)->void:
	var look_at_target= is_instance_valid(game.locked_target) and game.lock_enabled
	if look_at_target:
		var facing= game.locked_target.global_position-game.player.global_position
		facing.y=0.0
		if facing.length_squared()>0.001:
			game.player.rotation.y=atan2(facing.x,facing.z)
	elif game.first_person:
		game.player.rotation.y = game.camera_yaw + PI
	elif direction.length() > 0.1:
		game.player.rotation.y = atan2(direction.x,direction.z)
	if game.jump_animation_left > 0.0:
		game.play_imported_animation("jump")
		game.jump_animation_left = maxf(0.0, game.jump_animation_left - dt)
	else:
		# The Attack OneShot is filtered to the upper bones; legs continue
		# the current walk/run/sneak/idle animation without interruption.
		var gait:String="idle" if direction.length()<=0.1 else "sneak" if game.sneaking else "run" if is_running else "walk"
		game.play_imported_animation("sneak" if game.sneaking else gait)
		preload("res://footsteps.gd").player(game,gait)
	if game.punch_left>0.0:
		game.punch_left=maxf(0.0,game.punch_left-dt)
	# Advance only the attack-overlay lifetime; the AnimationTree itself
	# continues the full locomotion clip on the lower-body bones.
	var visual:Node=game.player.get_node_or_null("CharacterVisual")
	if visual!=null:
		var layered=visual.get_node_or_null(game.LAYERED.NODE_NAME) as AnimationTree
		if layered!=null:game.LAYERED.step(layered,dt)
