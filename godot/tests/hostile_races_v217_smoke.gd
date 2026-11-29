extends SceneTree
const SPAWNER=preload("res://enemy_spawner.gd")
const RACES=preload("res://race_catalog.gd")
const WEAPON=preload("res://weapon_catalog.gd")
const SHARED=preload("res://humanoid_shared_animations.gd")
const LAYERED=preload("res://layered_humanoid_attack.gd")
func _initialize()->void:call_deferred("_run")
func _run()->void:
    var hero:=CharacterBody3D.new()
    root.add_child(hero)
    var enemy:=SPAWNER.new()
    root.add_child(enemy)
    enemy.set_physics_process(false)
    enemy.player=hero
    enemy.rng.seed=24681357
    var races:Dictionary={}
    var spawned:=0
    for i in range(8):
        enemy._spawn(enemy.HOSTILE_MODEL,enemy.HOSTILE_KIND)
        assert(enemy.mobs.size()==i+1)
        var mob:Dictionary=enemy.mobs.back()
        assert(mob.kind==enemy.HOSTILE_KIND)
        assert(mob.race in RACES.races())
        assert(RACES.profile(str(mob.race),str(mob.subrace)).size()>0)
        assert(str(mob.weapon)=="scimitar")
        assert(int(mob.hp)==11 and int(mob.stats.ac)==12)
        var visual:Node3D=mob.body.get_node("CharacterVisual")
        var skeleton:Skeleton3D=SHARED.find_skeleton(visual)
        assert(skeleton!=null and skeleton.get_bone_count()==66)
        var equipped=visual.find_child(WEAPON.ATTACHMENT_NAME,true,false)
        assert(equipped!=null and equipped.get_meta("weapon_item_id")=="scimitar")
        var tree:AnimationTree=mob.layered
        assert(tree!=null and tree.active)
        var anim:AnimationPlayer=mob.animator
        assert(anim.has_animation("Weapon/Right_Hand_Sword_Slash"))
        races[str(mob.race)]=true
        spawned+=1
    assert(races.size()>1)
    enemy._enemy_attack(enemy.mobs[0])
    assert(LAYERED.is_attacking(enemy.mobs[0].layered))
    enemy._set_anim(enemy.mobs[0],"walk")
    assert(LAYERED.is_attacking(enemy.mobs[0].layered))
    print("HOSTILE_RACES_V217_OK 8 player-model raiders, ",races.size()," races, full 66-joint original rig, scimitars, original overlay attack")
    quit(0)
