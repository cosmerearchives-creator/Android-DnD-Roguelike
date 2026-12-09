extends SceneTree
# Lightweight visual regression on the real player-status and enemy-spawner scripts.
const STATUS=preload("res://world_player_status.gd")
const SPAWNER=preload("res://enemy_spawner.gd")
func _initialize()->void:call_deferred("_run")
func fail(reason:String)->void:
    printerr("ENEMY_VISUAL_REVEAL_V291_FAIL "+reason)
    quit(1)
func _run()->void:
    var game:=preload("res://tests/v291_visibility_harness_local.gd").new()
    root.add_child(game)
    var player:=CharacterBody3D.new()
    game.add_child(player)
    var enemies:=SPAWNER.new()
    game.add_child(enemies)
    game.player=player
    game.enemies=enemies
    enemies.set_physics_process(false)
    enemies.initial_population=true
    enemies.initial_remaining=0
    enemies.player=player
    var status:=STATUS.new()
    game.add_child(status)
    # Both modules use their real parent game node for initial setup.
    var body:=CharacterBody3D.new()
    enemies.add_child(body)
    body.position=Vector3(25,0,0)
    var visual:=Node3D.new()
    visual.name="CharacterVisual"
    body.add_child(visual)
    var mob:Dictionary={
        "body":body,"kind":"Twig Blight","hp":4,"max_hp":4,
        "conditions":[],"actions":{},"hidden":true,"spotted_by_player":false,
        "stats":{"aggressive":false},"attack_cooldown":1.0,
        "attack_anim":0.0,"mobile_anim_sleeping":false,"mobile_anim_elapsed":0.0,
        "last_anim_state":"","direction":Vector3.ZERO,"timer":10.0,
        "speed":0.0,"visual_rest_position":Vector3.ZERO,
        "animator":null,"layered":null
    }
    enemies.mobs=[mob]
    body.visible=false
    status._refresh_enemy_visibility()
    if not body.visible:
        fail("refresh still hides an enemy");return
    visual.visible=false
    enemies._physics_process(0.016)
    if not visual.visible:
        fail("distant mobile sleep still hides an enemy mesh");return
    if not bool(mob.get("mobile_anim_sleeping",false)):
        fail("distant animation processing no longer throttles");return
    # Even on subsequent frames without a sleep-state transition, remove
    # the old hidden visual flag left by previous Android sessions.
    visual.visible=false
    enemies._physics_process(0.016)
    if not visual.visible:
        fail("already-sleeping mobile creature stays invisible");return
    status._refresh_enemy_visibility()
    if not body.visible or not visual.visible:
        fail("visibility lost after updates");return
    print("ENEMY_VISUAL_REVEAL_V291_OK body_visible=true mesh_visible=true distant_animation_sleeping=true")
    quit(0)
