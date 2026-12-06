extends Node
const SHIFTER=preload("res://predefined_shifter.gd")
const PROFILE=preload("res://character_profile.gd")
const SOURCE=preload("res://assets/origin_preview_local/unknown_shifter_source.glb")
func _ready()->void:call_deferred("_run")
func fail(reason:String)->void:
    printerr("SHIFTER_ORIGIN_FAIL ",reason)
    get_tree().quit(1)
func _run()->void:
    var current=(load("res://origin_character_select.tscn") as PackedScene).instantiate()
    add_child(current)
    await get_tree().process_frame
    var index:int=4
    if str(current.ROSTER[index].id)!=SHIFTER.ID:fail("Shifter origin missing");return
    current._select(index)
    if current.current_step!="Origin" or current.ability_scores!=SHIFTER.BASE:fail("Selection and score defaults incorrect");return
    var source=SOURCE.instantiate() as Node3D
    var old_rig=source.find_child("Skeleton3D",true,false) as Skeleton3D
    var actor=current.stage_figures[index] as Node3D
    var rig=actor.find_child("Skeleton3D",true,false) as Skeleton3D
    var src_anim=source.find_child("AnimationPlayer",true,false) as AnimationPlayer
    var target_anim=actor.find_child("AnimationPlayer",true,false) as AnimationPlayer
    if old_rig.get_bone_count()!=28 or rig.get_bone_count()!=28:fail("User Shifter bone count mismatch");return
    for i in 28:
        if rig.get_bone_name(i)!=old_rig.get_bone_name(i) or rig.get_bone_parent(i)!=old_rig.get_bone_parent(i) or not rig.get_bone_rest(i).is_equal_approx(old_rig.get_bone_rest(i)):
            fail("User source bone name/parent/rest lost at "+str(i));return
    for name in src_anim.get_animation_list():
        if not target_anim.has_animation(name):fail("Lost supplied Shifter clip "+name);return
    current._proceed()
    if current.current_step!="Race":fail("Origin to race failed");return
    current._proceed()
    if current.current_step!="Subrace":fail("Race to Longtooth failed");return
    current._proceed()
    if current.current_step!="Class":fail("Longtooth to Monk failed");return
    current._proceed()
    if current.current_step!="Background":fail("Monk did not skip spells/cantrips");return
    current._proceed()
    if current.current_step!="Abilities":fail("Background to abilities failed");return
    if int(current._final_ability(0))!=13 or int(current._final_ability(1))!=17:fail("Score UI mismatch");return
    var prev:int=current._final_ability(1)
    current._adjust_ability(1,1)
    if current._final_ability(1)!=prev+1 or str((current.race_field_values["attack"] as Label).text)!="+6":fail("Adjustable derived attack did not update");return
    current._reset_ability_scores()
    if current.ability_scores!=SHIFTER.BASE:fail("Reset defaults lost");return
    print("SHIFTER_ORIGIN_OK path=Origin>Race>Longtooth>Monk>Hermit>Abilities original_bones=28 source_clips=",src_anim.get_animation_list()," adjusted_derived=yes")
    get_tree().quit(0)
