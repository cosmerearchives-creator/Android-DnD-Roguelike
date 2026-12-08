extends SceneTree
const HUD=preload("res://hud.gd")
func _initialize()->void:call_deferred("_run")
func _fail(why:String)->void:
    printerr("MOBILE_SHARED_HUD_V283_FAIL "+why)
    quit(1)
func _run()->void:
    root.size=Vector2i(1536,708)
    var hud:Control=HUD.new()
    hud.pc_mode=false
    root.add_child(hud)
    hud.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    await process_frame
    await process_frame
    var controls:Dictionary=hud.touch_layout()
    if not controls.has("Inventory") or not controls.has("Pause") or not controls.has("Attack"):
        _fail("existing mobile controls missing");return
    if not controls.has("Active Attack") and not hud.buttons.has("Active Attack"):
        _fail("shared HUD action button missing");return
    var bottom_bar_height:float=37.0*clampf(minf(hud.size.x/1648.0,hud.size.y/900.0)*0.82,0.64,1.05)
    var bar_y:float=hud.size.y-23.0*0.64-bottom_bar_height
    var action_y:float=bar_y-54.0*0.64
    var inventory:Rect2=controls["Inventory"]
    var pause:Rect2=controls["Pause"]
    if inventory.end.y>action_y-10 or pause.end.y>action_y-10:
        _fail("center controls overlap action bar");return
    if inventory.intersects(pause) or inventory.intersects(controls["Attack"]):
        _fail("center controls overlap each other or attack");return
    hud.hp_current=7;hud.hp_max=9;hud.mana_current=1;hud.mana_max=2
    hud.action_count=1;hud.bonus_count=0
    hud.queue_redraw()
    await process_frame
    if hud.hp_current!=7 or hud.bonus_count!=0 or not hud.buttons.has("Active Attack"):
        _fail("shared HUD state missing");return
    print("MOBILE_SHARED_HUD_V283_PASS inventory=",inventory," pause=",pause," action_y=",action_y)
    quit(0)
