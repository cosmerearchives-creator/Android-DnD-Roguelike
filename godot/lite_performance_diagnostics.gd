extends CanvasLayer
## Experimental measured FPS overlay and reversible performance experiments.
## Not a production feature. Does not touch inventories, quest saves, source rigs or GLBs.
const FPS=preload("res://fps_counter_settings.gd")
const TREE_KINDS=["DetailedDarkwoodPines","SilverneedlePines","AncientBroadleafTrees",
    "AmberCanopyTrees","GhostwoodTrees"]
const ROCK_KINDS=["GeneratedBasaltOutcrops","RunicCrystalClusters"]
var game:Node3D
var fps_label:Label
var dialog:PanelContainer
var scroll:ScrollContainer
var text_status:Label
var toggles:Dictionary={"trees":true,"rocks":true,"shadows":true,
    "enemy_sim":true,"enemy_animations":true}
var initial_shadows:bool=false
var initial_fps_cap:int=0
var initial_vsync:int=0
var initial_scale:float=1.0
var labels:Dictionary={}
var seconds:float=0.0
var frames:int=0
var fps_samples:Array[float]=[]
var visible_seconds:float=0.0
var current_fps:float=0.0
var average_fps:float=0.0
var panel_open:bool=false
var enemy_was_processing:bool=false
var enemy_was_physics_processing:bool=false
var saved_animation_scales:Dictionary={}

func _ready()->void:
    name="LitePerformanceDiagnostics"
    layer=42
    process_mode=Node.PROCESS_MODE_ALWAYS
    # Real Android first-run LITE displays FPS by default; PC simulation tests
    # continue to exercise the original explicit FPS OFF preference.
    if OS.has_feature("android") and not FileAccess.file_exists(FPS.STORAGE):
        FPS.save_enabled(true)
    initial_fps_cap=Engine.max_fps
    initial_vsync=DisplayServer.window_get_vsync_mode()
    initial_scale=game.get_viewport().scaling_3d_scale
    initial_shadows=game._sun.shadow_enabled if is_instance_valid(game._sun) else false
    enemy_was_processing=game.enemies.is_processing() if is_instance_valid(game.enemies) else false
    enemy_was_physics_processing=game.enemies.is_physics_processing() if is_instance_valid(game.enemies) else false
    var root_control:=Control.new()
    root_control.name="LiteDiagnosticsLayer"
    root_control.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    root_control.mouse_filter=Control.MOUSE_FILTER_IGNORE
    add_child(root_control)
    var backdrop:=PanelContainer.new()
    backdrop.name="LiteFPSOverlay"
    backdrop.anchor_left=1.0
    backdrop.anchor_right=1.0
    backdrop.offset_left=-310
    backdrop.offset_right=-12
    backdrop.offset_top=8
    backdrop.offset_bottom=88
    backdrop.mouse_filter=Control.MOUSE_FILTER_IGNORE
    var style:=StyleBoxFlat.new()
    style.bg_color=Color(0.015,0.028,0.035,0.77)
    style.set_corner_radius_all(6)
    style.content_margin_left=10
    style.content_margin_top=5
    style.content_margin_right=8
    style.content_margin_bottom=5
    backdrop.add_theme_stylebox_override("panel",style)
    root_control.add_child(backdrop)
    fps_label=Label.new()
    fps_label.name="LiteWorldFPS"
    fps_label.mouse_filter=Control.MOUSE_FILTER_IGNORE
    fps_label.add_theme_font_size_override("font_size",15)
    fps_label.add_theme_color_override("font_color",Color("#f6ebc5"))
    backdrop.add_child(fps_label)
    dialog=PanelContainer.new()
    dialog.name="LiteDiagnosticsPopup"
    dialog.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    dialog.offset_left=14
    dialog.offset_top=12
    dialog.offset_right=-14
    dialog.offset_bottom=-12
    dialog.visible=false
    root_control.add_child(dialog)
    var body:=VBoxContainer.new()
    dialog.add_child(body)
    var title:=Label.new()
    title.text="Performance Diagnostics"
    title.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
    title.add_theme_font_size_override("font_size",22)
    body.add_child(title)
    scroll=ScrollContainer.new()
    scroll.size_flags_vertical=Control.SIZE_EXPAND_FILL
    body.add_child(scroll)
    var list:=VBoxContainer.new()
    list.name="DiagnosticControls"
    list.size_flags_horizontal=Control.SIZE_EXPAND_FILL
    list.add_theme_constant_override("separation",8)
    scroll.add_child(list)
    text_status=Label.new()
    text_status.name="DiagnosticsStatus"
    text_status.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
    text_status.text="Change ONE setting, close the panel, and compare the same view for 15 seconds."
    list.add_child(text_status)
    _add_toggle(list,"trees","Render forest trees (expedition only)")
    _add_toggle(list,"rocks","Render rocks & crystals (expedition only)")
    _add_toggle(list,"shadows","Render sun shadows (if enabled by preset)")
    _add_toggle(list,"enemy_sim","Enemy AI / enemy physics (expedition only)")
    _add_toggle(list,"enemy_animations","Enemy animations (expedition only)")
    var res_title:=Label.new()
    res_title.text="Internal 3D resolution (UI remains sharp)"
    list.add_child(res_title)
    var resolutions:=OptionButton.new()
    resolutions.name="LiteResolution"
    for pct in [25,50,75,100]:resolutions.add_item("%d%%" % pct,pct)
    resolutions.select(3)
    resolutions.item_selected.connect(func(i:int)->void:
        _set_scale(float(resolutions.get_item_id(i))/100.0))
    list.add_child(resolutions)
    var limit_label:=Label.new()
    limit_label.text="FPS cap (Android VSync/driver may still limit FPS)"
    list.add_child(limit_label)
    var limit:=OptionButton.new()
    limit.name="LiteFpsLimit"
    for pair in [[0,"Unlimited"],[30,"30 FPS"],[60,"60 FPS"],[120,"120 FPS"]]:
        limit.add_item(str(pair[1]),int(pair[0]))
    limit.select(0 if initial_fps_cap==0 else 1 if initial_fps_cap==30 else 2 if initial_fps_cap==60 else 3)
    limit.item_selected.connect(func(i:int)->void:
        Engine.max_fps=limit.get_item_id(i)
        _restart_average())
    list.add_child(limit)
    var vsync:=CheckButton.new()
    vsync.name="LiteVSync"
    vsync.text="VSync (if the device supports changing it)"
    vsync.button_pressed=DisplayServer.window_get_vsync_mode()!=DisplayServer.VSYNC_DISABLED
    vsync.toggled.connect(func(on:bool)->void:
        DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_ENABLED if on else DisplayServer.VSYNC_DISABLED)
        _restart_average())
    list.add_child(vsync)
    var reset:=Button.new()
    reset.name="LiteResetDiagnostics"
    reset.text="Reset every experiment to original values"
    reset.pressed.connect(_reset_experiments)
    list.add_child(reset)
    var close:=Button.new()
    close.name="LiteCloseDiagnostics"
    close.text="Back to Pause Menu"
    close.pressed.connect(close_panel)
    body.add_child(close)
    _sync_controls()
    _update_overlay()
    set_process(true)

