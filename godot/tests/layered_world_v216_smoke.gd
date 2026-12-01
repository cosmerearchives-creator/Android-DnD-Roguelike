extends SceneTree
const LAYERED=preload("res://layered_humanoid_attack.gd")
const SPAWNER=preload("res://enemy_spawner.gd")
func _initialize()->void:call_deferred("_run")
func _run()->void:
    var world=(load("res://world.tscn") as PackedScene).instantiate()
    root.add_child(world)
    await process_frame
    var player:CharacterBody3D=world.player
    assert(is_instance_valid(player))
    var model:Node3D=player.get_node("CharacterVisual")
    var layer:=model.get_node_or_null(LAYERED.NODE_NAME) as AnimationTree
    assert(layer!=null and layer.active)
    var original_cooldown:float=world.TEST_ATTACK_COOLDOWN_SECONDS
    world.pc_mode=false
    world.stick=Vector2(0.7,0.1)
    world.player_actions=world.ACTIONS.initial()
    world.attack=0.0
    world.jump_animation_left=0.0
    var start:Vector3=player.position
    world._attack_once()
    assert(LAYERED.is_attacking(layer))
    assert(is_equal_approx(world.attack,original_cooldown))
    world._physics_process(0.016)
    var anim_name:String=str((layer.tree_root as AnimationNodeBlendTree).get_node("locomotion").animation)
    print("PLAYER_LAYER_MOVING ",anim_name," speed ",world.WALK_SPEED," attack ",LAYERED.is_attacking(layer)," start ",start," now ",player.position)
    assert(anim_name.begins_with("Movement_Walk"))
    assert(LAYERED.is_attacking(layer))
    assert(player.position.distance_to(start)>0.001)
    var enemy:Node3D=SPAWNER.new()
    root.add_child(enemy)
    enemy.player=player
    enemy._spawn("res://assets/goblin_warrior.glb","Goblin Warrior")
    assert(enemy.mobs.size()==1)
    var mob:Dictionary=enemy.mobs[0]
    var enemy_layer:AnimationTree=mob.layered
    assert(enemy_layer!=null and enemy_layer.active)
    enemy._enemy_attack(mob)
    assert(is_equal_approx(float(mob.attack_anim),float(mob.stats.attack_interval)))
    assert(LAYERED.is_attacking(enemy_layer))
    enemy._set_anim(mob,"walk")
    assert(LAYERED.is_attacking(enemy_layer))
    var enemy_move:String=str((enemy_layer.tree_root as AnimationNodeBlendTree).get_node("locomotion").animation)
    assert(enemy_move=="Movement_WalkMale_01_Standard")
    LAYERED.step(enemy_layer,0.25)
    assert(LAYERED.is_attacking(enemy_layer))
    LAYERED.step(enemy_layer,2.0)
    assert(not LAYERED.is_attacking(enemy_layer))
    print("LAYERED_WORLD_V216_OK full player movement while attacking, shared six-second action cooldown, goblin chase during 1.5s overlay")
    quit(0)
