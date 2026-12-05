extends Node3D

func _ready()->void:
	call_deferred("_verify")

func _fail(message:String)->void:
	printerr("TESTING_BRANCH_INTEGRATION_FAIL: "+message)
	get_tree().quit(1)

func _verify()->void:
	var room:Node3D=get_node("Room")
	if not room.testing_branch_room or not room.combat_arena_mode:
		_fail("Testing scene mode not recognized")
		return
	if room._hero_class!="Cleric" or room.player_character.get("cantrips",[])!=["Sacred Flame"]:
		_fail("Preset level-one cleric or Sacred Flame missing")
		return
	if int(room.player_character.get("level",0))!=1 or room.player_hp!=10 or room._hero_class!="Cleric":
		_fail("Preset level/HP differs from expected")
		return
	if room.enemies==null or not room.enemies.single_enemy_test:
		_fail("Dedicated one-enemy spawner not configured")
		return
	if room.hud==null or not room.hud.testing_branch_room or not room.hud.pc_mode:
		_fail("Testing PC HUD not active")
		return
	for i in 30:
		if room.enemies.mobs.size()>=1:break
		await get_tree().create_timer(0.2).timeout
	if room.enemies.mobs.size()!=1:
		_fail("Expected exactly one enemy; got %d, remaining=%d" % [room.enemies.mobs.size(),room.enemies.initial_remaining])
		return
	var mob:Dictionary=room.enemies.mobs[0]
	var distance:float=room.player.global_position.distance_to(mob.body.global_position)
	if distance<3.0 or distance>12.0:
		_fail("Enemy spawn distance wrong: %0.2f meters" % distance)
		return
	if room.hud.mana_current!=2 or room.hud.mana_max!=2:
		_fail("Mana must begin full at 2/2")
		return
	var before:int=room.hud.mana_current
	var cast_blocker:String=room._cast_blocker("Sacred Flame")
	if cast_blocker.is_empty():
		room._cast_class_spell("Sacred Flame")
		room._update_combat_hud()
		if room.hud.mana_current!=before:
			_fail("Cantrip incorrectly consumed mana")
			return
	print("TESTING_BRANCH_INTEGRATION_OK preset_level1_cleric sacred_flame enemy_count=1 distance_m=%.2f mana=2/2 blocker=%s" % [distance,cast_blocker])
	get_tree().quit(0)
