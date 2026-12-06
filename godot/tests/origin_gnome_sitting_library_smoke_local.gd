extends SceneTree
const SCREEN=preload("res://origin_character_select.tscn")
const CLIPS=["Sit_and_Doze_Off","Stand_to_Sit_Transition_M","Sit_to_standTransition_Female_2"]
func _initialize()->void:call_deferred("_run")
func _fail(msg:String)->void:
    printerr("GNOME_SITTING_SMOKE_FAIL ",msg)
    quit(1)
func _run()->void:
    root.size=Vector2i(1600,900)
    var ui:=SCREEN.instantiate()
    root.add_child(ui)
    current_scene=ui
    await process_frame
    ui._select(3)
    var rig:=ui.model.find_child("Skeleton3D",true,false) as Skeleton3D
    var anim:=ui.model.find_child("AnimationPlayer",true,false) as AnimationPlayer
    if rig==null or rig.get_bone_count()!=28 or not bool(ui.gnome_sitting_import_report.get("ok",false)):
        _fail("original rig or library missing")
        return
    for clip in CLIPS:
        var fullname:String="origin_seating/"+str(clip)
        if not anim.has_animation(fullname):
            _fail("not registered "+clip)
            return
        anim.play(fullname)
        anim.advance(0.01)
        var a:Animation=anim.get_animation(fullname)
        anim.seek(a.length*0.5,true)
        if anim.current_animation!=fullname:
            _fail("failed to play "+clip)
            return
        print("GNOME_SITTING_CLIP_OK ",clip," duration=",a.length)
    if anim.get_animation("origin_seating/Sit_and_Doze_Off").loop_mode!=Animation.LOOP_LINEAR:
        _fail("sitting idle must loop")
        return
    ui._proceed()
    ui._proceed()
    if ui.current_step!="Subrace" or (ui.race_field_values["stage_heading"] as Label).text!="Subrace":
        _fail("subrace title not updated")
        return
    if not (ui.race_field_values["cantrips"] as Label).text.begins_with("Minor Illusion"):
        _fail("forest gnome cantrip missing")
        return
    if ui.race_feature_list.get_child_count()!=3:
        _fail("subrace features missing")
        return
    print("GNOME_SITTING_AND_SUBRACE_SMOKE_OK")
    quit(0)
