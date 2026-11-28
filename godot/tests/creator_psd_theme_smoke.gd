extends SceneTree
const THEME=preload("res://creator_ui/creator_fantasy_theme.gd")
const AP=preload("res://character_appearance.gd")
func _initialize() -> void:call_deferred("_run")
func _run() -> void:
    root.size=Vector2i(1673,940)
    var previous:Dictionary=AP.settings()
    var ui=(load("res://creator_workshop.tscn") as PackedScene).instantiate()
    root.add_child(ui)
    await process_frame
    await process_frame
    assert(ui.category_controls.size()==8)
    assert(ui.page_controls.size()==7)
    assert(ui.body_panels.size()==1)
    assert(ui.body_panels[0].texture.resource_path.contains("/psd_theme/right_panel.png"))
    assert(ui.body_panels[0].position.x>=970.0)
    assert(ui._preview.get_global_rect().end.x < ui.body_panels[0].get_global_rect().position.x)
    assert(THEME.HEADING_FONT.resource_path.ends_with("cinzel_decorative.ttf"))
    assert(THEME.LABEL_FONT.resource_path.ends_with("medievalsharp.ttf"))
    assert(ui.controls.get_node_or_null("PSDHheightSlider") == null)
    var size:=ui.controls.get_node("PSDHeightSlider") as HSlider
    var frame:=ui.controls.get_node("PSDFrameSlider") as HSlider
    var weight:=ui.controls.get_node("PSDWeightSlider") as HSlider
    assert(size!=null and frame!=null and weight!=null)
    size.value=68.0
    assert(absf(float(ui.appearance.get("height_scale"))-1.0)<0.001)
    frame.value=1.12
    assert(absf(float(ui.appearance.get("frame_scale"))-1.12)<0.005)
    weight.value=150.0
    assert(absf(float(ui.appearance.get("weight_scale"))-150.0/145.0)<0.005)
    var female:=ui.controls.get_node("GenderFemale") as Button
    var male:=ui.controls.get_node("GenderMale") as Button
    assert(female!=null and male!=null)
    male.pressed.emit()
    assert(ui.gender_selection=="Male")
    var body_title:Label=null
    for ch in ui._ui_root.get_children():
        if ch is Label and ch.text=="Forests of Hell":body_title=ch
    assert(body_title!=null)
    assert(body_title.get_theme_font("font")==THEME.HEADING_FONT)
    assert(body_title.material is ShaderMaterial)
    ui._show_category("Hair")
    var label_found:=false
    for ch in ui.controls.get_children():
        if ch is Label and ch.text.contains("Hair"):
            label_found=true
            assert(ch.get_theme_font("font")==THEME.HEADING_FONT or ch.get_theme_font("font")==THEME.LABEL_FONT)
            assert(ch.material is ShaderMaterial)
    assert(label_found)
    ui._show_category("Ears")
    assert(ui.controls.get_node("EarSliderear_spacing") is HSlider)
    assert(ui.controls.get_node("EarRotation1") is Label)
    ui._show_category("Body")
    AP.save(previous)
    print("CREATOR_PSD_THEME_SMOKE_OK original PSD frames, new live textured fonts, page layout and Body controls")
    quit(0)
