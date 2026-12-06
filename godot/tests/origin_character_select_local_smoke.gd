extends SceneTree
const SCENE=preload("res://origin_character_select.tscn")
func _initialize()->void:
    call_deferred("_run")
func _fail(reason:String)->void:
    printerr("ORIGIN_SELECT_SMOKE_FAIL ",reason)
    quit(1)
func _mouse_motion(delta:Vector2)->InputEventMouseMotion:
    var e:=InputEventMouseMotion.new()
    e.relative=delta
    return e
func _mouse_button(button:MouseButton,pressed:bool)->InputEventMouseButton:
    var e:=InputEventMouseButton.new()
    e.button_index=button
    e.pressed=pressed
    return e
func _run()->void:
    root.size=Vector2i(1600,900)
    var screen:=SCENE.instantiate()
    root.add_child(screen)
    current_scene=screen
    await process_frame
    await process_frame
    if screen.portrait_grid.columns!=3 or screen.portrait_grid.get_child_count()!=6:
        _fail("Portrait 3-column grid / fifth entry incorrect")
        return
    if screen.preview_platform==null or screen.preview_platform.get_node_or_null("DisplayPlatformBase")==null:
        _fail("Platform missing")
        return
    var ids:=["john","jane","vaelith","unknown_gnome","unknown_shifter","unknown_sea_elf"]
    var expected_bones:=[82,66,28,28,28,28]
    var counts:=[]
    for i in ids.size():
        screen._select(i)
        if screen.model==null:
            _fail("Missing "+ids[i])
            return
        var rig:=screen.model.find_child("Skeleton3D",true,false) as Skeleton3D
        if rig==null or rig.get_bone_count()!=expected_bones[i]:
            _fail("Incorrect source skeleton "+ids[i])
            return
        counts.append(rig.get_bone_count())
        if screen.info_title.text!=str(screen.ROSTER[i]["name"]):
            _fail("Title mismatch "+ids[i])
            return
        var p:=screen.model.find_child("AnimationPlayer",true,false) as AnimationPlayer
        if screen.chosen_idle_clip not in ["Idle_03","Idle_10","Idle_4"] or not screen.idle_source.begins_with("retargeted looping source idle"):
            _fail("Retargeted idle not chosen for "+ids[i])
            return
        var expected_animation:String="origin_seating/Sit_to_standTransition_Female_2"
        if p==null or p.current_animation!=expected_animation or not p.is_playing():
            _fail("Expected selection animation not playing "+ids[i]+" "+expected_animation)
            return
        var looped:Animation=p.get_animation("origin_retarget/"+screen.chosen_idle_clip)
        if looped==null or looped.loop_mode!=Animation.LOOP_LINEAR:
            _fail("Retargeted idle not looping "+ids[i])
            return
        var reports:Array=screen.retarget_report.get("reports",[])
        if reports.size()!=3 or not reports[0]["unmapped_track_bones"].is_empty() or reports[0]["mapped_bones"]!=24:
            _fail("Retarget map incomplete "+ids[i]+" "+str(reports))
            return
        var rest_count:int=rig.get_bone_count()
        if rest_count!=expected_bones[i]:
            _fail("Rig modified "+ids[i])
            return
        print("ORIGIN_SELECT_MODEL_OK ",ids[i]," bones=",rig.get_bone_count()," pose=",screen.idle_source)
    var fixed_idle:String=str(screen.stage_seats[4]["idle_name"])
    for repeat in 5:
        screen._select(4)
        if screen.chosen_idle_clip!=fixed_idle or screen.stage_figures.size()!=6:
            _fail("Persistent roster or preselected source idle was replaced")
            return
    print("ORIGIN_PERSISTENT_IDLE_OK ",fixed_idle)
    screen._preview_input(_mouse_button(MOUSE_BUTTON_LEFT,true))
    screen._preview_input(_mouse_motion(Vector2(80,60)))
    screen._preview_input(_mouse_button(MOUSE_BUTTON_LEFT,false))
    if is_zero_approx(screen.orbit_yaw) or is_zero_approx(screen.orbit_pitch-0.10):
        _fail("Mouse orbit failed")
        return
    var before_target:Vector3=screen.orbit_target
    screen._preview_input(_mouse_button(MOUSE_BUTTON_RIGHT,true))
    screen._preview_input(_mouse_motion(Vector2(20,-16)))
    screen._preview_input(_mouse_button(MOUSE_BUTTON_RIGHT,false))
    if screen.orbit_target.is_equal_approx(before_target):
        _fail("Mouse pan failed")
        return
    var old_size:float=screen.camera.size
    screen._preview_input(_mouse_button(MOUSE_BUTTON_WHEEL_UP,true))
    if screen.camera.size>=old_size:
        _fail("Mouse zoom failed")
        return
    print("ORIGIN_CAMERA_PLATFORM_OK")
    print("ORIGIN_SELECT_LOCAL_SMOKE_OK ",counts)
    quit(0)
