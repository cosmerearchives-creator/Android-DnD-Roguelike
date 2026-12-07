extends SceneTree
# Measure static allocations of the original source imports without modifying them.
const ASSETS:Array[String]=[
 "res://assets/origin_preview_local/unknown_shifter_source.glb",
 "res://assets/origin_preview_local/unknown_gnome_grip.glb",
 "res://assets/hub_v1/workshop.glb",
 "res://assets/hub_v1/house.glb",
 "res://assets/hub_v1/merchant_house_source_pbr.glb",
 "res://assets/hub_v1/minotaur.glb",
 "res://assets/hub_v1/two_handed_maul.glb",
 "res://assets/astral_preview_local/violet_astral_enchantress_source.glb",
 "res://assets/hub_v1/portal_altar_off.glb",
 "res://assets/hub_v1/portal_altar_on.glb",
 "res://assets/hub_v1/bounty_board.glb",
 "res://assets/hub_v1/farm_cow_source.glb",
 "res://assets/hub_v1/hay_wagon_source.glb",
 "res://assets/humanoid_mixamo_animation_library.glb",
 "res://assets/twig_blight.glb"]
var retained:Array[Resource]=[]
func _initialize()->void:call_deferred("_run")
func _run()->void:
    print("PROFILE_INITIAL_MB=",roundi(OS.get_static_memory_usage()/1048576.0))
    for path in ASSETS:
        var before:int=OS.get_static_memory_usage()
        var scene:PackedScene=load(path) as PackedScene
        if scene==null:
            printerr("PROFILE_MISSING ",path)
            quit(1)
            return
        retained.append(scene)
        print("PROFILE_SOURCE_MB ",path," delta=",roundi(float(OS.get_static_memory_usage()-before)/1048576.0)," total=",roundi(OS.get_static_memory_usage()/1048576.0))
        await process_frame
    print("PROFILE_DONE_MB=",roundi(OS.get_static_memory_usage()/1048576.0))
    quit(0)
