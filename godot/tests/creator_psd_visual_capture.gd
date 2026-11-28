extends SceneTree
const AP=preload("res://character_appearance.gd")
func _initialize() -> void:call_deferred("_run")
func _run() -> void:
    root.size=Vector2i(1673,940)
    var original:=AP.settings()
    var ui=(load("res://creator_workshop.tscn") as PackedScene).instantiate()
    root.add_child(ui)
    # Visual baseline only: never replace the user\u0027s saved vivid skin tone or body values.
    ui.appearance["skin_color"]=Color.WHITE
    ui.appearance["height_scale"]=1.0
    ui.appearance["frame_scale"]=1.0
    ui.appearance["weight_scale"]=1.0
    ui.selected_height_inches=68.0
    ui.selected_weight_lb=145.0
    ui._update_model_scale()
    ui._update_appearance()
    ui._show_category("Body")
    for i in range(5):await process_frame
    await RenderingServer.frame_post_draw
    var folder="G:/ChatGPT Projects/Forests of Hell/Creator Review/"
    var result:=root.get_texture().get_image().save_png(folder+"creator_psd_v213_body.png")
    print("PSD_BODY_CAPTURE ",result)
    ui._show_category("Hair")
    for i in range(3):await process_frame
    await RenderingServer.frame_post_draw
    result=root.get_texture().get_image().save_png(folder+"creator_psd_v213_hair.png")
    print("PSD_HAIR_CAPTURE ",result)
    AP.save(original)
    quit(0)
