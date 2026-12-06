extends Node
const SOURCE=preload("res://assets/origin_preview_local/unknown_shifter_source.glb")
const WORLD=preload("res://world.tscn")
const SHIFTER=preload("res://predefined_shifter.gd")
const INVENTORY=preload("res://inventory_data.gd")
func _ready()->void:call_deferred("_run")
func fail(why:String)->void:
    printerr("SHIFTER_ATTACK_FAIL ",why)
    get_tree().quit(1)
func _run()->void:
    var cfg:=ConfigFile.new()
    SHIFTER.write(cfg)
    cfg.set_value("hero","generation","shifter-attack-%d" % Time.get_ticks_usec())
    if cfg.save("user://hero.cfg")!=OK:fail("Could not store sample hero");return
    var world=WORLD.instantiate()
    world.combat_arena_mode=true
    add_child(world)
    await get_tree().create_timer(0.9).timeout
    if not world._is_shifter_monk():fail("not Monk Shifter");return
    var original:=SOURCE.instantiate() as Node3D
    var original_rig:=original.find_child("Skeleton3D",true,false) as Skeleton3D
    var own_rig:=world.player.find_child("Skeleton3D",true,false) as Skeleton3D
    for i in original_rig.get_bone_count():
        if own_rig.get_bone_name(i)!=original_rig.get_bone_name(i) or own_rig.get_bone_parent(i)!=original_rig.get_bone_parent(i) or not own_rig.get_bone_rest(i).is_equal_approx(original_rig.get_bone_rest(i)):
            fail("rig mismatch at original joint "+str(i));return
    if not world._shifter_martial_eligible():fail("eligible unarmed Monk rejected");return
    var primary=world._player_attack_profile()
    if int(primary.attack_bonus)!=5 or int(primary.damage_sides)!=4 or primary.attack_type!="bludgeoning":fail("wrong primary attack "+str(primary));return
    world.player_actions=world.ACTIONS.initial()
    world.monk_bonus_ready=true
    var before=world.player_actions.duplicate()
    world._shift_command("Martial Arts Bonus Strike")
    if float(world.player_actions.bonus)!=6 or world.monk_bonus_ready:fail("Bonus action/cooldown not consumed");return
    world.player_actions=world.ACTIONS.initial()
    world._shift_command("Shifting")
    if not bool(world.shifter_shift.active):fail("No shifted state");return
    world.monk_bonus_ready=true
    world.player_actions["bonus"]=0.0
    world._shift_command("Martial Arts Bonus Strike")
    if not world.monk_bonus_ready:fail("Invalid unarmed bonus strike consumed while shifted");return
    world._shift_command("Longtooth Bite")
    if world.monk_bonus_ready or float(world.player_actions.bonus)!=6.0:fail("Bite did not consume substituted bonus action");return
    var bite=SHIFTER.attack(world.player_character.scores,1,true)
    if bite.damage_sides!=6 or bite.attack_type!="piercing":fail("Bite damage wrong");return
    print("SHIFTER_ATTACK_OK source_rig=",own_rig.get_bone_count()," primary=",primary," shifted_bite=",bite," bonus_cooldown=6")
    get_tree().quit(0)
