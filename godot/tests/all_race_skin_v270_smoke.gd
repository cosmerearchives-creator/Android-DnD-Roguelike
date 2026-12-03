extends SceneTree
## Original textured quad meshes must honor the palette for every race, not just Goblins.
const AP=preload("res://character_appearance.gd")
const RACES=preload("res://race_catalog.gd")
func _initialize()->void:call_deferred("_run")
func _run()->void:
    var verified:=0
    for gender in ["Female","Male"]:
        var source:=load("res://assets/%s_topology_quad.glb" % gender.to_lower()) as PackedScene
        assert(source!=null)
        var character:Node3D=source.instantiate()
        root.add_child(character)
        var mesh:=AP._body_mesh(character)
        assert(mesh!=null)
        var original:Mesh=mesh.mesh
        var original_material:=original.surface_get_material(0) as BaseMaterial3D
        assert(original_material!=null and original_material.albedo_texture!=null)
        for race in ["Goblin","Hobgoblin","Goliath","Human"]:
            for index in [0,2,5]:
                var tone:Color=RACES.tones(race,"")[index]
                var profile:Dictionary={"race":race,"subrace":"","gender":gender,"head_family":"",
                    "skin_color":tone,"skin_slot":index,"ears":0,"hair":0,"beard":0,
                    "skin_pattern":0,"fur_enabled":false}
                AP.apply(character,profile)
                var material:=mesh.get_surface_override_material(0) as BaseMaterial3D
                assert(material!=null and material.albedo_texture!=null)
                assert(material.albedo_color==Color.WHITE,"Textured body is being multiplied by source skin")
                var pass_material:=material.next_pass as ShaderMaterial
                assert(pass_material!=null and pass_material.shader==AP.SKIN_PATTERN_SHADER)
                assert(pass_material.get_shader_parameter("recolor_skin")==true)
                assert((pass_material.get_shader_parameter("skin_tint") as Color).is_equal_approx(tone))
                assert(material.albedo_texture==original_material.albedo_texture)
                var head:=character.find_child("Head",true,false) as Node3D
                assert(head!=null,"Missing source race head for "+race)
                assert(str(head.get_meta("appearance_asset_path","")).contains("/textured/"))
                var meshes:Array[MeshInstance3D]=[]
                AP._collect_ear_meshes(head,meshes)
                assert(not meshes.is_empty())
                var hmat:=meshes[0].get_surface_override_material(0) as BaseMaterial3D
                assert(hmat!=null and hmat.next_pass is ShaderMaterial)
                var hpass:=hmat.next_pass as ShaderMaterial
                assert(hpass.get_shader_parameter("recolor_skin")==true)
                assert((hpass.get_shader_parameter("skin_tint") as Color).is_equal_approx(tone))
                verified+=1
        character.queue_free()
        await process_frame
    print("ALL_RACE_SKIN_V270_OK ",verified," textured head/body palette combinations")
    quit(0)
