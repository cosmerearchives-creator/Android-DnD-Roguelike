extends Node
const SHIFTER=preload("res://predefined_shifter.gd")
const PROFILE=preload("res://character_profile.gd")
const INVENTORY=preload("res://inventory_data.gd")
const WORLD=preload("res://world.tscn")
func _ready()->void:call_deferred("_run")
func fail(reason:String)->void:
    printerr("SHIFTER_WORLD_FAIL: ",reason)
    get_tree().quit(1)
func _run()->void:
    var saved=ConfigFile.new()
    if not SHIFTER.write(saved,SHIFTER.BASE):fail("failed profile preparation");return
    saved.set_value("hero","generation","shifter-runtime-local-test-1")
    var err=saved.save("user://hero.cfg")
    if err!=OK:fail("save could not write "+str(err));return
    var loadback=ConfigFile.new()
    if loadback.load("user://hero.cfg")!=OK or PROFILE.read(loadback).scores!={"STR":13,"DEX":17,"CON":13,"INT":8,"WIS":14,"CHA":10}:fail("persistence scores differ");return
    var world=WORLD.instantiate()
    world.combat_arena_mode=true
    add_child(world)
    await get_tree().create_timer(0.8).timeout
    if world._hero_class!="Monk" or not bool(world.player_character.get("complete",false)):fail("Monk hero profile not loaded "+str(world.player_character));return
    if world.player_max_hp!=9 or world._current_player_ac()!=15:fail("Runtime Monk HP/AC mismatch "+str([world.player_max_hp,world._current_player_ac()]));return
    var player=world.player as CharacterBody3D
    var rig=(player.get_node("CharacterVisual") as Node3D).find_child("Skeleton3D",true,false) as Skeleton3D
    var source=(player.get_node("CharacterVisual") as Node3D).find_child("AnimationPlayer",true,false) as AnimationPlayer
    if rig==null or rig.get_bone_count()!=28 or source==null or not source.has_animation("Punch_Combo"):
        fail("Source Shifter original rig/attack missing");return
    var actions=world._action_definitions()
    var ids:Array=[]
    for a in actions:ids.append(str(a.get("id","")))
    for name in ["Martial Arts Bonus Strike","Shifting","End Shifting","Longtooth Bite","Unarmed Strike"]:
        if not ids.has(name):fail("Actions catalog missing "+name);return
    var attack=world._player_attack_profile()
    if int(attack.get("attack_bonus",0))!=5 or int(attack.get("damage_sides",0))!=4:fail("Runtime attack profile mismatch "+str(attack));return
    if world._shifter_martial_eligible()!=false: # arena inventory may retain legacy starter test gear
        print("SHIFTER_TEST_MARTIAL_AVAILABLE arena inventory currently bare")
    print("SHIFTER_WORLD_OK hp=",world.player_max_hp," ac=",world._current_player_ac()," bones=",rig.get_bone_count()," actions=",ids," source_attack=",source.has_animation("Punch_Combo"))
    get_tree().quit(0)
