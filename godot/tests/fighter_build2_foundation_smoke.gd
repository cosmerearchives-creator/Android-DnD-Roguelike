extends SceneTree
const INV=preload("res://inventory_data.gd")
const REST=preload("res://rest_rules.gd")
const COMBAT=preload("res://creature_combat_stats.gd")
const PROFILE=preload("res://character_profile.gd")
const WEAPONS=preload("res://weapon_stats.gd")
const ACTIONS=preload("res://combat_action_rules.gd")

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	var profile:=ConfigFile.new()
	profile.set_value("hero","generation","fighter-build2-smoke")
	profile.set_value("hero","class","Fighter")
	profile.set_value("hero","race","Human")
	profile.set_value("hero","rolled_scores",[15,14,13,12,10,8])
	profile.set_value("hero","assigned_scores",[15,14,13,12,10,8])
	profile.set_value("hero","fighting_style","Defense")
	profile.set_value("hero","racial_choices",{"languages":["Dwarvish"]})
	assert(profile.save("user://hero.cfg")==OK)
	var gear=INV.new()
	gear.equipped={"Body":"chain_mail","Main Hand":"longsword","Off Hand":"shield"}
	gear._save()
	var world:Node3D=(load("res://world.tscn") as PackedScene).instantiate()
	root.add_child(world)
	await process_frame
	assert(world._current_player_ac()==19,"Defense should add one AC in armor")
	world.player_character["fighting_style"]="Dueling"
	assert(world._player_attack_profile().damage_bonus==5,"Dueling should add two damage while using a shield")
	world.player_hp=1
	world.player_actions=ACTIONS.initial()
	assert(world._general_ability_available("Second Wind"))
	world._use_general_ability("Second Wind")
	assert(world.player_hp>=3 and world.player_hp<=world._effective_player_max_hp())
	assert(world._second_wind_uses()==0 and world.player_actions.bonus>0.0 and world.player_actions.action==0.0)
	assert(not world._general_ability_available("Second Wind"))
	var loaded:=REST.load_state(world._combat_owner_key(),"Fighter",1)
	assert(int(loaded.resources[world.SECOND_WIND_RESOURCE].remaining)==0,"Second Wind expenditure did not persist")
	REST.recharge(world.rest_state,false)
	assert(world._second_wind_uses()==1,"Short rest should restore Second Wind")
	gear.equipped={"Main Hand":"greatsword"}
	gear._save()
	world.player_character["fighting_style"]="Great Weapon Fighting"
	var strike:Dictionary=world._player_attack_profile()
	assert(strike.reroll_low_weapon_dice and strike.damage_dice==2)
	var a:=RandomNumberGenerator.new()
	var b:=RandomNumberGenerator.new()
	for seed_value in range(50):
		a.seed=seed_value
		b.seed=seed_value
		var expected:=int(strike.damage_bonus)
		for die in 4:
			var raw:=b.randi_range(1,6)
			expected+=b.randi_range(1,6) if raw<=2 else raw
		assert(COMBAT.damage_roll(a,strike,true)==expected)
	gear.equipped={"Main Hand":"shortsword","Off Hand":"dagger"}
	gear._save()
	world.player_character["fighting_style"]="Two-Weapon Fighting"
	assert(world._offhand_weapon()=="dagger")
	assert(world._player_attack_profile("Off Hand").damage_bonus==3)
	world.player_character["fighting_style"]="Defense"
	assert(world._player_attack_profile("Off Hand").damage_bonus==0)
	gear.equipped={"Main Hand":"longbow"}
	gear._save()
	world.player_character["fighting_style"]="Archery"
	assert(world._player_attack_profile().attack_bonus==6)
	assert(WEAPONS.ammunition_for("longbow")=="arrow")
	assert(PROFILE.equipment_from_choices("Fighter",[1,0,0,0],"Soldier").get("arrow",0)==20)
	var legacy_payload:=FileAccess.open(INV.STORAGE,FileAccess.WRITE)
	legacy_payload.store_string(JSON.stringify({"starter_revision":2,"items":[{"id":"longbow","count":1}],"equipped":{"Main Hand":"longbow"}}))
	legacy_payload.close()
	assert(INV.new().count_of("arrow")==20,"Legacy bow inventory received no ammunition")
	assert(INV.new().remove_item("arrow"))
	assert(INV.new().count_of("arrow")==19,"Legacy ammunition grant repeated")
	var frame:=0
	while (world.enemies.mobs.is_empty() or world.is_processing()) and frame<550:
		await process_frame
		frame+=1
	assert(not world.enemies.mobs.is_empty(),"No live target for attack tests")
	world.enemies.set_physics_process(false)
	world.enemies.mobs[0]["hp"]=100
	var target:CharacterBody3D=world.enemies.mobs[0].body
	target.global_position=world.player.global_position+Vector3(0,0,4.0)
	world.locked_target=target
	world.player_weapon_item="longbow"
	world.player_actions=ACTIONS.initial()
	await physics_frame
	world._attack_once()
	assert(INV.new().count_of("arrow")==18,"Live archery attack did not use one arrow")
	gear=INV.new()
	gear.equipped={"Main Hand":"shortsword","Off Hand":"dagger"}
	gear._save()
	world.player_weapon_item="shortsword"
	world.player_character["fighting_style"]="Two-Weapon Fighting"
	world.player_actions=ACTIONS.initial()
	world.enemies.mobs[0]["hp"]=40
	target.global_position=world.player.global_position+Vector3(0,0,1.0)
	await physics_frame
	world._attack_once()
	assert(world._general_ability_available("Off-Hand Attack"),"Main-hand attack did not open off-hand follow-up: "+str(world.hud.combat_notice))
	world._use_general_ability("Off-Hand Attack")
	assert(world.player_actions.bonus>0.0 and world.offhand_followup_left==0.0)
	print("FIGHTER_BUILD2_FOUNDATION_OK")
	world.queue_free()
	await process_frame
	quit(0)