func _add_toggle(list:VBoxContainer,key:String,caption:String)->void:
    var toggle:=CheckButton.new()
    toggle.name="Lite_"+key
    toggle.text=caption
    toggle.button_pressed=true
    toggle.disabled=(game.hub_mode and key in ["trees","rocks","enemy_sim","enemy_animations"]) or (key=="shadows" and not initial_shadows)
    toggle.toggled.connect(func(on:bool)->void:_set_toggle(key,on))
    list.add_child(toggle)
    labels[key]=toggle

func open_panel()->void:
    _sync_controls()
    dialog.visible=true
    panel_open=true

func close_panel()->void:
    dialog.visible=false
    panel_open=false

func _sync_controls()->void:
    for key in labels:
        (labels[key] as CheckButton).set_pressed_no_signal(bool(toggles[key]))
    var resolution:=dialog.find_child("LiteResolution",true,false) as OptionButton
    if is_instance_valid(resolution):
        var percent:=roundi(game.get_viewport().scaling_3d_scale*100.0)
        var choices:=[25,50,75,100]
        resolution.select(choices.find(percent) if choices.has(percent) else 3)
    var cap:=dialog.find_child("LiteFpsLimit",true,false) as OptionButton
    if is_instance_valid(cap):
        var choices:=[0,30,60,120]
        cap.select(choices.find(Engine.max_fps) if choices.has(Engine.max_fps) else 0)
    var vsync:=dialog.find_child("LiteVSync",true,false) as CheckButton
    if is_instance_valid(vsync):
        vsync.set_pressed_no_signal(DisplayServer.window_get_vsync_mode()!=DisplayServer.VSYNC_DISABLED)

