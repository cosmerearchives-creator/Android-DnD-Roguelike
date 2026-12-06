extends SceneTree
const SCREEN=preload("res://origin_character_select.tscn")
const SPELLS=preload("res://level_one_spells.gd")
const ICONS=preload("res://spell_icon_registry.gd")
func _initialize()->void:call_deferred("_run")
func _fail(reason:String)->void:
    printerr("GNOME_CANTRIP_SMOKE_FAIL ",reason)
    quit(1)
func _run()->void:
    root.size=Vector2i(1600,900)
    var ui:=SCREEN.instantiate()
    root.add_child(ui)
    current_scene=ui
    await process_frame
    ui._select(3)
    for step in ["Race","Subrace","Class","Cantrips"]:
        ui._proceed()
        if ui.current_step!=step:
            _fail("navigation "+step)
            return
    if ui.cantrip_grid.columns!=3 or ui.cantrip_grid.get_child_count()!=9:
        _fail("expected 3-column 9-cantrip grid")
        return
    for name in SPELLS.cantrips("Wizard"):
        if not ICONS.PATHS.has(name):
            _fail("icon path missing "+name)
            return
        var button:Button=ui.cantrip_card_buttons[name]
        var icon:TextureRect=button.get_node("SpellIcon") as TextureRect
        if not ICONS.path_for(name).ends_with(".svg") or icon.texture==null:
            _fail("icon texture missing "+name)
            return
    if ICONS.texture_for("Minor Illusion")==null:
        _fail("racial cantrip icon missing")
        return
    if ui.action_button.disabled==false or ui.chosen_wizard_cantrips.size()!=0:
        _fail("unselected cantrips must block proceed")
        return
    for name in ["Fire Bolt","Ray of Frost","Light"]:
        ui._toggle_wizard_cantrip(name)
    if ui.chosen_wizard_cantrips.size()!=3 or ui.action_button.disabled:
        _fail("three selected should allow proceeding")
        return
    ui._toggle_wizard_cantrip("Acid Splash")
    if ui.chosen_wizard_cantrips.size()!=3 or ui.chosen_wizard_cantrips.has("Acid Splash"):
        _fail("fourth cantrip accepted")
        return
    ui._toggle_wizard_cantrip("Ray of Frost")
    if ui.chosen_wizard_cantrips.size()!=2 or not ui.action_button.disabled:
        _fail("deselection did not disable continue")
        return
    ui._toggle_wizard_cantrip("Chill Touch")
    if ui.chosen_wizard_cantrips.size()!=3:
        _fail("replacement selection did not work")
        return
    ui._proceed()
    if ui.current_step!="Spells" or not ui.action_button.disabled:
        _fail("spell selection gate failed")
        return
    var rig:Skeleton3D=ui.model.find_child("Skeleton3D",true,false) as Skeleton3D
    if rig==null or rig.get_bone_count()!=28:
        _fail("original gnome rig modified")
        return
    print("GNOME_CANTRIP_SELECTION_SMOKE_OK icons=10 cards=9 selected=",ui.chosen_wizard_cantrips)
    quit(0)
