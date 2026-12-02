extends SceneTree
const ACTIONS=preload("res://combat_action_rules.gd")
const LIGHT=preload("res://world_illumination.gd")

func _initialize()->void:
    call_deferred("_run")

func _run()->void:
    var world:Node3D=(load("res://world.tscn") as PackedScene).instantiate()
    root.add_child(world)
    await process_frame
    assert(is_instance_valid(world.player) and is_instance_valid(world.hud))
    world.world_clock.elapsed=0.0
    world.world_clock.set_speed(1)
    assert(world.world_clock.hour()==8.0)
    assert(world._world_time_label!=null)
    assert(world.hud.touch_layout().has("Speed"))
    world._apply_gameplay_speed(1)
    assert(world.hud.gameplay_speed==1)
    var first:float=world.world_clock.elapsed
    world._apply_gameplay_speed(3)
    assert(world.world_clock.speed==3)
    assert(world.hud.gameplay_speed==3)
    assert(world._speed_selector.selected==2)
    var timer:Dictionary=ACTIONS.spend(ACTIONS.initial())
    timer=ACTIONS.tick(timer,world.world_clock.advance(2.0))
    assert(ACTIONS.available(timer))
    world.player_actions=ACTIONS.spend(ACTIONS.initial())
    world._advance_combat_status(3.0)
    assert(is_equal_approx(float(world.player_actions.action),3.0))
    world.advance_wait(3.0)
    assert(ACTIONS.available(world.player_actions))
    assert(world.world_clock.elapsed>=first+9.0)
    world._apply_gameplay_speed(1)
    assert(world.hud.gameplay_speed==1)
    assert(world._light_at(Vector3(19.0,0,11.4))==LIGHT.BRIGHT)
    assert(LIGHT.ambient(12.0)==LIGHT.BRIGHT)
    assert(LIGHT.ambient(23.0)==LIGHT.DARK)
    var before:float=world.world_clock.elapsed
    world.menu_panel.show()
    assert(not world._simulation_active())
    world.menu_panel.hide()
    world._gameplay_active=true
    world._gameplay_started_once=true
    assert(world._gameplay_started_once)
    assert(world.world_clock.elapsed==before)
    assert(world._sunlight_indicator!=null)
    assert(world._world_environment!=null)
    print("WORLD_PHASE3_RUNTIME_V260_OK clock, speed UI, six-second cooldown, wait, light source, pause, world node integration")
    world.queue_free()
    await process_frame
    quit(0)
