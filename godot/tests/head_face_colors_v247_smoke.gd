extends SceneTree
# Body-derived skin albedo, independent user eye/lip pigment and original rigs.
const APPEARANCE=preload("res://character_appearance.gd")
const RULES=preload("res://race_head_rules.gd")
const WEAR=preload("res://player_equipment_visual.gd")
var failures:Array[String]=[]
var checked:int=0

func check(condition:bool,message:String)->void:
    if not condition:failures.append(message)

func _initialize()->void:call_deferred("_run")

func _run()->void:
    var models:Dictionary={
        "Female":load(WEAR.asset("female_leather_trial")) as PackedScene,
        "Male":load(WEAR.asset("male_no_race")) as PackedScene
    }
    for profile in RULES.HEAD_OPTIONS.keys():
        for family in RULES.HEAD_OPTIONS[profile]:
            for gender in ["Female","Male"]:
                var race:Dictionary={
                    "race":profile,"gender":gender,"head_family":family,
                    "head":0,"ears":0,"hair":0,"beard":0,
                    "skin_color":Color("#72a5db"),"skin_slot":0,
                    "eye_color":Color("#22aaff"),"lip_color":Color("#cc4477")
                }
                RULES.enforce(race)
                var node=(models[gender] as PackedScene).instantiate() as Node3D
                root.add_child(node)
                APPEARANCE.apply(node,race)
                var attach:=node.find_child("ModularAppearance",true,false)
                var head:=attach.get_node_or_null("Head") as Node3D if attach!=null else null
                check(head!=null,str(profile)+"/"+gender+" missing race head")
                if head==null:
                    node.free()
                    continue
                var meshes:Array[MeshInstance3D]=[]
                APPEARANCE._collect_ear_meshes(head,meshes)
                check(not meshes.is_empty(),str(profile)+"/"+gender+" missing head geometry")
                var base:Color=APPEARANCE.HEAD_MALE_BODY_BASE if gender=="Male" else APPEARANCE.HEAD_FEMALE_BODY_BASE
                for mesh in meshes:
                    for i in range(mesh.mesh.get_surface_count()):
                        var material:=mesh.get_surface_override_material(i) as BaseMaterial3D
                        check(material!=null,str(profile)+"/"+gender+" missing PBR override")
                        if material==null or material.albedo_texture!=null:continue
                        var expected:=Color(base.r*race.skin_color.r,base.g*race.skin_color.g,base.b*race.skin_color.b)
                        check(material.albedo_color.is_equal_approx(expected),str(profile)+"/"+gender+" head/body mismatch")
                        var overlay:=material.next_pass as ShaderMaterial
                        check(overlay!=null and overlay.shader==APPEARANCE.FACIAL_COLORS_SHADER,str(profile)+"/"+gender+" facial pigment pass missing")
                        if overlay!=null:
                            check((overlay.get_shader_parameter("iris_tint") as Color).is_equal_approx(race.eye_color),str(profile)+"/"+gender+" eye pigment wrong")
                            check((overlay.get_shader_parameter("lip_tint") as Color).is_equal_approx(race.lip_color),str(profile)+"/"+gender+" lip pigment wrong")
                            var axis:float=1.0 if str(head.get_meta("appearance_asset_path","")).ends_with("female_gith.glb") else 0.0
                            check(is_equal_approx(float(overlay.get_shader_parameter("gith_vertical_axis")),axis),str(profile)+"/"+gender+" coordinate basis wrong")
                # Same instance is updated in place. No duplicate shader passes.
                race["eye_color"]=Color("#ff3300")
                race["lip_color"]=Color("#117733")
                APPEARANCE._update_race_head_face(head,race,gender=="Male")
                var selected:MeshInstance3D=meshes[0]
                var mat:=selected.get_surface_override_material(0) as BaseMaterial3D
                if mat!=null and mat.albedo_texture==null:
                    var top:=mat.next_pass as ShaderMaterial
                    check(top!=null and (top.get_shader_parameter("iris_tint") as Color).is_equal_approx(race.eye_color),str(profile)+"/"+gender+" live eye recolor failed")
                    check(top!=null and (top.get_shader_parameter("lip_tint") as Color).is_equal_approx(race.lip_color),str(profile)+"/"+gender+" live lip recolor failed")
                checked+=1
                node.free()
    var creator=load("res://creator_workshop.tscn").instantiate() as Control
    root.add_child(creator)
    await process_frame
    creator._show_category("Eye Color")
    check(creator.controls.get_node_or_null("EyeColorPicker")!=null,"Eye Color picker not in creator")
    creator._show_category("Makeup")
    check(creator.controls.get_node_or_null("LipColorPicker")!=null,"Makeup lip picker not in creator")
    creator.queue_free()
    print("HEAD_FACE_COLORS_V247_OK tested=",checked," errors=",failures.size())
    for failure in failures:printerr("HEAD_FACE_COLORS_V247_FAILED: ",failure)
    quit(0 if failures.is_empty() else 1)
