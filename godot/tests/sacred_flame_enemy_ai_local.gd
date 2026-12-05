extends Node3D
## Functional fight test: hostile must pursue, swing and use a real 6-second
## combat action while the preset cleric remains able to cast Sacred Flame.
func _ready()->void:
	call_deferred("_run")
func _fail(s:String)->void:
	printerr("SACRED_FLAME_ENEMY_AI_FAIL "+s)
	get_tree().quit(1)
func _run()->void:
	var world:Node3D=get_node("Room")
	for i in 180:
		if world.enemies!=null and world.enemies.mobs.size()==1 and world._gameplay_started_once:break
		await get_tree().process_frame
	if world.enemies==null or world.enemies.mobs.size()!=1:
		_fail("Opponent did not spawn");return
	var enemy:CharacterBody3D=world.enemies.mobs[0].body
	var initial:float=world.enemies.flat_distance(world.player.global_position,enemy.global_position)
	world._select_combat_action("Sacred Flame")
	world.action_preferences.set_mode("Sacred Flame","Instant")
	world._execute_active_action()
	if world.sacred_flame_cast_count!=1:
		_fail("Opening spell did not provoke enemy");return
	var started:int=Time.get_ticks_msec()
	var nearest:float=initial
	while Time.get_ticks_msec()-started<17000 and world.enemies.attack_events<1:
		await get_tree().create_timer(0.2).timeout
		if not is_instance_valid(enemy):break
		nearest=minf(nearest,world.enemies.flat_distance(world.player.global_position,enemy.global_position))
	if world.enemies.attack_events<1:
		_fail("Opponent did not make an attack in 17 seconds. Initial distance %.2fm, nearest %.2fm, awareness=%s" % [initial,nearest,str(world.enemies.mobs[0].get("awareness","missing")) if not world.enemies.mobs.is_empty() else "gone"]);return
	if nearest>=initial-1.2:
		_fail("Opponent swung but did not approach, initial %.2f, nearest %.2f" % [initial,nearest]);return
	var target_stats:Dictionary=world.enemies.get_target_stats(enemy)
	print("SACRED_FLAME_ENEMY_AI_OK pursuit_initial_m=%.2f nearest_m=%.2f attacks=%d cleric_hp=%d opponent_hp=%d" % [initial,nearest,world.enemies.attack_events,world.player_hp,int(target_stats.get("hp",0))])
	get_tree().quit(0)
