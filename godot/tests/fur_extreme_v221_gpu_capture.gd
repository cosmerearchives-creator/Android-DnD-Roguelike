extends SceneTree
const A=preload("res://character_appearance.gd")
func _initialize()->void:call_deferred("_run")
func _run()->void:
    var viewport:=SubViewport.new()
    viewport.size=Vector2i(1200,760)
    viewport.render_target_update_mode=SubViewport.UPDATE_ALWAYS
    root.add_child(viewport)
    var world:=Node3D.new()
    viewport.add_child(world)
    var light:=DirectionalLight3D.new()
    light.rotation_degrees=Vector3(-35,20,0)
    light.light_energy=2.0
    world.add_child(light)
    var environment:=WorldEnvironment.new()
    environment.environment=Environment.new()
    environment.environment.background_mode=Environment.BG_COLOR
    environment.environment.background_color=Color(0.075,0.095,0.11,1)
    environment.environment.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
    environment.environment.ambient_light_color=Color.WHITE
    environment.environment.ambient_light_energy=0.7
    world.add_child(environment)
    var camera:=Camera3D.new()
    camera.projection=Camera3D.PROJECTION_ORTHOGONAL
    camera.size=3.2
    camera.position=Vector3(0,1.3,6.0)
    world.add_child(camera)
    camera.current=true
    camera.look_at(Vector3(0,1.2,0))
    for i in range(2):
        var model:Node3D=(load("res://assets/female_no_race_base.glb") as PackedScene).instantiate()
        world.add_child(model)
        model.position=Vector3(-0.85 if i==0 else 0.85,0,0)
        var data:=A.settings()
        data["hair"]=0
        data["beard"]=0
        data["ears"]=0
        data["skin_color"]=Color("#958071")
        data["fur_enabled"]=i==1
        data["fur_color"]=Color("#9d8066")
        data["fur_tiling"]=18.0
        data["fur_under_length"]=0.09
        data["fur_under_density"]=1.0
        data["fur_guard_density"]=0.30
        A.apply(model,data)
    for f in range(12):await process_frame
    var target:="G:/ChatGPT Projects/Forests of Hell/Creator Review/fur_extreme_v221_comparison.png"
    var img:=viewport.get_texture().get_image()
    assert(img!=null and img.get_width()==1200)
    var result:=img.save_png(target)
    print("FUR_EXTREME_V221_CAPTURE ",result," saved ",target)
    viewport.queue_free()
    quit(0 if result==OK else 2)
