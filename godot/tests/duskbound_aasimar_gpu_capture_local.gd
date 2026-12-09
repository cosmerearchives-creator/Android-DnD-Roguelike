extends SceneTree
## Three visual review frames of generated character in Godot Compatibility renderer.
const MODEL:PackedScene=preload("res://assets/origin_preview_local/unknown_aasimar_duskbound.glb")
const WEAPON=preload("res://origin_signature_equipment.gd")
var hero:Node3D
var camera:Camera3D
var panel:Node3D

func _initialize()->void:
    call_deferred("_begin")

func _begin()->void:
    panel=Node3D.new()
    root.add_child(panel)
    var env_node:=WorldEnvironment.new()
    var env:=Environment.new()
    env.background_mode=Environment.BG_COLOR
    env.background_color=Color("#11101b")
    env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
    env.ambient_light_color=Color("#a6b5d3")
    env.ambient_light_energy=0.7
    env.reflected_light_source=Environment.REFLECTION_SOURCE_BG
    env.tonemap_mode=Environment.TONE_MAPPER_FILMIC
    env_node.environment=env
    panel.add_child(env_node)
    var key:=DirectionalLight3D.new()
    key.rotation_degrees=Vector3(-45,30,-25)
    key.light_energy=1.8
    key.light_color=Color("#ffe4ba")
    panel.add_child(key)
    var fill:=DirectionalLight3D.new()
    fill.rotation_degrees=Vector3(-10,-115,10)
    fill.light_color=Color("#799dff")
    fill.light_energy=1.4
    panel.add_child(fill)
    hero=MODEL.instantiate() as Node3D
    panel.add_child(hero)
    if not WEAPON.sync(hero,"unknown_aasimar",{"Main Hand":"voidreaver_greatsword","Off Hand":""}):
        push_error("DUSKBOUND_PREVIEW_WEAPON_FAILURE")
        quit(1)
        return
    camera=Camera3D.new()
    camera.current=true
    camera.projection=Camera3D.PROJECTION_PERSPECTIVE
    camera.fov=35
    camera.near=.08
    panel.add_child(camera)
    await _capture("front",Vector3(0.1,2.05,5.7))
    await _capture("three_quarter",Vector3(3.8,2.15,4.6))
    await _capture("back",Vector3(0.1,2.08,-5.7))
    print("DUSKBOUND_GPU_CAPTURE_PASS front,three_quarter,back")
    quit(0)

func _capture(tag:String,location:Vector3)->void:
    camera.global_position=location
    camera.look_at(Vector3(0,1.29,0))
    for i in range(15):await process_frame
    var output:String="G:/ChatGPT Projects/Forests of Hell/ForestsOfHellSource/dist/duskbound_"+tag+".png"
    var image:Image=root.get_texture().get_image()
    if image.save_png(output)!=OK:
        push_error("DUSKBOUND_CAPTURE_SAVE_FAILED "+output)
        quit(1)
        return
    print("DUSKBOUND_FRAME ",tag," size=",image.get_width(),"x",image.get_height())
