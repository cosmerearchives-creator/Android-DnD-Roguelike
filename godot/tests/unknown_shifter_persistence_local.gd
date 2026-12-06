extends Node
const SHIFTER=preload("res://predefined_shifter.gd")
const PROFILE=preload("res://character_profile.gd")
const INV=preload("res://inventory_data.gd")
const WORLD=preload("res://world.tscn")
func _ready()->void:call_deferred("_run")
func fail(why:String)->void:
    printerr("SHIFTER_PERSISTENCE_FAIL ",why)
    get_tree().quit(1)
func _run()->void:
    var cfg:=ConfigFile.new()
    SHIFTER.write(cfg,SHIFTER.BASE)
    cfg.set_value("hero","generation","shifter-combat-persist-%d" % Time.get_ticks_usec())
    if cfg.save("user://hero.cfg")!=OK:fail("hero save failed");return
    var world=WORLD.instantiate()
    add_child(world)
    await get_tree().create_timer(0.95).timeout
    if not world._is_shifter_monk() or world._hero_class!="Monk":fail("Forest runtime not Shifter Monk");return
    var inventory=INV.new()
    if inventory.gold!=5 or inventory.items.size()!=0 or inventory.equipped.size()!=0:
        fail("Unarmed inventory incorrectly initialized "+str([inventory.gold,inventory.items,inventory.equipped]));return
    if world.player_hp!=9 or world.player_max_hp!=9 or world._current_player_ac()!=15:fail("Hero combat stats "+str([world.player_hp,world.player_max_hp,world._current_player_ac()]));return
    if int(world.rest_state.resources[SHIFTER.SHIFT_RESOURCE].remaining)!=1:fail("Shifting use not registered");return
    world._shift_command("Shifting")
    if not bool(world.shifter_shift.get("active",false)) or world.player_temp_hp!=2 or int(world.shifter_shift.uses)!=0:fail("Runtime shifting failed "+str(world.shifter_shift));return
    if int(world.rest_state.resources[SHIFTER.SHIFT_RESOURCE].remaining)!=0:fail("Shifting rest use not spent");return
    world._on_enemy_attack("test",true,1,"Test Bite")
    if world.player_hp!=9 or world.player_temp_hp!=1:fail("Damage did not consume Shifting temporary HP first");return
    world._save_combat_status()
    world._persist_rest_state()
    var combat_save:=ConfigFile.new()
    if combat_save.load("user://combat_status.cfg")!=OK or not bool(combat_save.get_value("combat","shifter_shift",{}).get("active",false)):fail("Active shifting status not persisted");return
    world._shifter_tick(60.0)
    if world.player_temp_hp!=0 or bool(world.shifter_shift.active):fail("Shifting expiration did not remove THP");return
    world._shift_command("Shifting")
    if bool(world.shifter_shift.active):fail("Shifting recast without rest");return
    world.REST.finish_short(world.rest_state)
    world.shifter_shift["uses"]=int(world.rest_state.resources[SHIFTER.SHIFT_RESOURCE].remaining)
    world.player_actions=world.ACTIONS.tick(world.player_actions,6.0)
    if world.shifter_shift.uses!=1:fail("Short rest recharge failed");return
    world._shift_command("Shifting")
    if not bool(world.shifter_shift.active):fail("Recast after rest failed");return
    print("SHIFTER_PERSISTENCE_OK inventory=empty gold=5 HP=9 AC=15 temporary_hp_absorbed=1 rest_recharge=pass saved=pass")
    get_tree().quit(0)
