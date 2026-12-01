extends SceneTree
## Verify fur on actual supplied race heads, with eyes/lips protected.
const AP=preload("res://character_appearance.gd")
const RULES=preload("res://race_head_rules.gd")
const WEAR=preload("res://player_equipment_visual.gd")
const SHELL=preload("res://fur_shell_renderer.gd")
var errors:Array[String]=[]
var checked:int=0
var untextured_surfaces:int=0

func _initialize()->void:call_deferred("_run")

func check(condition:bool,description:String)->void:
    if not condition:errors.append(description)

func _run()->void:
    var coat_code:String=(load("res://fur_skin_overlay.gdshader") as Shader).code
    var shell_code:String=(load("res://fur_shell_layer.gdshader") as Shader).code
    for code in [coat_code,shell_code]:
        check(code.contains("exposed_head_skin") and code.contains("eye_radius") and code.contains("lip_radius"),"Eye/lip fur exclusions missing from shader")
        check(code.contains("original_local_position") and code.contains("gith_vertical_axis"),"Face coordinates missing from shader")
    var female:=load(WEAR.asset("female_leather_trial")) as PackedScene
    var male:=load(WEAR.asset("male_no_race")) as PackedScene
    check(female!=null and male!=null,"Original approved body assets are missing")
    if female==null or male==null:quit(1);return
    for spec in [
        {"profile":"Bugbear","family":"Orc","gender":"Female"},
        {"profile":"Bugbear","family":"Orc","gender":"Male"},
        {"profile":"Firbolg","family":"Orc","gender":"Female"},
        {"profile":"Shifter","family":"Feline","gender":"Female"},
        {"profile":"Shifter","family":"Ursine","gender":"Male"},
        {"profile":"Shifter","family":"Lupine","gender":"Male"}
    ]:
        var gender:String=str(spec.gender)
        var data:Dictionary={
            "race":spec.profile,"gender":gender,"head_family":spec.family,
            "head":0,"ears":0,"hair":0,"beard":0,
            "eye_color":Color("#2277dd"),"lip_color":Color("#bb3377"),
            "skin_slot":0,"skin_color":Color("#baaa98")
        }
        RULES.enforce(data)
        check(bool(data.fur_enabled),"Furred race unexpectedly disabled: "+str(spec))
        var node:Node3D=(female if gender=="Female" else male).instantiate()
        root.add_child(node)
        AP.apply(node,data)
        var attach:=node.find_child("ModularAppearance",true,false) as BoneAttachment3D
        var head:=attach.get_node_or_null("Head") as Node3D if attach!=null else null
        check(head!=null,str(spec)+" missing head")
        if head==null:
            node.queue_free()
            await process_frame
            continue
        var meshes:Array[MeshInstance3D]=AP._head_meshes(node)
        check(not meshes.is_empty(),str(spec)+" missing head surfaces")
        for mesh in meshes:
            for surf in range(mesh.mesh.get_surface_count()):
                var material:=mesh.get_surface_override_material(surf) as BaseMaterial3D
                check(material!=null,str(spec)+" missing head material")
                if material==null:continue
                if material.albedo_texture==null:untextured_surfaces+=1
                var pigment:=material.next_pass as ShaderMaterial
                var coat:ShaderMaterial=null
                if pigment!=null and bool(pigment.get_meta("foh_race_facial_pigment",false)):
                    check((pigment.get_shader_parameter("iris_tint") as Color).is_equal_approx(data.eye_color),str(spec)+" eye pigment changed")
                    check((pigment.get_shader_parameter("lip_tint") as Color).is_equal_approx(data.lip_color),str(spec)+" lip pigment changed")
                    coat=pigment.next_pass as ShaderMaterial
                else:
                    coat=pigment
                check(coat!=null and bool(coat.get_meta("foh_fur_overlay",false)),str(spec)+" head coat not attached")
                if coat!=null:
                    check(coat.shader==AP.FUR_SHADER,str(spec)+" wrong fur shader")
                    check(coat.get_shader_parameter("head_surface")==true,str(spec)+" head exclusion not configured")
            var layers:=mesh.get_node_or_null(SHELL.ROOT_NAME) as Node3D
            check(layers!=null,str(spec)+" missing 3D fur shells")
            if layers!=null:
                check(layers.get_child_count()==SHELL.MAX_UNDER+SHELL.MAX_GUARD,str(spec)+" incorrect shell count")
                for layer in layers.get_children():
                    var shader:ShaderMaterial=(layer as MeshInstance3D).material_override as ShaderMaterial
                    check(shader!=null and shader.get_shader_parameter("head_surface")==true,str(spec)+" shell missing face exclusion")
        # Disabling fur must preserve the underlying face pigment and clear shells.
        data["fur_enabled"]=false
        AP.update_fur(node,data)
        for mesh in meshes:
            check(mesh.get_node_or_null(SHELL.ROOT_NAME)==null,str(spec)+" stale shell layers after disable")
            var mat:=mesh.get_surface_override_material(0) as BaseMaterial3D
            var face:=mat.next_pass as ShaderMaterial if mat!=null else null
            if face!=null and bool(face.get_meta("foh_race_facial_pigment",false)):
                check(face.next_pass==null,str(spec)+" stale coat after disable")
                check((face.get_shader_parameter("iris_tint") as Color).is_equal_approx(data.eye_color),str(spec)+" eye color lost on disable")
        data["fur_enabled"]=true
        AP.update_fur(node,data)
        for mesh in meshes:
            check(mesh.get_node_or_null(SHELL.ROOT_NAME)!=null,str(spec)+" shell layers not restored")
        checked+=1
        node.queue_free()
        await process_frame
    check(untextured_surfaces>0,"No textureless race-head materials were exercised")
    print("HEAD_FUR_V254_OK checked=",checked," textureless_surfaces=",untextured_surfaces," errors=",errors.size())
    for err in errors:printerr("HEAD_FUR_V254_FAILED ",err)
    quit(0 if errors.is_empty() else 1)
