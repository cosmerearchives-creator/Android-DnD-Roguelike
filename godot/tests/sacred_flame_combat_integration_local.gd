extends Node3D
const ACTIONS=preload("res://combat_action_rules.gd")
const CAST=preload("res://class_spellcasting.gd")

func _ready()->void:
	process_mode=Node.PROCESS_MODE_ALWAYS
	call_deferred("_check")

func _bad(message:String)->void:
	printerr("SACRED_FLAME_FIGHT_FAIL "+message)
	get_tree().paused=false
	get_tree().quit(1)

func _check()->void:
	var room:Node3D=get_node("Room")
	for i in 90:
		if is_instance_valid(room.enemies) and room.enemies.mobs.size()==1:break
		await get_tree().process_frame
	if room.enemies.mobs.size()!=1:
		_bad("Expected exactly one enemy");return
	var enemy:CharacterBody3D=room.enemies.mobs[0].body
	var mob:Dictionary=room.enemies.mob_for_target(enemy)
	if mob.is_empty():
		_bad("Original enemy missing from the fight");return
	# Keep the same enemy alive through the instant and hold casts.
	mob.hp=80
	mob.max_hp=80
	var profile:Dictionary=room.enemies.get_target_stats(enemy)
	if not room._player_can_see(enemy):
		_bad("Initial enemy not visible");return
	if not room.lock_enabled and room.locked_target!=null:
		_bad("Test should start without permanent target lock");return
	var animator:AnimationPlayer=room.player.get_node_or_null("CharacterVisual/SharedHumanoidAnimations")
	if not is_instance_valid(animator) or not animator.has_animation("Cast_RangedWeakOneHanded_01_Standard"):
		_bad("Supplied compatible ranged casting animation unavailable");return
	var visual_before:int=room.get_tree().get_nodes_in_group("sacred_flame_vfx").size()
	var base_hp:int=int(profile.hp)
	var base_mana:int=CAST.remaining(room.rest_state,CAST.MANA)
	room.player_actions=ACTIONS.initial()
	room._select_combat_action("Sacred Flame")
	room.action_preferences.set_mode("Sacred Flame","Instant")
	room._execute_active_action()
	if room.sacred_flame_cast_count!=1:
		_bad("Instant cast did not resolve");return
	var first:Dictionary=room.sacred_flame_last_result
	if not first.has("saved") or int(first.get("hp_before",-1))!=base_hp:
		_bad("No 2014 DEX-save result recorded");return
	var hp_now:int=int(room.enemies.get_target_stats(enemy).get("hp",0))
	if hp_now!=maxi(0,base_hp-int(first.damage)):
		_bad("Target HP did not reflect rolled radiant damage");return
	if bool(first.saved) and int(first.damage)!=0:
		_bad("Successful DEX save must take no damage");return
	if int(first.damage)<0 or int(first.damage)>8:
		_bad("Cantrip rolled an invalid 1d8 radiant damage");return
	if CAST.remaining(room.rest_state,CAST.MANA)!=base_mana:
		_bad("Sacred Flame consumed mana");return
	if ACTIONS.available(room.player_actions,room.player_conditions):
		_bad("Sacred Flame did not consume action");return
	if not room.has_node("SacredFlameVFX_1"):
		_bad("Sacred Flame visual effect was not instantiated");return
	var effect:Node3D=room.get_node("SacredFlameVFX_1")
	if not is_instance_valid(effect.get_node_or_null("SacredFlameCore")) or not is_instance_valid(effect.get_node_or_null("SacredFlameLight")):
		_bad("Flame model or light missing");return
	var number:Label3D=effect.get_node_or_null("CombatDamageLabel") as Label3D
	var expected:String="SAVED" if bool(first.saved) else "-%d RADIANT" % int(first.damage)
	if not is_instance_valid(number) or number.text!=expected:
		_bad("Damage/save popup not linked to actual combat result: "+str(number.text if number!=null else "missing"));return
	var chime:AudioStreamPlayer=effect.get_node_or_null("SacredFlameChime") as AudioStreamPlayer
	if not is_instance_valid(chime) or not chime.stream is AudioStreamWAV or (chime.stream as AudioStreamWAV).data.size()<1000:
		_bad("Radiant cast audio failed to generate");return
	if not is_instance_valid(room.player.get_node_or_null("CharacterVisual/LayeredHumanoidAttack")):
		_bad("Player lacks verified supplied layered casting rig");return
	var casts_before:int=room.sacred_flame_cast_count
	room._execute_active_action()
	if room.sacred_flame_cast_count!=casts_before:
		_bad("Action cooldown allowed an extra cast");return
	room.player_actions=ACTIONS.initial()
	room.action_preferences.set_mode("Sacred Flame","Tactical")
	room._execute_active_action()
	if not get_tree().paused:
		_bad("Tactical did not pause combat");return
	room._cancel_combat_targeting()
	if get_tree().paused:
		_bad("Tactical cancel left world paused");return
	if room.sacred_flame_cast_count!=casts_before or CAST.remaining(room.rest_state,CAST.MANA)!=base_mana:
		_bad("Cancelled targeting consumed resources");return
	# The real on-screen selector, not an artificial chosen_enemy fixture,
	# must find the target from its projected position.
	room.player_actions=ACTIONS.initial()
	room._execute_active_action()
	if not get_tree().paused:
		_bad("Second Tactical attempt did not pause");return
	var tactical_point:Vector2=room.camera.unproject_position(enemy.global_position+Vector3.UP*0.8)
	room.targeting_overlay._preview(tactical_point)
	if not room.targeting_overlay.can_confirm or room.targeting_overlay.chosen_enemy!=enemy:
		_bad("Tactical screen reticle could not pick the visible enemy");return
	room._cancel_combat_targeting()
	room.player_actions=ACTIONS.initial()
	room.action_preferences.set_mode("Sacred Flame","Hold")
	room._execute_active_action()
	if not get_tree().paused:
		_bad("Hold did not pause combat");return
	var hold_point:Vector2=room.camera.unproject_position(enemy.global_position+Vector3.UP*0.8)
	room.targeting_overlay._preview(hold_point)
	if not room.targeting_overlay.can_confirm or room.targeting_overlay.chosen_enemy!=enemy:
		_bad("Hold reticle failed to pick the target");return
	room.targeting_overlay._commit()
	if get_tree().paused:
		_bad("Hold confirm left scene paused");return
	if room.sacred_flame_cast_count!=casts_before+1 or CAST.remaining(room.rest_state,CAST.MANA)!=base_mana:
		_bad("Confirmed Hold cast not committed exactly once");return
	room.player_actions=ACTIONS.initial()
	var hp_snapshot:int=int(room.enemies.get_target_stats(enemy).get("hp",0))
	var count_snapshot:int=room.sacred_flame_cast_count
	enemy.global_position=room.player.global_position+Vector3(0,0,-20)
	room._cast_sacred_flame_at(enemy)
	if room.sacred_flame_cast_count!=count_snapshot or not ACTIONS.available(room.player_actions,room.player_conditions):
		_bad("Out of range cast consumed action");return
	enemy.global_position=room.player.global_position+Vector3(0,0,-9)
	# Exercise deterministic save and fail paths without changing the enemy's
	# real stats permanently. After each cast, restore its original HP.
	if room.enemies.mob_for_target(enemy).is_empty():
		_bad("Original enemy disappeared unexpectedly");return
	for trial in 6:
		room.player_actions=ACTIONS.initial()
		mob.hp=maxi(80,hp_snapshot)
		room._cast_sacred_flame_at(enemy)
		if CAST.remaining(room.rest_state,CAST.MANA)!=base_mana:
			_bad("Cantrip used mana in repeated cast");return
		if room.sacred_flame_cast_count!=count_snapshot+trial+1:
			_bad("Repeated cast count wrong");return
		var result:Dictionary=room.sacred_flame_last_result
		if bool(result.saved) and int(result.damage)!=0:
			_bad("Saved enemy took damage");return
		if int(result.damage)>8:
			_bad("Damage not 1d8");return
	# Force both outcomes via the existing monster saving-throw bonus.
	# This asserts the actual resolver and floating damage/save text match.
	var stats:Dictionary=mob.stats
	var prior:Dictionary=stats.get("saving_throws",{}).duplicate(true)
	for saved_bonus in [-100,100]:
		room.player_actions=ACTIONS.initial()
		mob.hp=80
		stats["saving_throws"]={"DEX":saved_bonus}
		mob["stats"]=stats
		var before:int=room.sacred_flame_cast_count
		room._cast_sacred_flame_at(enemy)
		if room.sacred_flame_cast_count!=before+1:
			_bad("Forced save outcome did not cast");return
		var forced:Dictionary=room.sacred_flame_last_result
		var should_save:bool=saved_bonus==100
		if bool(forced.saved)!=should_save:
			_bad("DEX save not honored by combat resolver");return
		if (should_save and int(forced.damage)!=0) or (not should_save and int(forced.damage) not in range(1,9)):
			_bad("Radiant damage/save calculation incorrect");return
		var last_vfx:Node3D=room.get_node_or_null("SacredFlameVFX_%d" % room.sacred_flame_cast_count) as Node3D
		if not is_instance_valid(last_vfx):
			_bad("Forced outcome has no visible effect");return
		var label:Label3D=last_vfx.get_node_or_null("CombatDamageLabel")
		var correct:String="SAVED" if should_save else "-%d RADIANT" % int(forced.damage)
		if label==null or label.text!=correct:
			_bad("Effect mismatch expected=%s observed=%s vfx=%s" % [correct,str(label.text if label!=null else "missing"),str(last_vfx.name)]);return
	stats["saving_throws"]=prior
	mob["stats"]=stats
	print("SACRED_FLAME_FIGHT_OK model cast_animation chime popup forced_dex_save forced_dex_fail reticle 60ft_range 0mana action_budget targeting_cancel hold tactical repeated")
	get_tree().quit(0)
