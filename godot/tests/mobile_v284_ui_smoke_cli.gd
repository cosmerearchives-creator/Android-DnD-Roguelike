extends SceneTree
const HUD=preload("res://hud.gd")
const REMOVE=["Abilities","Racial","Speed","Menu","Mute","Attack Mode"]
func _initialize()->void:call_deferred("_run")
func _fail(why:String)->void:
    printerr("MOBILE_V284_UI_FAIL "+why)
    quit(1)
func _run()->void:
    root.size=Vector2i(1536,708)
    var hud:Control=HUD.new()
    hud.pc_mode=false
    root.add_child(hud)
    hud.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    await process_frame
    await process_frame
    hud.queue_redraw()
    await process_frame
    var controls:Dictionary=hud.touch_layout()
    for key in REMOVE:
        if controls.has(key) or hud.buttons.has(key):_fail("obsolete touch control "+key);return
    for key in ["Inventory","Pause","Attack","Tactical Strike","Lock","A","Jump","Crouch","Active Attack","Zoom In","Zoom Out","Camera View"]:
        if not hud.buttons.has(key):_fail("missing active touch hitbox "+key);return
    var s:float=clampf(minf(hud.size.x/1648.0,hud.size.y/900.0)*0.82,0.64,1.05)
    var bar:Rect2=Rect2(Vector2((hud.size.x-436.0*s)*0.5,hud.size.y-23.0*s-37.0*s),Vector2(436.0*s,37.0*s))
    if controls["Inventory"].end.x>=bar.position.x or controls["Pause"].position.x<=bar.end.x:
        _fail("inventory/pause must flank health and mana bar");return
    if absf(controls["Inventory"].end.y-bar.end.y)>12.0 or absf(controls["Pause"].end.y-bar.end.y)>12.0:
        _fail("inventory/pause must align with bottom bar");return
    if controls["Inventory"].intersects(controls["Pause"]) or controls["Pause"].intersects(controls["Attack"]):
        _fail("touch control overlap");return
    var emitted:Array[String]=[]
    hud.command.connect(func(value:String)->void:emitted.append(value))
    for key in ["Inventory","Pause","Attack","Tactical Strike","Lock","A","Jump","Crouch","Active Attack","Zoom In","Zoom Out","Camera View"]:
        var e:=InputEventScreenTouch.new()
        e.index=5
        e.pressed=true
        e.position=hud.buttons[key].get_center()
        hud._input(e)
        if emitted.is_empty() or emitted[-1]!=key:
            _fail("button did not dispatch "+key+" got "+str(emitted));return
        e.pressed=false
        hud._input(e)
    var move:Array[Vector2]=[]
    hud.movement.connect(func(value:Vector2)->void:move.append(value))
    var j:=InputEventScreenTouch.new()
    j.pressed=true
    j.index=2
    j.position=hud.joystick_center()+Vector2(20,0)
    hud._input(j)
    if move.is_empty() or move[-1].x<=0.0:_fail("joystick broken");return
    j.pressed=false
    hud._input(j)
    if hud.stick!=Vector2.ZERO:_fail("joystick not reset");return
    for viewport_size in [Vector2i(1280,720),Vector2i(1024,600)]:
        root.size=viewport_size
        await process_frame
        hud.queue_redraw()
        await process_frame
        var next_controls:Dictionary=hud.touch_layout()
        if next_controls["Pause"].intersects(next_controls["Attack"]) or next_controls["Pause"].intersects(next_controls["Tactical Strike"]):
            _fail("responsive pause overlaps combat controls at "+str(viewport_size));return
        if next_controls["Inventory"].intersects(next_controls["Pause"]):
            _fail("responsive utility controls overlap at "+str(viewport_size));return
    print("MOBILE_V284_UI_OK controls=",hud.buttons.size()," flank=",controls["Inventory"]," ",controls["Pause"])
    quit(0)
