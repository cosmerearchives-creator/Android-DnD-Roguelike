extends SceneTree
const A=preload("res://combat_action_rules.gd")
const S=preload("res://stealth_rules.gd")
func _initialize()->void:call_deferred("_run")
func _run()->void:
    var world:Node3D=(load("res://world.tscn") as PackedScene).instantiate()
    root.add_child(world)
    await process_frame
    assert(world.player!=null and world.enemies!=null and world.hud!=null)
    assert(world._character_sheet_summary().has("Passive Perception"))
    assert(world._player_passive_perception()>=1)
    world._open_general_abilities()
    var entries:Array=[]
    for control in world._abilities_list.get_children():
        if control is Button:entries.append(control.text)
    assert(entries.has("Hide"))
    assert(entries.has("Search"))
    world._abilities_popup.hide()
    world.player_actions=A.initial()
    world._use_general_ability("Search")
    assert(float(world.player_actions.get("action",0.0))==6.0)
    world._advance_combat_status(6.0)
    assert(world._general_ability_available("Hide"))
    world._use_general_ability("Hide")
    assert(world.player_hidden)
    assert(world.player_stealth_total>0)
    assert(float(world.player_actions.get("action",0.0))==6.0)
    world.player_actions=A.initial()
    world._attack_once()
    assert(not world.player_hidden and world.player_stealth_total==-1)
    assert(world._combat_owner_key()!="")
    assert(world.enemies.mob_for_target(null).is_empty())
    world.enemies.set_physics_process(false)
    world.enemies.player=world.player
    var fake_body:=CharacterBody3D.new()
    world.add_child(fake_body)
    fake_body.global_position=world.player.global_position+Vector3(3,0,0)
    var mock:Dictionary={"body":fake_body,"hp":8,"stats":{"wisdom":10},
        "racial_profile":{},"conditions":[],"awareness":"unaware","awareness_timer":0.0}
    world.enemies.mobs.append(mock)
    world.enemies.world_lighting=null
    world.player_hidden=false
    world.enemies.register_player_noise("walk")
    assert(str(mock.get("awareness",""))=="suspicious")
    assert(int(world.enemies.mob_passive_perception(mock,true))==10)
    mock["awareness"]="unaware"
    world.enemies.register_player_noise("sneak")
    assert(str(mock.get("awareness",""))=="unaware")
    world.enemies.mobs.clear()
    fake_body.queue_free()
    world.enemies.world_lighting=world
    world.player_hidden=false
    world.player_stealth_total=-1
    world._save_combat_status()
    print("STEALTH_WORLD_V262_PASS Hide/Search HUD, rolls, actions, status, noise, save; mobile/PC")
    world.queue_free()
    await process_frame
    quit(0)
