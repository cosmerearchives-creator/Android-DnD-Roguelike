extends Node
## Normal project-scene test: autoloads enabled, original select/camera/animation paths.
func _ready()->void:
    call_deferred("_run")
func _fail(message:String)->void:
    push_error("DUSKBOUND_ORIGIN_FLOW_FAIL "+message)
    get_tree().quit(1)
func _run()->void:
    var select:Control=(load("res://origin_character_select.tscn") as PackedScene).instantiate()
    add_child(select)
    for frame in range(6):await get_tree().process_frame
    if select.stage_figures.size()!=6:_fail("six origin-stage characters missing");return
    var actor:Node3D=select.stage_figures[1]
    var rig:=actor.find_child("Skeleton3D",true,false) as Skeleton3D
    var anim:=actor.find_child("AnimationPlayer",true,false) as AnimationPlayer
    if rig==null or rig.get_bone_count()!=28 or anim==null:_fail("Duskbound stage rig/anim missing");return
    if not anim.has_animation("Right_Hand_Sword_Slash"):_fail("sword clip missing");return
    select._select(1)
    for frame in range(3):await get_tree().process_frame
    if select.selection!=1 or str(select.ROSTER[1].get("id",""))!="unknown_aasimar":
        _fail("Aasimar selection lost");return
    select.character_ground_positions[1]=actor.position
    select.current_step="Origin"
    var ok:bool=select._preview_aasimar_slash()
    if not ok:_fail("sword slash preview refused");return
    if anim.current_animation!="origin_preview/SwordSlashOnce":
        _fail("wrong preview clip");return
    print("DUSKBOUND_ORIGIN_FLOW_PASS six_roster_slots; selected_1=Aasimar; supplied_28_bones; new_art; original_slash_preview")
    get_tree().quit(0)
