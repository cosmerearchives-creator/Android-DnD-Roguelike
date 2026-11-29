extends SceneTree
const RACES=preload("res://race_catalog.gd")
const AP=preload("res://character_appearance.gd")
func _initialize()->void:call_deferred("_run")
func _run()->void:
    root.size=Vector2i(1673,940)
    assert(RACES.races().size()==17)
    assert(RACES.PROFILES.size()==23)
    assert(RACES.MISSING_SUBRACES.size()==11)
    for name in RACES.races():
        var subs:Array=RACES.subraces(str(name))
        if subs.is_empty():
            assert(not RACES.profile(str(name),"").is_empty())
        else:
            for subrace in subs:
                var prof:Dictionary=RACES.profile(str(name),str(subrace))
                assert(not prof.is_empty())
                assert((prof["skin_colors"] as Array).size()==6)
                assert(int(prof["height_min"])<=int(prof["height_max"]))
    var rng:=RandomNumberGenerator.new()
    rng.seed=7821
    for race in RACES.races():
        var subs:Array=RACES.subraces(str(race))
        if subs.is_empty():subs=[""]
        for sub in subs:
            var prof:Dictionary=RACES.profile(str(race),str(sub))
            for k in range(60):
                var roll:Dictionary=RACES.roll(str(race),str(sub),rng)
                var inches:int=int(roll["height_inches"])
                assert(inches>=int(prof["height_min"]) and inches<=int(prof["height_max"]))
                assert(roll["skin_slot"]>=0 and roll["skin_slot"]<6)
                assert((roll["skin_color"] as Color) in RACES.tones(str(race),str(sub)))
                assert(is_equal_approx(float(roll["height_scale"]),float(inches)/68.0))
                assert(is_equal_approx(float(roll["weight_lb"]),float(prof["weight_lb"])))
                assert(is_equal_approx(float(roll["frame_scale"]),float(prof["frame"])))
    var previous:Dictionary=AP.settings()
    var ui:Control=(load("res://creator_workshop.tscn") as PackedScene).instantiate()
    root.add_child(ui)
    await process_frame
    # Start the fixture with no prior selection, regardless of user save.
    ui.appearance["race"]=""
    ui.appearance["subrace"]=""
    ui.appearance["race_saved_states"]={}
    ui.appearance["race_last_subrace"]={}
    ui._select_page("Race")
    assert(ui._race_menu.visible)
    assert(ui._race_header.text=="Race")
    assert(ui._race_menu.get_node("RaceList").get_child_count()==17)
    for c in ui.category_controls.values():assert(not c.visible)
    ui._choose_race("Elf")
    assert(ui.appearance["race"]=="Elf" and ui.appearance["subrace"]=="High Elf")
    assert(ui.appearance["ears"]==3)
    assert(ui.controls.get_node_or_null("SubraceDrow") is Button)
    ui._choose_subrace("Drow")
    assert(ui.appearance["subrace"]=="Drow")
    assert(ui.selected_height_inches>=55 and ui.selected_height_inches<=65)
    var drow_color:Color=ui.appearance["skin_color"]
    assert(drow_color in RACES.tones("Elf","Drow"))
    ui._show_category("Skin Tone")
    for i in range(6):
        var item:Button=ui.controls.get_node("SkinSlot%d" % i)
        assert(not item.disabled)
    var original_hair:Array=ui.appearance["hair_offsets"].duplicate()
    var original_beard:Array=ui.appearance["beard_offsets"].duplicate()
    ui.controls.get_node("SkinSlot0").pressed.emit()
    assert(ui.appearance["skin_slot"]==0)
    assert(ui.appearance["skin_color"]==RACES.tones("Elf","Drow")[0])
    ui.appearance["height_scale"]=60.0/68.0
    ui.selected_height_inches=60.0
    ui._select_page("Race")
    ui._choose_race("Goblin")
    assert(ui.appearance["race"]=="Goblin" and ui.appearance["subrace"]=="")
    assert(ui.selected_height_inches>=43 and ui.selected_height_inches<=49)
    assert(is_equal_approx(ui.selected_weight_lb,109.0) and is_equal_approx(float(ui.appearance["frame_scale"]),0.63))
    assert(ui.appearance["ears"]==4)
    ui._choose_race("Elf")
    assert(ui.appearance["subrace"]=="Drow")
    assert(is_equal_approx(ui.selected_height_inches,60.0))
    assert(ui.appearance["skin_color"]==RACES.tones("Elf","Drow")[0])
    assert(ui.appearance["hair_offsets"]==original_hair)
    assert(ui.appearance["beard_offsets"]==original_beard)
    ui._choose_race("Dwarf")
    assert(ui.appearance["subrace"]=="Hill Dwarf")
    assert(RACES.incomplete(str(ui.appearance["subrace"])))
    assert(ui.controls.find_child("SubraceHillDwarf",true,false).text.ends_with("!"))
    assert(ui.appearance["frame_scale"]==1.5)
    var reloaded:Dictionary=AP.settings()
    assert(reloaded["race"]=="Dwarf" and reloaded["subrace"]=="Hill Dwarf")
    assert((reloaded["race_last_subrace"] as Dictionary).get("Elf","")=="Drow")
    assert((reloaded["race_saved_states"] as Dictionary).has("Elf|Drow"))
    assert(is_equal_approx(float(reloaded["height_scale"]),float(ui.appearance["height_scale"])))
    assert(reloaded["skin_color"]==ui.appearance["skin_color"])
    ui._select_page("Appearance")
    assert(not ui._race_menu.visible)
    assert(ui._race_header.text=="Appearance")
    for c in ui.category_controls.values():assert(c.visible)
    AP.save(previous)
    print("RACE_V215_SMOKE_OK 17 parents, 23 complete profiles, 11 marked inherited, random rolls, UI, persistence, ear and fitting")
    quit(0)
