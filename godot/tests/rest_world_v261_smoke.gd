extends SceneTree
const REST=preload("res://rest_rules.gd")
const INVENTORY=preload("res://inventory_data.gd")
func _initialize()->void:
    call_deferred("_run")

func _run()->void:
    var files:Array=["user://inventory_v1.json","user://world_clock.cfg","user://rest_status.cfg","user://combat_status.cfg"]
    var backups:Dictionary={}
    for relative in files:
        var full:String=ProjectSettings.globalize_path(relative)
        backups[full]=FileAccess.get_file_as_bytes(full) if FileAccess.file_exists(full) else null
    var world:Node3D=(load("res://world.tscn") as PackedScene).instantiate()
    root.add_child(world)
    await process_frame
    assert(is_instance_valid(world.player))
    assert(is_instance_valid(world._rest_popup))
    assert(is_instance_valid(world.menu_panel.find_child("OpenRest",true,false)))
    world.enemies.mobs.clear()
    world.player_conditions.clear()
    world.world_clock.elapsed=0.0
    world._hero_class="Fighter"
    world.player_max_hp=12
    world.player_hp=5
    world.rest_state=REST.new_state("Fighter")
    world._gameplay_active=true
    world._gameplay_started_once=true
    world.menu_panel.show()
    world._open_rest_menu()
    assert(world._rest_popup.visible)
    assert(not world._simulation_active())
    world._begin_rest("short")
    assert(is_equal_approx(world.world_clock.elapsed,REST.SHORT_SECONDS))
    assert(world._short_rest_in_progress)
    var before:int=world.player_hp
    world._spend_rest_hit_die()
    assert(world.player_hp>=before and world.player_hp<=12)
    assert(REST.available_dice(world.rest_state,"Fighter")==0)
    var gear:=INVENTORY.new()
    if gear.count_of("ration")==0:gear.add_item("ration")
    if gear.count_of("bedroll")==0:gear.add_item("bedroll")
    var starting_food:int=gear.count_of("ration")
    world._consume_rest_supply("eat")
    assert(INVENTORY.new().count_of("ration")==starting_food-1)
    assert(float(world.rest_state.food)==1.0)
    world._consume_rest_supply("drink")
    assert(float(world.rest_state.water)==0.5)
    REST.drink(world.rest_state,0.5)
    world._begin_rest("long")
    assert(is_equal_approx(world.world_clock.elapsed,REST.SHORT_SECONDS+REST.LONG_SECONDS))
    assert(world.player_hp==12)
    assert(REST.available_dice(world.rest_state,"Fighter")==1)
    assert(str(world._character_sheet_summary().get("Hit Dice","")).contains("1/1 d10"))
    assert(not world._short_rest_in_progress)
    var elapsed:float=world.world_clock.elapsed
    world._begin_rest("long")
    assert(world.world_clock.elapsed==elapsed)
    assert(not REST.can_long_rest(world.rest_state,world.world_clock.elapsed))
    assert(REST.can_trance("Elf","Drow"))
    assert(not REST.can_trance("Half-Elf",""))
    world._rest_popup.hide()
    world.menu_panel.hide()
    assert(not world._rest_popup.visible)
    world.queue_free()
    await process_frame
    for full in backups:
        if backups[full]==null:
            if FileAccess.file_exists(full):DirAccess.remove_absolute(full)
        else:
            var output:=FileAccess.open(full,FileAccess.WRITE)
            assert(output!=null)
            output.store_buffer(backups[full])
            output.close()
    print("REST_WORLD_V261_SMOKE_PASS")
    quit(0)
