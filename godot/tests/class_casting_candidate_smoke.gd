extends SceneTree
const CASTING=preload("res://class_spellcasting.gd")
const INVENTORY=preload("res://inventory_data.gd")
const ACTIONS=preload("res://combat_action_rules.gd")
const REST=preload("res://rest_rules.gd")

func _initialize()->void:call_deferred("_run")

func _run()->void:
	var state:=REST.new_state("Wizard")
	CASTING.register_resources("Wizard",{"INT":16},state)
	assert(CASTING.component_blocker("Healing Word", true, {}) == "")
	assert(CASTING.component_blocker("True Strike", false, {"free_hand":true}) == "")
	assert(CASTING.component_blocker("Light", true, {"displayed_symbol":true}) == "")
	assert(CASTING.component_blocker("Guiding Bolt", true, {"held_focus":true}) == "Free a hand")
	assert(CASTING.component_blocker("Bane", true, {"held_focus":true}) == "")
	assert(CASTING.component_blocker("Chromatic Orb", true, {"held_focus":true}) == "50 gp diamond required")
	assert(CASTING.component_blocker("Chromatic Orb", true, {"diamond":true}) == "Free a hand for the material")
	assert(CASTING.component_blocker("Chromatic Orb", true, {"diamond":true,"free_hand":true}) == "")
	var higher := {"resources": {"mana":{"remaining":2,"max":2}},"mana_spell_levels":[1,2]}
	assert(CASTING.available_slot_levels("Wizard",higher) == [1,2])
	assert(CASTING.available_slot_levels("Warlock",higher).is_empty())
	assert(CASTING.spend_mana(higher,2))
	assert(CASTING.remaining(higher,CASTING.MANA)==0)
	assert(not CASTING.spend_mana(higher,1))
	assert(CASTING.casting_cycles(60.0) == 10)
	assert(CASTING.preferred_reaction(["Shield","Opportunity Attack"],["Opportunity Attack","Shield"]) == "Shield")
	assert(CASTING.preferred_reaction(["Opportunity Attack","Shield"],["Shield"]) == "Shield")

	assert(CASTING.strike_profile("Wizard",{"INT":16},"Chromatic Orb",2).damage_dice == 4)
	assert(CASTING.strike_profile("Wizard",{"INT":16},"Fire Bolt",1,5).damage_dice == 2)
	assert(CASTING.attack_bonus("Wizard",{"INT":16})==5)
	assert(CASTING.save_dc("Wizard",{"INT":16})==13)
	assert(not CASTING.can_recover_arcane_slot(state,1000.0))
	assert(REST.spend_resource(state,CASTING.FIRST_LEVEL_SLOTS))
	assert(CASTING.recover_arcane_slot(state,1000.0))
	assert(REST.spend_resource(state,CASTING.FIRST_LEVEL_SLOTS))
	assert(not CASTING.recover_arcane_slot(state,2000.0))
	REST.save_state("arcane-check",state,"user://arcane-check.cfg")
	state=REST.load_state("arcane-check","Wizard",1,"user://arcane-check.cfg")
	assert(not CASTING.recover_arcane_slot(state,2000.0))
	assert(CASTING.recover_arcane_slot(state,88000.0))
	assert(CASTING.prepared("Wizard",{"INT":10},["Shield","Jump"],["Fire Bolt","Jump","Jump","Shield"])==["Jump"])
	var hero:=ConfigFile.new()
	hero.set_value("hero","generation","class-casting-candidate")
	hero.set_value("hero","race","Human")
	hero.set_value("hero","class","Cleric")
	hero.set_value("hero","rolled_scores",[15,14,13,12,10,8])
	hero.set_value("hero","assigned_scores",[12,10,13,8,15,14])
	hero.set_value("hero","racial_choices",{"languages":["Dwarvish"]})
	hero.set_value("hero","cantrips",["Sacred Flame","Guidance","Light"])
	hero.set_value("hero","prepared_spells",["Healing Word","Cure Wounds","Inflict Wounds","Shield of Faith"])
	assert(hero.save("user://hero.cfg")==OK)
	var gear=INVENTORY.new()
	gear.equipped={"Main Hand":"longsword"}
	gear._save()
	var world:Node3D=(load("res://world.tscn") as PackedScene).instantiate()
	root.add_child(world)
	await process_frame
	assert(world._hero_class=="Cleric")
	assert(CASTING.remaining(world.rest_state,CASTING.WAR_PRIEST)==3)
	var available:=CASTING.available_spells("Cleric",world.player_character)
	assert(available.count("Shield of Faith")==1 and available.has("Divine Favor"))
	world._assign_spell_hotbar(0, "Healing Word")
	world._assign_spell_hotbar(1, "Bane")
	assert(world._spell_hotbar[0] == "Healing Word" and world._spell_hotbar[1].is_empty())
	world._spell_hotbar[0] = ""
	world._load_combat_status()
	assert(world._spell_hotbar[0] == "Healing Word")
	var preview_target: Vector3 = world.player.global_position + Vector3(1.0,0.0,0.0)
	var previous_slots := CASTING.remaining(world.rest_state,CASTING.FIRST_LEVEL_SLOTS)
	world.pending_ground_spell = "Burning Hands"
	world._preview_spell_point(preview_target)
	assert(is_instance_valid(world._spell_aim_outline))
	assert(world._spell_direction(preview_target).is_equal_approx(Vector2.RIGHT))
	world._cancel_ground_spell()
	assert(world.pending_ground_spell.is_empty() and not is_instance_valid(world._spell_aim_outline))
	assert(CASTING.remaining(world.rest_state,CASTING.FIRST_LEVEL_SLOTS)==previous_slots)
	var cast_start := float(world.world_clock.elapsed)
	world._begin_extended_cast("Cure Wounds", "", Vector2.ZERO, 60.0, false)
	assert(not world._extended_cast.is_empty())
	world._cancel_extended_cast()
	assert(world._extended_cast.is_empty() and world.player_concentration.is_empty())
	assert(is_equal_approx(float(world.world_clock.elapsed),cast_start))
	assert(CASTING.remaining(world.rest_state,CASTING.FIRST_LEVEL_SLOTS)==previous_slots)



	assert(CASTING.remaining(world.rest_state,CASTING.FIRST_LEVEL_SLOTS)==2)
	world.player_actions=ACTIONS.initial()
	world.player_hp=1
	assert(world._cast_blocker("Healing Word")=="")
	world._cast_class_spell("Healing Word")
	assert(world.player_hp>=5 and world.player_actions.bonus>0.0 and world.player_actions.action==0.0)
	assert(CASTING.remaining(world.rest_state,CASTING.FIRST_LEVEL_SLOTS)==1)
	assert(world._cast_blocker("Guidance")=="")
	REST.finish_short(world.rest_state)
	assert(CASTING.remaining(world.rest_state,CASTING.FIRST_LEVEL_SLOTS)==1)
	REST.recharge(world.rest_state,true)
	assert(CASTING.remaining(world.rest_state,CASTING.FIRST_LEVEL_SLOTS)==2)
	world.player_actions=ACTIONS.initial()
	assert(world._cast_blocker("Divine Favor")=="")
	world._cast_class_spell("Divine Favor")
	assert(world.class_effect_active("Divine Favor"))
	assert(world._cast_blocker("Cure Wounds")=="Cantrip only after a bonus spell")
	world.end_concentration()
	assert(not world.class_effect_active("Divine Favor"))
	REST.recharge(world.rest_state,true)

	var ticks:=0
	while (world.enemies.mobs.size()<2 or world.is_processing()) and ticks<550:
		await process_frame
		ticks+=1
	assert(world.enemies.mobs.size()>=2)
	world.enemies.set_physics_process(false)
	world.enemies.mobs[0]["hp"]=100
	var target:CharacterBody3D=world.enemies.mobs[0].body
	target.global_position=world.player.global_position+Vector3(0,0,1)
	world.locked_target=target
	world.player_actions=ACTIONS.initial()
	await physics_frame
	assert(not world._war_priest_available())
	world._attack_once()
	assert(world._war_priest_available())
	world._attack_once(true)
	assert(CASTING.remaining(world.rest_state,CASTING.WAR_PRIEST)==2 and world.player_actions.bonus>0.0)
	world.enemies.mobs[0]["stats"]["ac"]=1
	var bolt:=CASTING.strike_profile("Cleric",{"WIS":16},"Guiding Bolt")
	bolt["spell"]="Guiding Bolt"
	bolt["attack_bonus"]=100
	for attempt in 5:
		var result:Dictionary=world.enemies.damage_target(target,bolt)
		if result.hit:break
	assert(float(world.enemies.mobs[0].get("guiding_bolt_left",0.0))>0.0)
	world.enemies.advance_spell_timers(world.enemies.mobs[0],13.0)
	assert(not world.enemies.mobs[0].has("guiding_bolt_left"))
	assert(CASTING.in_self_area("Burning Hands",Vector2(0,3),Vector2(0,1),0.3048))
	assert(not CASTING.in_self_area("Burning Hands",Vector2(2,1),Vector2(0,1),0.3048))
	assert(CASTING.in_self_area("Thunderwave",Vector2(2,1),Vector2(0,1),0.3048))
	assert(not CASTING.in_self_area("Thunderwave",Vector2(0,-1),Vector2(0,1),0.3048))
	var cone:=CASTING.strike_profile("Wizard",{"INT":16},"Burning Hands")
	cone["shared_damage"]=9
	cone["half_damage_on_save"]=true
	cone["save_dc"]=0
	var saved:Dictionary=world.enemies.damage_target(target,cone)
	assert(saved.saved and saved.damage==4,"Area saves should take half of the shared damage")
	world._hero_class="Wizard"
	world.player_character["spellbook"]=["Shield"]
	world.player_character["prepared_spells"]=["Shield"]
	world.player_character["scores"]={"INT":16,"DEX":12}
	world.player_actions=ACTIONS.initial()
	world.rest_state=REST.new_state("Wizard")
	CASTING.register_resources("Wizard",{"INT":16},world.rest_state)
	world._refresh_player_ac()
	var base_ac:int=world._current_player_ac()
	var hit:Dictionary={"hit":true,"natural":13,"total":base_ac+2}
	assert(not world.try_shield_reaction(hit),"Automatic Shield should be opt-in")
	world.auto_shield_armed=true
	assert(not world.try_shield_reaction({"hit":true,"natural":20,"total":base_ac+2}))
	assert(world.try_shield_reaction(hit))
	assert(world._current_player_ac()==base_ac+5)
	assert(CASTING.remaining(world.rest_state,CASTING.FIRST_LEVEL_SLOTS)==1)
	world._advance_combat_status(ACTIONS.ROUND_SECONDS)
	assert(world._current_player_ac()==base_ac)
	world.player_character["spellbook"]=["Shield","Magic Missile"]
	world.player_character["prepared_spells"]=["Shield","Magic Missile"]
	world.player_actions=ACTIONS.initial()
	world._begin_magic_missile()
	assert(target in world._magic_missile_targets(),"Visible missile target is required")
	var old_hp:int=world.enemies.mobs[0].hp
	for shot in 3:world._assign_magic_missile(target)
	var damage:int=old_hp-int(world.enemies.mobs[0].hp)
	assert(damage>=6 and damage<=15 and damage%3==0)
	assert(CASTING.remaining(world.rest_state,CASTING.FIRST_LEVEL_SLOTS)==0)
	var point:Vector3=target.global_position
	assert(CASTING.in_grease(point+Vector3(1.4,0,1.4),point,0.3048))
	assert(not CASTING.in_grease(point+Vector3(1.6,0,0),point,0.3048))
	world._create_grease(point,100)
	assert(world.grease_movement_factor(point)==0.5)
	assert(preload("res://condition_rules.gd").has_condition(world.enemies.mobs[0].conditions,"prone"))
	world._advance_grease(60.0)
	assert(world.grease_movement_factor(point)==1.0)
	world.enemies.mobs[0]["hp"]=7
	world.player_hp=1
	assert(world._resolve_sleep(point,8)>=2)
	assert(preload("res://condition_rules.gd").has_condition(world.enemies.mobs[0].conditions,"unconscious"))
	world.enemies.damage_target(target,{"automatic_hit":true,"shared_damage":1,"attack_type":"force"})
	assert(not preload("res://condition_rules.gd").has_condition(world.enemies.mobs[0].conditions,"unconscious"))
	var world_point:Vector3=world.player.global_position
	world._cast_fog_cloud(world_point)
	assert(world.fog_obscures(world_point-Vector3(9,0,0),world_point+Vector3(9,0,0)))
	assert(not world.fog_obscures(world_point+Vector3(-9,0,7),world_point+Vector3(9,0,7)))
	assert(is_instance_valid(world.fog_cloud_visual))
	world.end_concentration()
	world._sync_fog_cloud_visual()
	assert(not world.fog_obscures(world_point-Vector3(9,0,0),world_point+Vector3(9,0,0)))
	assert(not is_instance_valid(world.fog_cloud_visual))
	world._hero_class="Cleric"
	world.player_character["prepared_spells"]=["Detect Magic"]
	world.player_character["scores"]={"WIS":16}
	world.player_actions=ACTIONS.initial()
	world.clear_player_condition("unconscious","Sleep")
	assert(world._cast_blocker("Detect Magic")=="Not enough mana")
	world.enemies.mobs[0]["weapon_enhancement"]=1
	assert(not world._nearby_magic(false).is_empty())
	for mob in world.enemies.mobs:
		mob.body.global_position=world.player.global_position+Vector3(30,0,30)
	assert(world._rest_safe())
	assert(world._cast_blocker("Detect Magic",true)=="")
	var time_before:float=world.world_clock.elapsed
	await world._cast_detect_magic_ritual()
	assert(world.class_effect_active("Detect Magic"))
	assert(world.world_clock.elapsed-time_before>=606.0 and world.world_clock.elapsed-time_before<608.0)
	var studied := {"spellbook": ["Detect Magic"], "prepared_spells": [], "scores": {"INT": 16}}
	assert("Detect Magic" not in CASTING.available_spells("Wizard",studied))
	assert(CASTING.ritual_spells("Wizard",studied)==["Detect Magic"])
	assert(CASTING.ritual_spells("Cleric",studied).is_empty())
	assert(CASTING.preparation_seconds(["Bless","Detect Magic"],["Detect Magic","Bless"])==0.0)
	assert(CASTING.preparation_seconds(["Bless"],["Bane","Detect Magic"])==120.0)
	var distant_area := Vector3(95,0,95)
	world._create_grease(distant_area,13)
	world._save_combat_status()
	for zone in world.grease_zones:
		if is_instance_valid(zone.get("marker")): zone.marker.queue_free()
	world.grease_zones.clear()
	world._load_combat_status()
	assert(is_equal_approx(world.grease_movement_factor(distant_area),0.5))
	world._advance_grease(0.0)
	assert(not is_instance_valid(world.grease_zones[-1].get("marker")))
	world.advance_wait(61.0)
	assert(is_equal_approx(world.grease_movement_factor(distant_area),1.0))

	assert(CASTING.remaining(world.rest_state,CASTING.FIRST_LEVEL_SLOTS)==0)
	world.start_concentration("Bless",60.0)
	assert(world._spell_attack_bonus() in [1,2,3,4])
	assert(world._spell_save_bonus() in [1,2,3,4])
	assert(world.class_effect_active("Bless"))
	world.start_concentration("Resistance",60.0)
	assert(world._spell_save_bonus() in [1,2,3,4])
	assert(not world.class_effect_active("Resistance"))
	assert(world._spell_save_bonus()==0)
	world.player_character["scores"]={"WIS":100}
	world.class_spell_effects["Sanctuary"]=60.0
	assert(world.enemies._sanctuary_blocks(world.enemies.mobs[0],"action"))
	assert(float(world.enemies.mobs[0].actions.action)>0.0)
	world.class_spell_effects.erase("Sanctuary")
	world.enemies.mobs[0]["hp"]=100
	var grasp:=CASTING.strike_profile("Wizard",{"INT":16},"Shocking Grasp")
	grasp["spell"]="Shocking Grasp"
	grasp["attack_bonus"]=100
	for attempt in 5:
		if world.enemies.damage_target(target,grasp).hit:break
	assert(float(world.enemies.mobs[0].actions.reaction)>0.0)
	world._hero_class="Wizard"
	world.player_character["spellbook"]=["Expeditious Retreat"]
	world.player_character["prepared_spells"]=["Expeditious Retreat"]
	world.player_character["scores"]={"INT":16}
	world.rest_state=REST.new_state("Wizard")
	CASTING.register_resources("Wizard",{"INT":16},world.rest_state)
	world.player_actions=ACTIONS.initial()
	assert(world._cast_blocker("Expeditious Retreat")=="")
	world._cast_class_spell("Expeditious Retreat")
	assert(world.class_effect_active("Expeditious Retreat"))
	assert(world.player_actions.dash>0.0 and world.player_actions.bonus>0.0)
	world.start_concentration("Guidance",60.0)
	var skill:int=world._player_skill_bonus("Stealth")
	var guided:int=world._guided_skill_bonus("Stealth")
	assert(guided-skill in [1,2,3,4])
	assert(not world.class_effect_active("Guidance"))
	world.class_spell_effects["Light"]=3600.0
	world._sync_spell_light()
	assert(is_instance_valid(world.spell_light))
	assert(world._light_sources[world.spell_light_source].bright_ft==20.0)
	assert(world._light_sources[world.spell_light_source].dim_ft==20.0)
	world.class_spell_effects.erase("Light")
	world._sync_spell_light()
	assert(not is_instance_valid(world.spell_light))
	world.player_character["cantrips"]=["Acid Splash"]
	world.player_character["scores"]={"INT":100}
	world.player_actions=ACTIONS.initial()
	var second:CharacterBody3D=world.enemies.mobs[1].body
	target.global_position=world.player.global_position+Vector3(-0.55,0,1.6)
	second.global_position=world.player.global_position+Vector3(0.55,0,1.6)
	world.enemies.mobs[0]["hp"]=100
	world.enemies.mobs[1]["hp"]=100
	world.locked_target=target
	await physics_frame
	assert(world._acid_target_eligible(target) and world._acid_target_eligible(second))
	world._cast_acid_splash(target,second)
	var first_damage:int=100-int(world.enemies.mobs[0].hp)
	assert(first_damage in [1,2,3,4,5,6])
	assert(int(world.enemies.mobs[1].hp)==int(world.enemies.mobs[0].hp))
	assert(CASTING.remaining(world.rest_state,CASTING.FIRST_LEVEL_SLOTS)==1)
	world.player_character["cantrips"]=["True Strike"]
	world.player_actions=ACTIONS.initial()
	world._cast_class_spell("True Strike")
	assert(world.class_effect_active("True Strike"))
	var staged_strike:Dictionary={}
	world._apply_true_strike(target,staged_strike)
	assert(not staged_strike.has("advantage"))
	world._advance_combat_status(ACTIONS.ROUND_SECONDS)
	world._apply_true_strike(second,staged_strike)
	assert(not staged_strike.has("advantage"))
	world._apply_true_strike(target,staged_strike)
	assert(staged_strike.advantage and not world.class_effect_active("True Strike"))
	for frame in 60:
		if world.player.is_on_floor():break
		await physics_frame
	assert(world.player.is_on_floor())
	world.class_spell_effects["Jump"]=60.0
	world.action("Jump")
	assert(world.empowered_jump_in_flight and world.player.velocity.y>world.JUMP_VELOCITY)
	world._hero_class="Cleric"
	world.player_character["prepared_spells"]=["Bane"]
	world.player_character["scores"]={"WIS":100}
	world.player_actions=ACTIONS.initial()
	world.rest_state=REST.new_state("Cleric")
	CASTING.register_resources("Cleric",{"WIS":16},world.rest_state)
	assert(INVENTORY.new().add_item("holy_symbol"))
	assert(INVENTORY.new().set_slot("Accessory","holy_symbol"))
	var emblem_gear = INVENTORY.new()
	assert(emblem_gear.add_item("shield"))
	assert(emblem_gear.toggle_shield_emblem() and INVENTORY.new().shield_has_emblem())
	assert(emblem_gear.toggle_shield_emblem() and not INVENTORY.new().shield_has_emblem())
	assert(emblem_gear.set_slot("Accessory","holy_symbol"))

	world._begin_bane()
	world._assign_bane(target)
	world._assign_bane(second)
	world._assign_bane(target)
	assert(world.bane_targets.size()==2)
	world._cast_bane()
	assert(world.class_effect_active("Bane"))
	assert(world.bane_penalty(target) in [1,2,3,4] and world.bane_penalty(second) in [1,2,3,4])
	assert(CASTING.remaining(world.rest_state,CASTING.FIRST_LEVEL_SLOTS)==1)
	world.end_concentration()
	assert(world.bane_penalty(target)==0)
	world._hero_class="Wizard"
	world.player_character["spellbook"]=["Witch Bolt"]
	world.player_character["prepared_spells"]=["Witch Bolt"]
	world.player_character["scores"]={"INT":100}
	world.player_actions=ACTIONS.initial()
	world.rest_state=REST.new_state("Wizard")
	CASTING.register_resources("Wizard",{"INT":16},world.rest_state)
	assert(INVENTORY.new().add_item("arcane_focus"))
	assert(INVENTORY.new().set_slot("Main Hand","arcane_focus"))
	world.rng.seed=81
	world.enemies.rng.seed=81
	world._cast_class_spell("Witch Bolt")
	assert(world._witch_bolt_connected())
	assert(not world._general_ability_available("Sustain Witch Bolt"))
	world.player_actions=ACTIONS.initial()
	var before_bolt:int=world.enemies.mobs[0].hp
	world._sustain_witch_bolt()
	assert(before_bolt-int(world.enemies.mobs[0].hp) in range(1,13))
	assert(CASTING.remaining(world.rest_state,CASTING.FIRST_LEVEL_SLOTS)==1)
	world._spend_primary_action()
	assert(not world.class_effect_active("Witch Bolt"))
	world.end_concentration()
	world.player_actions=ACTIONS.initial()
	world._hero_class="Wizard"
	world.player_character["spellbook"]=["Chromatic Orb"]
	world.player_character["prepared_spells"]=["Chromatic Orb"]
	assert(world._cast_blocker("Chromatic Orb")=="50 gp diamond required")
	assert(INVENTORY.new().add_item("spell_diamond"))
	assert(world._cast_blocker("Chromatic Orb")=="")
	world._cast_class_spell("Chromatic Orb","cold")
	assert(INVENTORY.new().count_of("spell_diamond")==1)
	var chill:=CASTING.strike_profile("Wizard",{"INT":16},"Chill Touch")
	chill["spell"]="Chill Touch"
	chill["attack_bonus"]=100
	world.enemies.mobs[0]["hp"]=7
	world.enemies.mobs[0].stats["hp"]=100
	for attempt in 5:
		if world.enemies.damage_target(second,chill).hit:break
	assert(world.enemies.mobs[1].has("chill_no_healing_left"))
	assert(world.enemies.heal_target(second,10)==0)
	world.enemies.advance_spell_timers(world.enemies.mobs[1],6.0)
	assert(not world.enemies.mobs[1].has("chill_no_healing_left"))
	world._hero_class="Cleric"
	world.player_character["prepared_spells"]=["Protection from Evil and Good","Create or Destroy Water","Command"]
	world.player_character["scores"]={"WIS":100}
	world.player_character["cantrips"]=["Thaumaturgy"]
	world.rest_state=REST.new_state("Cleric")
	CASTING.register_resources("Cleric",{"WIS":16},world.rest_state)
	world.player_actions=ACTIONS.initial()
	assert(world._cast_blocker("Protection from Evil and Good")=="Holy water required")
	assert(INVENTORY.new().add_item("holy_water"))
	world._cast_class_spell("Protection from Evil and Good")
	assert(INVENTORY.new().count_of("holy_water")==0)
	assert(world.protected_from_creature({"stats":{"creature_type":"fey"}}))
	assert(not world.protected_from_creature({"stats":{"creature_type":"beast"}}))
	world.player_actions=ACTIONS.initial()
	world.rest_state["water_storage"]=0.0
	world._choose_water_spell("Fill waterskin")
	assert(is_equal_approx(float(world.rest_state.water_storage),0.5))
	assert(CASTING.remaining(world.rest_state,CASTING.FIRST_LEVEL_SLOTS)==0)
	world.player_actions=ACTIONS.initial()
	world._cast_thaumaturgy_choice("Booming Voice")
	assert(world.class_effect_active("Booming Voice"))
	world.enemies.mobs[1]["kind"]=world.enemies.HOSTILE_KIND
	world.enemies.mobs[1]["actions"]=ACTIONS.initial()
	assert(world.enemies.command_target(second,"Grovel",100))
	world.enemies._begin_mob_command(world.enemies.mobs[1])
	assert(preload("res://condition_rules.gd").has_condition(world.enemies.mobs[1].conditions,"prone"))
	assert(world.enemies.mobs[1].actions.action>0.0)
	world.player_actions=ACTIONS.initial()
	world._cast_thaumaturgy_choice("Harmless Tremor")
	assert(world.class_effect_active("Harmless Tremor"))
	world._thaumaturgy_sound(world.player.global_position)
	assert(world.enemies.mobs[1].last_known==world.player.global_position)
	for spell in CASTING.SPELLS.SPELLS:
		assert(spell=="Spare the Dying" or spell in CASTING.LIVE,"Missing release spell "+str(spell))
	assert(CASTING.LIVE.size()==41)
	print("CLASS_CASTING_CANDIDATE_OK")
	world.queue_free()
	await process_frame
	quit()