func _set_toggle(key:String,on:bool)->void:
    toggles[key]=on
    if key=="shadows" and is_instance_valid(game._sun):
        game._sun.shadow_enabled=initial_shadows and on
    if key in ["enemy_sim","enemy_animations"]:_apply_enemy_settings()
    if key in ["trees","rocks"] and is_instance_valid(game.procedural_expedition):
        game.procedural_expedition._refresh_scenery_visibility(true)
    _restart_average()

func allows_scenery(kind:String)->bool:
    if kind in TREE_KINDS:return bool(toggles.trees)
    if kind in ROCK_KINDS:return bool(toggles.rocks)
    return true

func _set_scale(value:float)->void:
    game.get_viewport().scaling_3d_mode=Viewport.SCALING_3D_MODE_BILINEAR
    game.get_viewport().scaling_3d_scale=clampf(value,0.25,1.0)
    _restart_average()

func _restart_average()->void:
    seconds=0.0
    frames=0
    fps_samples.clear()
    visible_seconds=0.0
    average_fps=0.0
    text_status.text="Changed one test setting. Observe FPS in the same location for 15 seconds."

func _apply_enemy_settings()->void:
    if not is_instance_valid(game.enemies):return
    game.enemies.set_process(enemy_was_processing and bool(toggles.enemy_sim))
    game.enemies.set_physics_process(enemy_was_physics_processing and bool(toggles.enemy_sim))
    if not bool(toggles.enemy_animations):
        for node in game.enemies.find_children("*","AnimationPlayer",true,false):
            var anim:=node as AnimationPlayer
            if not saved_animation_scales.has(anim.get_instance_id()):
                saved_animation_scales[anim.get_instance_id()]={"node":weakref(anim),"speed":anim.speed_scale}
            anim.speed_scale=0.0
    else:
        for entry in saved_animation_scales.values():
            var anim:AnimationPlayer=(entry.node as WeakRef).get_ref() as AnimationPlayer
            if is_instance_valid(anim):anim.speed_scale=float(entry.speed)
        saved_animation_scales.clear()

func _reset_experiments()->void:
    for key in toggles:toggles[key]=true
    if is_instance_valid(game._sun):game._sun.shadow_enabled=initial_shadows
    _apply_enemy_settings()
    if is_instance_valid(game.procedural_expedition):
        game.procedural_expedition._refresh_scenery_visibility(true)
    game.get_viewport().scaling_3d_scale=initial_scale
    Engine.max_fps=initial_fps_cap
    DisplayServer.window_set_vsync_mode(initial_vsync)
    _sync_controls()
    _restart_average()

func _exit_tree()->void:
    _reset_experiments()

func _process(delta:float)->void:
    if not is_instance_valid(game):return
    var enabled:bool=FPS.enabled()
    if is_instance_valid(fps_label) and is_instance_valid(fps_label.get_parent()):
        fps_label.get_parent().visible=enabled
    if not bool(toggles.shadows) and is_instance_valid(game._sun):
        game._sun.shadow_enabled=false
    if get_tree().paused:return
    seconds+=delta
    frames+=1
    visible_seconds+=delta
    if seconds>=1.0:
        current_fps=float(frames)/maxf(seconds,0.001)
        fps_samples.append(current_fps)
        if fps_samples.size()>15:fps_samples.pop_front()
        var total:float=0
        for sample in fps_samples:total+=sample
        average_fps=total/float(maxi(1,fps_samples.size()))
        seconds=0.0
        frames=0
        if not bool(toggles.enemy_animations):_apply_enemy_settings()
        _update_overlay()

func _update_overlay()->void:
    var calls:int=int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))
    var tris:int=int(Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME))
    var process_ms:float=1000.0*Performance.get_monitor(Performance.TIME_PROCESS)
    var physics_ms:float=1000.0*Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS)
    var stamp:String="15s avg" if visible_seconds>=15.0 else "%ds avg" % mini(15,ceili(visible_seconds))
    fps_label.text="LITE  %d FPS  |  %.1f %s\nDraw %d  |  Tri %d\nCPU process %.1f ms  |  physics %.1f ms" % [
        roundi(current_fps),average_fps,stamp,calls,tris,process_ms,physics_ms]
