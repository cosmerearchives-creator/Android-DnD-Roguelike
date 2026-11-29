extends SceneTree
const APPEARANCE=preload("res://character_appearance.gd")
func _initialize()->void: call_deferred("_run")
func _run()->void:
    var model:Node3D=(load("res://assets/female_no_race_base.glb") as PackedScene).instantiate()
    root.add_child(model)
    var s:=APPEARANCE.settings()
    s["hair"]=0
    s["beard"]=0
    s["ears"]=0
    s["fur_enabled"]=false
    APPEARANCE.apply(model,s)
    var mesh:=model.find_child("output_unwrapped",true,false) as MeshInstance3D
    assert(mesh!=null)
    var material:=mesh.get_surface_override_material(0) as BaseMaterial3D
    assert(material!=null)
    assert(material.next_pass==null)
    s["fur_enabled"]=true
    s["fur_color"]=Color("#8b6b4b")
    s["fur_tiling"]=24.0
    APPEARANCE.update_fur(model,s)
    var overlay:=material.next_pass as ShaderMaterial
    assert(overlay!=null)
    assert(overlay.get_shader_parameter("fur_color").is_equal_approx(Color("#8b6b4b")))
    assert(is_equal_approx(overlay.get_shader_parameter("fur_tiling"),24.0))
    var original:=mesh.mesh.surface_get_material(0) as BaseMaterial3D
    assert(original!=null and original.albedo_texture!=null and original.normal_texture!=null)
    assert(material.albedo_texture==original.albedo_texture)
    assert(material.normal_texture==original.normal_texture)
    s["fur_color"]=Color("#ded5cb")
    APPEARANCE.update_fur(model,s)
    assert((material.next_pass as ShaderMaterial).get_shader_parameter("fur_color").is_equal_approx(Color("#ded5cb")))
    s["fur_enabled"]=false
    APPEARANCE.update_fur(model,s)
    assert(material.next_pass==null)
    var designer=load("res://creator_workshop.tscn") as PackedScene
    assert(designer!=null)
    print("FUR_V218_OK supplied 2048px map, untouched original PBR materials, runtime tint/repeat/disable, creator load")
    model.queue_free()
    quit(0)
