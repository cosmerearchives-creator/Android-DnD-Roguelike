extends Node
const HUB=preload("res://hub_v1.tscn")
const SOURCE=preload("res://assets/origin_preview_local/unknown_shifter_source.glb")
func _ready()->void:call_deferred("_run")
func fail(msg:String)->void:
    printerr("HUB_SHIFTER_FAIL ",msg)
    get_tree().quit(1)
func _run()->void:
    var hub=HUB.instantiate()
    add_child(hub)
    await get_tree().physics_frame
    if hub.active_origin_id!="unknown_gnome":fail("Gnome local default changed");return
    hub._set_playable_origin("unknown_shifter")
    if hub.active_origin_id!="unknown_shifter" or hub.gnome_actor.name!="PlayableUnknownShifter":fail("Switch to Shifter failed");return
    var original=SOURCE.instantiate() as Node3D
    var prior=original.find_child("Skeleton3D",true,false) as Skeleton3D
    var current=hub.gnome_rig as Skeleton3D
    if current.get_bone_count()!=28:fail("Source Shifter 28-bone rig absent");return
    for i in 28:
        if current.get_bone_name(i)!=prior.get_bone_name(i) or current.get_bone_parent(i)!=prior.get_bone_parent(i) or not current.get_bone_rest(i).is_equal_approx(prior.get_bone_rest(i)):
            fail("Source bone map lost at "+str(i));return
    if not hub.gnome_animator.has_animation("Idle_03") or not hub.gnome_animator.has_animation("Running") or not hub.gnome_animator.has_animation("Walking"):
        fail("Original movement/idle clips missing");return
    var before=hub.gnome_actor.global_position
    for i in 60:hub._gnome_step(1.0/60.0,Vector2(0,1),false)
    var distance=before.distance_to(hub.gnome_actor.global_position)
    if absf(distance-1.524)>0.28:fail("30 ft pace mismatch "+str(distance));return
    hub._set_playable_origin("unknown_gnome")
    await get_tree().process_frame
    if hub.active_origin_id!="unknown_gnome" or hub.gnome_rig.get_bone_count()!=28:fail("Gnome back-switch failed");return
    print("HUB_SHIFTER_OK rig=28 pace_1s=",distance," original_clips=Idle_03,Walking,Running gnome_switch=preserved")
    get_tree().quit(0)
