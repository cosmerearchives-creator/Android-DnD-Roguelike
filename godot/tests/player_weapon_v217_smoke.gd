extends SceneTree
const WEAPONS=preload("res://weapon_catalog.gd")
const LAYERED=preload("res://layered_humanoid_attack.gd")
func _initialize()->void:call_deferred("_run")
func _run()->void:
    var world:Node3D=(load("res://world.tscn") as PackedScene).instantiate()
    root.add_child(world)
    await process_frame
    var visual:Node3D=world.player.get_node("CharacterVisual")
    var equipped:Node=visual.find_child(WEAPONS.ATTACHMENT_NAME,true,false)
    var selected:String=str(world.player_weapon_item)
    assert(equipped!=null)
    assert(str(equipped.get_meta("weapon_item_id"))==selected)
    var anim:AnimationPlayer=visual.get_node("SharedHumanoidAnimations")
    var layer:AnimationTree=visual.get_node(LAYERED.NODE_NAME)
    assert(anim.has_animation(WEAPONS.attack_clip(selected)))
    assert(layer.active)
    world.player_actions=world.ACTIONS.initial()
    world.attack=0
    world._attack_once()
    assert(LAYERED.is_attacking(layer))
    var graph:AnimationNodeBlendTree=layer.tree_root
    assert(str((graph.get_node("strike_clip") as AnimationNodeAnimation).animation)==WEAPONS.attack_clip(selected))
    assert(is_equal_approx(world.attack,world.TEST_ATTACK_COOLDOWN_SECONDS))
    world._on_equipment_changed("Main Hand","dagger")
    assert(world.player_weapon_item=="dagger")
    var mounted=visual.find_child(WEAPONS.ATTACHMENT_NAME,true,false)
    assert(mounted!=null and mounted.get_meta("weapon_item_id")=="dagger")
    world.player_actions=world.ACTIONS.initial()
    world.attack=0
    world._attack_once()
    assert(str((graph.get_node("strike_clip") as AnimationNodeAnimation).animation)=="Weapon/Dagger_Stab")
    print("PLAYER_WEAPON_V217_OK initial saved equipped weapon, live equip swap, full authored dagger attack and shared six-second action cooldown")
    quit(0)
