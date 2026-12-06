extends Node
const SHIFTER=preload("res://predefined_shifter.gd")
const PROFILE=preload("res://character_profile.gd")
const ACTIONS=preload("res://combat_action_rules.gd")
const REST=preload("res://rest_rules.gd")
const CORE=preload("res://character_rules.gd")
func _ready()->void:call_deferred("_run")
func fail(reason:String)->void:
    printerr("UNKNOWN_SHIFTER_RULES_FAIL: ",reason)
    get_tree().quit(1)
func _run()->void:
    var p:Dictionary=SHIFTER.profile()
    if p.is_empty() or p.scores!={"STR":13,"DEX":17,"CON":13,"INT":8,"WIS":14,"CHA":10}:fail("Approved final scores invalid: "+str(p.scores));return
    if int(p.hp)!=9 or int(p.ac)!=15 or int(p.unarmed_attack_bonus)!=5 or int(p.initiative)!=3 or int(p.mana)!=0:fail("Derived level 1 stats incorrect: "+str(p));return
    var cfg:=ConfigFile.new()
    if not SHIFTER.write(cfg,SHIFTER.BASE):fail("Could not create saved profile");return
    cfg.set_value("hero","generation","shifter-rules-test")
    var stored:Dictionary=PROFILE.read(cfg)
    if stored.get("scores",{})!=p.scores or not bool(stored.get("complete",false)) or PROFILE.level_one_max_hp(stored,"Monk")!=9:fail("Save read/derived HP mismatch: "+str(stored));return
    if not PROFILE.class_choice_valid(stored):fail("Monk class choice invalid: "+str(stored));return
    var skills:Array=PROFILE.skills_for(stored)
    for needed in ["Insight","Religion","Intimidation","Medicine","Survival"]:
        if not needed in skills:fail("Missing skill "+needed);return
    var adjusted:Array=[15,15,13,8,14,10]
    if SHIFTER.profile(adjusted).scores.STR!=16 or SHIFTER.profile(adjusted).ac!=15:fail("Adjusted score should recalc derived values");return
    if SHIFTER.unarmored_ac(p.scores)!=15 or SHIFTER.unarmored_ac(p.scores,"leather_armor")!=-1 or SHIFTER.unarmored_ac(p.scores,"",true)!=-1:fail("Unarmored defense incorrectly applies in armor or shield");return
    if SHIFTER.martial_die(1)!=4 or SHIFTER.martial_die(5)!=6 or SHIFTER.martial_die(11)!=8 or SHIFTER.martial_die(17)!=10:fail("Martial dice progression wrong");return
    if SHIFTER.attack(p.scores).damage_sides!=4 or SHIFTER.attack(p.scores,17,true).damage_sides!=10 or SHIFTER.attack(p.scores,1,true).damage_sides!=6:fail("Bite or attack dice wrong");return
    var rng:=RandomNumberGenerator.new()
    rng.seed=1609
    var a=SHIFTER.roll_attack(rng,p.scores,1,1,false)
    var b=SHIFTER.roll_attack(rng,p.scores,1,1,true)
    if a.bonus!=5 or b.bonus!=5 or a.type!="bludgeoning" or b.type!="piercing" or a.roll==b.roll and a.damage==b.damage:fail("Independent attacks not functioning "+str([a,b]));return
    var shift=SHIFTER.new_shift_state()
    var actions=ACTIONS.initial()
    if not SHIFTER.begin_shifting(shift,actions,p.scores,1) or int(shift.temp_hp)!=2 or not bool(shift.active) or int(shift.uses)!=0 or int(actions.bonus)!=6:fail("Shifting activation error "+str(shift));return
    if SHIFTER.begin_shifting(shift,actions,p.scores,1):fail("Duplicate shifting use allowed");return
    if SHIFTER.absorb(shift,1)!=0 or int(shift.temp_hp)!=1 or SHIFTER.absorb(shift,3)!=2:fail("Temp HP damage absorption wrong");return
    SHIFTER.tick_shifting(shift,60.0)
    if bool(shift.active) or int(shift.temp_hp)!=0:fail("Shifting did not expire");return
    var rest:=REST.new_state("Monk",1)
    REST.register_resource(rest,SHIFTER.SHIFT_RESOURCE,1,"short")
    if not REST.spend_resource(rest,SHIFTER.SHIFT_RESOURCE):fail("Rest resource unable to spend");return
    REST.finish_short(rest)
    if int(rest.resources[SHIFTER.SHIFT_RESOURCE].remaining)!=1:fail("Short rest failed to replenish Shifting");return
    print("UNKNOWN_SHIFTER_RULES_OK ability=",p.scores," HP=",p.hp," AC=",p.ac," attack=",p.unarmed_attack_bonus," martial_die=",SHIFTER.martial_die(1)," bite=",SHIFTER.attack(p.scores,1,true)," skills=",skills)
    get_tree().quit(0)
