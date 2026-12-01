extends SceneTree
## Non-destructive scalp coverage for the original asymmetric source hairstyles.
const AP=preload("res://character_appearance.gd")
const RULES=preload("res://race_head_rules.gd")
const WEAR=preload("res://player_equipment_visual.gd")
var errors:Array[String]=[]
func check(ok:bool,note:String)->void:
    if not ok:errors.append(note)
func _initialize()->void:call_deferred("_run")
func _run()->void:
    var total:=0
    for profile in RULES.HEAD_OPTIONS:
        for family in RULES.HEAD_OPTIONS[profile]:
            for gender in ["Female","Male"]:
                var model_id:String="female_leather_trial" if gender=="Female" else "male_no_race"
                var pack:=load(WEAR.asset(model_id)) as PackedScene
                var body:=pack.instantiate() as Node3D
                root.add_child(body)
                var source_skeleton:=AP._skeleton(body)
                var bones:int=source_skeleton.get_bone_count()
                var a:Dictionary={"race":profile,"subrace":"","head_family":family,
                    "gender":gender,"head":0,"hair":1,"beard":0,"ears":0,
                    "skin_color":Color("#aa9988"),"hair_color":Color("#d6a77d"),
                    "hair_scale":1.4,"hair_offset":Vector3(0.03,0.02,-0.01)}
                RULES.enforce(a)
                AP.apply(body,a)
                var attach:=body.find_child("ModularAppearance",true,false)
                var head:Node3D=attach.get_node_or_null("Head") if attach else null
                var hair:Node3D=attach.get_node_or_null("Hair") if attach else null
                check(head!=null and hair!=null,profile+"/"+gender+" head/hair not attached")
                if head!=null and hair!=null:
                    var mesh:=AP._ear_instance_mesh(head)
                    var material:=mesh.get_surface_override_material(0) as BaseMaterial3D if mesh!=null else null
                    # The originally textured female Goblin head must retain
                    # its authored atlas and ignore unpainted scalp pigments.
                    var textured:bool=str(head.get_meta("appearance_asset_path",""))==RULES.EXISTING_FEMALE_GOBLIN
                    if not textured:
                        var pigment:=material.next_pass as ShaderMaterial if material!=null else null
                        check(pigment!=null,profile+"/"+gender+" missing scalp pass")
                        if pigment!=null:
                            check(is_equal_approx(float(pigment.get_shader_parameter("hair_present")),1.0),profile+"/"+gender+" scalp still bald")
                            var before:Color=pigment.get_shader_parameter("hair_tint")
                            a["hair_color"]=Color("#54b9a6")
                            AP.update_hair_color(body,a)
                            var after:Color=pigment.get_shader_parameter("hair_tint")
                            check(before!=after,profile+"/"+gender+" scalp ignores adjustable hair color")
                            a["hair"]=0
                            AP.apply(body,a)
                            var updated:=AP._ear_instance_mesh(head)
                            var restored_mat:=updated.get_surface_override_material(0) as BaseMaterial3D
                            var restored:=restored_mat.next_pass as ShaderMaterial
                            check(is_equal_approx(float(restored.get_shader_parameter("hair_present")),0.0),profile+"/"+gender+" bald choice still has colored scalp")
                    check(source_skeleton.get_bone_count()==bones,profile+"/"+gender+" source rig changed")
                total+=1
                body.queue_free()
                await process_frame
    print("HAIR_SCALP_V248_OK profiles=",total," failures=",errors.size())
    for e in errors:printerr("HAIR_SCALP_V248_FAILED: ",e)
    quit(1 if not errors.is_empty() else 0)
