extends Node3D
const REST=preload("res://rest_rules.gd")
const BAG=preload("res://inventory_data.gd")
const CAST=preload("res://class_spellcasting.gd")
const COND=preload("res://condition_rules.gd")
var failures:Array[String]=[]
func _ready()->void:
	process_mode=Node.PROCESS_MODE_ALWAYS
	call_deferred("run")
func check(value:bool,reason:String)->void:
	if not value:failures.append(reason)
func run()->void:
	var world=get_node("Room")
	await get_tree().process_frame
	world.set_process(false)
	world.set_physics_process(false)
	world.enemies.set_physics_process(false)
	world._hero_class="Fighter"
	world.player_character["class"]="Fighter"
	world.player_character.race="Human"
	world.player_character.subrace=""
	world.player_conditions.clear()
	world.player_max_hp=12
	world.player_hp=5
	world.rest_state=REST.new_state("Fighter")
	world.world_clock.elapsed=0
	world.world_clock.speed=1
	world.rng.seed=5
	check(world.rest_state==world.rest_recovery.rest_state and world._rest_popup==world.rest_recovery._rest_popup,"single rest state/UI owner")
	check(world._rest_safe(),"safe hub permits rest")
	var position:Vector3=world.player.position
	world.player.position=world.enemies.mobs[0].body.position
	world._begin_rest("short")
	check(world.world_clock.elapsed==0 and not world._short_rest_in_progress,"nearby target blocks rest")
	world.player.position=position
	world.player_hp=0
	world._begin_rest("short")
	check(world.world_clock.elapsed==0,"zero HP blocks rest")
	world.player_hp=5
	world.apply_player_condition("incapacitated","rest-test",60)
	check(not world._rest_safe(),"incapacity blocks rest")
	world.clear_player_condition("incapacitated","rest-test")
	world.register_rest_resource("test_short",1,"short")
	world.register_rest_resource("test_long",1,"long")
	check(world.spend_rest_resource("test_short") and world.spend_rest_resource("test_long"),"rest resource spending")
	world._begin_rest("short")
	check(is_equal_approx(world.world_clock.elapsed,REST.SHORT_SECONDS) and world._short_rest_in_progress,"one-hour short rest")
	check(CAST.remaining(world.rest_state,"test_short")==1 and CAST.remaining(world.rest_state,"test_long")==0,"short-only recharge")
	check(world.player_hp==5,"short rest does not heal automatically")
	world._spend_rest_hit_die()
	check(world.player_hp>5 and world.player_hp<=12 and REST.available_dice(world.rest_state,"Fighter")==0,"hit die heals within bounds and is spent")
	var hp:int=world.player_hp
	world._spend_rest_hit_die()
	check(world.player_hp==hp,"spent hit die cannot be reused")
	var bag=BAG.new()
	if bag.count_of("ration")==0:check(bag.add_item("ration"),"ration fixture available")
	if bag.count_of("waterskin")==0:check(bag.add_item("waterskin"),"waterskin fixture available")
	var food_count:int=BAG.new().count_of("ration")
	world._consume_rest_supply("eat")
	world._consume_rest_supply("drink")
	check(BAG.new().count_of("ration")==food_count-1 and world.rest_state.food==1.0 and world.rest_state.water==0.5,"ration and waterskin consumption")
	world._consume_rest_supply("drink")
	check(world.rest_state.water==0.5,"empty waterskin cannot be reused")
	REST.drink(world.rest_state,0.5)
	bag=BAG.new()
	for i in bag.count_of("bedroll"):bag.remove_item("bedroll")
	world._begin_rest("long")
	check(world.world_clock.elapsed==REST.SHORT_SECONDS,"bedroll requirement")
	check(BAG.new().add_item("bedroll"),"bedroll fixture available")
	world.player_conditions=COND.add_exhaustion([],2,"test")
	world._begin_rest("long")
	check(world.world_clock.elapsed==REST.SHORT_SECONDS+REST.LONG_SECONDS and world.player_hp==12,"eight-hour long rest restores HP")
	check(REST.available_dice(world.rest_state,"Fighter")==1 and CAST.remaining(world.rest_state,"test_long")==1,"long rest hit dice and daily recharge")
	check(COND.exhaustion_level(world.player_conditions)==1,"nourished long rest recovers exhaustion")
	var elapsed:float=world.world_clock.elapsed
	world._begin_rest("long")
	check(world.world_clock.elapsed==elapsed,"daily long-rest restriction")
	world.rest_state=REST.new_state("Fighter")
	world.player_conditions.clear()
	world._begin_rest("trance")
	check(world.world_clock.elapsed==elapsed,"human cannot Trance")
	world.player_character.race="Elf"
	world.player_character.subrace="High Elf"
	world._begin_rest("trance")
	check(world.world_clock.elapsed==elapsed+REST.TRANCE_SECONDS,"eligible four-hour Trance")
	world._hero_class="Wizard"
	world.player_character["class"]="Wizard"
	world.rest_state=REST.new_state("Wizard")
	CAST.register_resources("Wizard",{"INT":16},world.rest_state,world.player_character)
	REST.spend_resource(world.rest_state,CAST.MANA)
	REST.spend_resource(world.rest_state,CAST.MANA)
	world._short_rest_in_progress=true
	world._use_arcane_recovery()
	check(CAST.remaining(world.rest_state,CAST.MANA)==1,"Arcane Recovery restores one mana")
	world._use_arcane_recovery()
	check(CAST.remaining(world.rest_state,CAST.MANA)==1,"Arcane Recovery daily limit")
	world._persist_rest_state()
	var restored:Dictionary=REST.load_state(world._combat_owner_key(),"Wizard",1)
	check(CAST.remaining(restored,CAST.MANA)==1,"rest state persists")
	world._hero_class="Fighter"
	world.player_character["class"]="Fighter"
	check(not preload("res://spell_picker.gd").can_prepare(world),"a Fighter has no spells to prepare")
	print("REST_RECOVERY_REFACTOR_RESULT failures=",failures)
	get_tree().quit(0 if failures.is_empty() else 1)
