extends SceneTree
const SCREEN=preload("res://origin_character_select.tscn")
func _initialize()->void:call_deferred("_run")
func fail(msg:String)->void:
    printerr("ORIGIN_HERMIT_ABILITY_BENCH_FAIL ",msg)
    quit(1)
func _run()->void:
    root.size=Vector2i(1600,900)
    var ui:=SCREEN.instantiate()
    root.add_child(ui)
    current_scene=ui
    await process_frame
    if ui.bench_instances.size()!=5:
        fail("four benches missing")
        return
    for bench in ui.bench_instances:
        if bench.find_children("*","MeshInstance3D",true,false).is_empty():
            fail("bench meshes missing")
            return
    if ui.stage.find_child("OriginalGrassTextureGround",true,false)==null:
        fail("grass ground missing")
        return
    if ui.stage_figures.size()!=6:
        fail("five seated origin figures missing")
        return
    var gnome_player:=ui.stage_figures[3].find_child("AnimationPlayer",true,false) as AnimationPlayer
    if gnome_player.current_animation!="origin_seating/Sit_and_Doze_Off":
        fail("verified Gnome was not seated at startup")
        return
    ui._select(3)
    var animation:=ui.model.find_child("AnimationPlayer",true,false) as AnimationPlayer
    if not ui.character_standing.get(3,false) or animation.current_animation!="origin_seating/Sit_to_standTransition_Female_2":
        fail("selection stand transition missing")
        return
    ui._show_step("Race")
    if (ui.race_field_values["starting_equipment"] as Label).text!="5 GP":
        fail("gold missing from initial right panel")
        return
    if not (ui.race_field_values["proficiencies"] as RichTextLabel).text.contains("Elvish"):
        fail("Elvish missing")
        return
    ui._show_step("Background")
    if not ui.background_view.visible or ui.action_button.disabled:
        fail("Hermit Background page missing")
        return
    ui._proceed()
    if ui.current_step!="Abilities" or ui._points_remaining()!=0:
        fail("point buy initial state wrong")
        return
    if ui.ability_scores!=[8,15,14,15,10,8]:
        fail("recommended wizard spread wrong")
        return
    if ui._final_ability(3)!=17 or ui._final_ability(1)!=16:
        fail("racial bonuses incorrect")
        return
    if (ui.race_field_values["health"] as Label).text!="8" or (ui.race_field_values["attack"] as Label).text!="+5":
        fail("derived stats incorrect")
        return
    ui._adjust_ability(2,-1)
    if ui._points_remaining()!=2 or not ui.action_button.disabled:
        fail("point refund / Proceed gate incorrect")
        return
    ui._adjust_ability(0,1)
    ui._adjust_ability(4,1)
    if ui._points_remaining()!=0 or ui.action_button.disabled:
        fail("legal reallocation rejected")
        return
    var old:int=ui.ability_scores[3]
    ui._adjust_ability(3,1)
    if ui.ability_scores[3]!=old:
        fail("cap violated")
        return
    ui._go_back()
    ui._proceed()
    if ui.current_step!="Abilities" or ui.ability_scores[0]!=9:
        fail("Back lost scores")
        return
    ui._reset_ability_scores()
    if ui.ability_scores!=[8,15,14,15,10,8]:
        fail("reset wrong")
        return
    print("ORIGIN_HERMIT_ABILITY_BENCH_OK five benches, grass, seated gnome, stand clip, Hermit, 5GP, Elvish, scores and navigation")
    quit(0)