extends SceneTree
const SCREEN=preload("res://origin_character_select.tscn")
const SPELLS=preload("res://level_one_spells.gd")
const ICONS=preload("res://spell_icon_registry.gd")
func _initialize()->void:call_deferred("_run")
func _fail(message:String)->void:
    printerr("GNOME_SPELL_SELECTION_SMOKE_FAIL ",message)
    quit(1)
func _run()->void:
    root.size=Vector2i(1600,900)
    var ui:=SCREEN.instantiate()
    root.add_child(ui)
    current_scene=ui
    await process_frame
    ui._select(3)
    if ui.back_button.visible:
        _fail("Back visible on Origin")
        return
    for step in ["Race","Subrace","Class","Cantrips"]:
        ui._proceed()
        if ui.current_step!=step or not ui.back_button.visible:
            _fail("forward navigation "+step)
            return
    for cantrip in ["Fire Bolt","Light","Chill Touch"]:
        ui._toggle_wizard_cantrip(cantrip)
    var summary:RichTextLabel=ui.summary_chosen
    if not (summary.text.contains("Minor Illusion") and summary.text.contains("Fire Bolt") and summary.text.contains("Chill Touch")):
        _fail("selected cantrips not in right summary")
        return
    ui._proceed()
    if ui.current_step!="Spells" or not ui.spell_view.visible or not ui.action_button.disabled:
        _fail("spell screen not ready")
        return
    if ui.spell_grid.columns!=3 or ui.spell_grid.get_child_count()!=17:
        _fail("three-column 17-spell grid incorrect")
        return
    for name in SPELLS.first_level("Wizard"):
        var icon:TextureRect=(ui.spell_card_buttons[name] as Button).get_node("SpellIcon") as TextureRect
        if not ICONS.path_for(str(name)).ends_with(".svg") or icon.texture==null:
            _fail("missing stable icon for "+str(name))
            return
    for name in ["Magic Missile","Shield","Sleep","Grease","Detect Magic","Mage Armor"]:
        ui._toggle_wizard_spell(name)
    if ui.chosen_wizard_spells.size()!=6 or ui.action_button.disabled:
        _fail("exactly six required")
        return
    ui._toggle_wizard_spell("Jump")
    if ui.chosen_wizard_spells.has("Jump") or ui.chosen_wizard_spells.size()!=6:
        _fail("seventh spell accepted")
        return
    if not (summary.text.contains("Fire Bolt") and summary.text.contains("Minor Illusion") and summary.text.contains("Magic Missile") and summary.text.contains("Detect Magic")):
        _fail("cantrip and spell names missing from right-hand list")
        return
    ui._toggle_wizard_spell("Grease")
    if not ui.action_button.disabled or ui.chosen_wizard_spells.size()!=5:
        _fail("deselection should gate continue")
        return
    ui._toggle_wizard_spell("Jump")
    if ui.chosen_wizard_spells.size()!=6:
        _fail("replacement spell failed")
        return
    ui._go_back()
    if ui.current_step!="Cantrips" or ui.chosen_wizard_cantrips.size()!=3 or ui.chosen_wizard_spells.size()!=6:
        _fail("Back failed to preserve choices")
        return
    if not (summary.text.contains("Jump") and summary.text.contains("Fire Bolt")):
        _fail("right pane lost choices after Back")
        return
    ui._toggle_wizard_cantrip("Light")
    if not ui.action_button.disabled or ui.chosen_wizard_cantrips.size()!=2:
        _fail("backward cantrip editing not supported")
        return
    ui._toggle_wizard_cantrip("Ray of Frost")
    ui._proceed()
    if ui.current_step!="Spells" or ui.chosen_wizard_spells.size()!=6 or ui.chosen_wizard_cantrips.size()!=3:
        _fail("forward again lost prior spell choices")
        return
    ui._proceed()
    if ui.current_step!="Background" or ui.action_button.disabled or not ui.background_view.visible:
        _fail("Hermit Background navigation failed")
        return
    ui._go_back()
    if ui.current_step!="Spells" or ui.chosen_wizard_spells.size()!=6:
        _fail("return from Background failed")
        return
    var skeleton:Skeleton3D=ui.model.find_child("Skeleton3D",true,false) as Skeleton3D
    if skeleton==null or skeleton.get_bone_count()!=28:
        _fail("original Gnome rig affected")
        return
    for expected_step in ["Cantrips","Class","Subrace","Race","Origin"]:
        ui.back_button.pressed.emit()
        if ui.current_step!=expected_step:
            _fail("Back button did not navigate to "+expected_step)
            return
    if ui.back_button.visible or ui.chosen_wizard_cantrips.size()!=3 or ui.chosen_wizard_spells.size()!=6:
        _fail("back traversal lost selections or Origin Back not hidden")
        return
    ui._select(4)
    if not ui.chosen_wizard_cantrips.is_empty() or not ui.chosen_wizard_spells.is_empty():
        _fail("new character retained previous Wizard choices")
        return
    print("GNOME_SPELL_SELECTION_SMOKE_OK spells=17 icon_registry=",ICONS.PATHS.size()," back=6, selections persistent until new origin")
    quit(0)
