extends SceneTree
const SELECT=preload("res://origin_character_select.tscn")
const EXPECT:={0:{"id":"unknown_tiefling","name":"Unknown Tiefling","type":"Paladin placeholder","model":"res://assets/origin_preview_local/unknown_tiefling_paladin_source.glb","clips":["Walking","Running","Axe_Spin_Attack"]},1:{"id":"unknown_aasimar","name":"Unknown Assimar","model":"res://assets/origin_preview_local/unknown_aasimar_source.glb","clips":["Walking","Running","Right_Hand_Sword_Slash"]},2:{"id":"unknown_sea_elf_archer","name":"Unknown Sea Elf (Male)","type":"Archer placeholder","model":"res://assets/origin_preview_local/unknown_sea_elf_male_archer_source.glb","clips":["Walking","Running","hand_crossbow","Archery_Shot","Archery_Shot_1","Archery_Shot_2"]},3:{"id":"unknown_gnome"},4:{"id":"unknown_shifter"},5:{"id":"unknown_sea_elf"}}
func _initialize()->void:call_deferred("_run")
func _fail(reason:String)->void:
    printerr("CORRECTED_ROSTER_FAIL ",reason)
    quit(1)
func _run()->void:
    var selector:=SELECT.instantiate()
    root.add_child(selector)
    for i in 4:await process_frame
    if selector.ROSTER.size()!=6 or selector.stage_figures.size()!=6:
        _fail("Original six slots lost");return
    for key in EXPECT:
        var info:Dictionary=EXPECT[key]
        var actual:Dictionary=selector.ROSTER[key]
        if str(actual["id"])!=str(info["id"]):
            _fail("Wrong slot "+str(key)+": "+str(actual));return
        for field in ["name","type","model"]:
            if info.has(field) and str(actual[field])!=str(info[field]):
                _fail("Wrong "+field+" for "+str(key));return
        if info.has("model"):
            var actor:=selector.stage_figures[key] as Node3D
            var source:Node3D=(load(info["model"]) as PackedScene).instantiate()
            root.add_child(source)
            var rig:=actor.find_child("Skeleton3D",true,false) as Skeleton3D
            var original:=source.find_child("Skeleton3D",true,false) as Skeleton3D
            var anim:=actor.find_child("AnimationPlayer",true,false) as AnimationPlayer
            var source_anim:=source.find_child("AnimationPlayer",true,false) as AnimationPlayer
            if rig==null or original==null or rig.get_bone_count()!=28 or original.get_bone_count()!=28:
                _fail("Supplied source rig missing index "+str(key));return
            for i in 28:
                if rig.get_bone_name(i)!=original.get_bone_name(i) or rig.get_bone_parent(i)!=original.get_bone_parent(i) or not rig.get_bone_rest(i).is_equal_approx(original.get_bone_rest(i)):
                    _fail("Original source rig modified "+str([key,i]));return
            for clip in source_anim.get_animation_list():
                if not anim.has_animation(clip):
                    _fail("Original animation dropped "+str([key,clip]));return
            for clip in info["clips"]:
                if not anim.has_animation(clip):
                    _fail("Required animation missing "+str([key,clip]));return
            source.queue_free()
        print("CORRECTED_ROSTER_SLOT_OK ",key," ",actual["id"])
    selector._select(0)
    if selector.action_button.text!="Details Pending" or not selector.action_button.disabled:
        _fail("Tiefling placeholder accidentally gameplay-enabled");return
    selector._select(2)
    if selector.action_button.text!="Details Pending" or not selector.action_button.disabled:
        _fail("Male Sea Elf placeholder accidentally gameplay-enabled");return
    selector._select(1)
    if selector.action_button.text!="Preview Sword Slash" or selector.action_button.disabled:
        _fail("Aasimar placeholder was changed");return
    print("CORRECTED_ROSTER_PASS John=>Tiefling Vaelith=>MaleSeaElf Jane=>Aasimar unchanged; Gnome Shifter unchanged; bones=28 all source clips retained")
    quit(0)
