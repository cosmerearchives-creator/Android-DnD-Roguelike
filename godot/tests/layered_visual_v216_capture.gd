extends SceneTree
const LAYERED=preload("res://layered_humanoid_attack.gd")
func _initialize()->void:call_deferred("_run")
func _run()->void:
 root.size=Vector2i(1673,940)
 var world=(load("res://world.tscn") as PackedScene).instantiate()
 root.add_child(world)
 await process_frame
 world.set_physics_process(false)
 world.pc_mode=false
 world.stick=Vector2(0.8,0.2)
 world.jump_animation_left=0.0
 var model:Node3D=world.player.get_node("CharacterVisual")
 var layer:AnimationTree=model.get_node(LAYERED.NODE_NAME)
 layer.callback_mode_process=AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
 var cam:Camera3D=world.camera
 cam.projection=Camera3D.PROJECTION_PERSPECTIVE
 cam.fov=50
 cam.current=true
 for i in range(4):
  world._physics_process(0.016)
  layer.advance(0.016)
 cam.global_position=world.player.global_position+Vector3(2.0,2.0,3.6)
 cam.look_at(world.player.global_position+Vector3(0.0,1.1,0.0),Vector3.UP)
 world.attack=0.0
 world._attack_once()
 world._physics_process(0.09)
 layer.advance(0.09)
 cam.global_position=world.player.global_position+Vector3(5.0,8.0,12.0)
 cam.look_at(world.player.global_position+Vector3(0.0,2.1,0.0),Vector3.UP)
 assert(LAYERED.is_attacking(layer))
 assert(str((layer.tree_root as AnimationNodeBlendTree).get_node("locomotion").animation).contains("Walk"))
 await RenderingServer.frame_post_draw
 var path:String="G:/ChatGPT Projects/Forests of Hell/Creator Review/v216_player_walking_attack.png"
 var status:Error=root.get_texture().get_image().save_png(path)
 print("V216_GPU_CAPTURE ",status," path ",path," mask_tracks ",layer.get_meta("upper_tracks")," player_position ",world.player.global_position," active ",LAYERED.is_attacking(layer))
 quit(0 if status==OK else 1)
