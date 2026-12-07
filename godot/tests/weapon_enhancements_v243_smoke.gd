extends SceneTree
## v0.3.243: 2014 weapon data, magic probabilities, stats, glow and hit-direction signals.
const RULES=preload("res://weapon_stats.gd")
const CATALOG=preload("res://item_catalog.gd")
const COMBAT=preload("res://creature_combat_stats.gd")
const INVENTORY=preload("res://inventory_data.gd")
const FEEDBACK=preload("res://damage_feedback.gd")
const SPAWNER=preload("res://enemy_spawner.gd")
const WEAPONS=preload("res://weapon_catalog.gd")
func _initialize()->void:call_deferred("_test")
func _fail(msg:String)->void:
    printerr("WEAPON_ENHANCEMENTS_V243_FAIL: "+msg)
    quit(1)
func _test()->void:
    var ids:Dictionary={}
    for id in CATALOG.ITEMS:
        if str(CATALOG.ITEMS[id].get("type",""))=="Weapon":
            ids[id]=true
            if RULES.data(id).is_empty():
                _fail("Missing 2014 weapon stats for "+id);return
    if ids.size()!=38 or RULES.RAW.size()!=ids.size() or not ids.has("mindcrystal_staff"):
        _fail("Catalog must include 37 standard weapons and the Mindcrystal Staff");return
    if RULES.data("mindcrystal_staff")!=RULES.data("quarterstaff"):
        _fail("Mindcrystal Staff must use standard quarterstaff stats");return
    var longsword:Dictionary=RULES.data("longsword")
    if int(longsword.damage_sides)!=8 or int(longsword.versatile_sides)!=10 or int(longsword.reach_ft)!=5:
        _fail("Longsword PHB rules");return
    var sword:Dictionary=RULES.attack_profile("greatsword",3,2,true,2)
    if int(sword.damage_dice)!=2 or int(sword.damage_sides)!=6 or int(sword.attack_bonus)!=7 or int(sword.damage_bonus)!=5:
        _fail("Enhanced greatsword combat");return
    var untrained:Dictionary=RULES.attack_profile("rapier",3,2,false,2)
    if int(untrained.attack_bonus)!=5 or int(untrained.damage_bonus)!=5:
        _fail("Proficiency must affect attacks, not damage");return
    if not RULES.is_proficient("longbow","Wizard","Elf","High Elf") or RULES.is_proficient("longbow","Wizard","Human",""):
        _fail("Racial weapon proficiency");return
    if not RULES.is_proficient("maul","Fighter") or RULES.is_proficient("maul","Wizard"):
        _fail("Class weapon proficiency");return
    if int(RULES.data("whip").reach_ft)!=10 or int(RULES.data("net").damage_dice)!=0:
        _fail("Reach or net special rules");return
    var rng:=RandomNumberGenerator.new()
    rng.seed=243
    var counts:=[0,0,0,0]
    for i in 10000:
        counts[RULES.roll_enhancement(rng)]+=1
    for i in 4:
        if absf(float(counts[i])/10000.0-[0.75,0.20,0.04,0.01][i])>0.012:
            _fail("Unexpected rarity probability: "+str(counts));return
    var one:Dictionary=RULES.attack_profile("blowgun",1,2,true,3)
    if COMBAT.damage_roll(rng,one,false)!=5 or COMBAT.damage_roll(rng,one,true)!=5:
        _fail("Enhancement damage/critical calculation");return
    var gear:=INVENTORY.new()
    # No inventory mutation here; production user:// saves stay untouched.
    gear.items=[{"id":"longsword","variant":1,"count":1,"enhancement":2}]
    gear.select("longsword",1,2)
    if gear.selected_stack().is_empty() or int(gear.selected_stack().enhancement)!=2:
        _fail("Magic inventory stack identity");return
    gear.select("longsword",1,3)
    if not gear.selected_stack().is_empty():
        _fail("Different enhancements must not share a stack");return
    if OS.get_environment("FOH_TEST_DISPOSABLE_PROFILE")=="1":
        var original:String=FileAccess.get_file_as_string(INVENTORY.STORAGE)
        var demo:=INVENTORY.new()
        demo.items.clear()
        demo.equipped.clear()
        demo.equipped_variants.clear()
        demo.equipped_enhancements.clear()
        demo.add_item("longsword",0,0)
        demo.add_item("longsword",0,2)
        demo.add_item("longsword",0,2)
        demo.select("longsword",0,2)
        demo.set_slot("Main Hand","longsword")
        var loaded:=INVENTORY.new()
        var good:bool=loaded.items.size()==2 and loaded.count_of("longsword")==3 and loaded.equipped_enhancement("Main Hand")==2 and loaded.equipped_variant("Main Hand")==0
        var restore:=FileAccess.open(INVENTORY.STORAGE,FileAccess.WRITE)
        if restore!=null:
            restore.store_string(original)
            restore.close()
        if not good:
            _fail("Loot stacking or enhancement save/load migration");return
    var overlay:=FEEDBACK.new()
    root.add_child(overlay)
    await process_frame
    overlay.indicate(Vector3(8,0,-8),Vector3.ZERO,Basis.IDENTITY)
    if overlay.edges.z<=0.65 or overlay.edges.y<=0.65 or overlay.edges.x>0.01:
        _fail("Camera-relative right/front direction");return
    overlay._process(0.5)
    if overlay.edges.length_squared()>0.00001:
        _fail("Red border did not fade");return
    overlay.queue_free()
    var enemy:=SPAWNER.new()
    root.add_child(enemy)
    enemy.rng.seed=4243
    for i in 120:
        var weapon:Dictionary=enemy.random_hostile_weapon()
        if not ids.has(str(weapon.id)) or int(weapon.enhancement)<0 or int(weapon.enhancement)>3:
            _fail("Enemy weapon enhancement not rolled");return
    enemy.queue_free()
    if RULES.color_for(1)!=Color("#36d360") or RULES.color_for(2)!=Color("#298aff") or RULES.color_for(3)!=Color("#f4d52d"):
        _fail("Enhancement colors");return
    print("WEAPON_ENHANCEMENTS_V243_OK weapons=",ids.size()," rolls=",counts," proficiency, critical damage, magic stack, hit edges, palette")
    quit(0)
