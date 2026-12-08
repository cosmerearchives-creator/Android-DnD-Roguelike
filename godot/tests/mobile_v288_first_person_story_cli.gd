extends SceneTree
const STORY=preload("res://story_progress.gd")
const CINEMATIC=preload("res://story_cinematic.gd")
const CLOCK=preload("res://gameplay_clock.gd")
func _initialize()->void:call_deferred("_run")
func fail(why:String)->void:
    printerr("MOBILE_V288_FAIL "+why)
    paused=false
    quit(1)
func _run()->void:
    root.size=Vector2i(1536,708)
    # Isolated per-test user directory: never run against a human save.
    STORY.mark("intro_seen")
    STORY.mark("first_portal_activated")
    var clock=CLOCK.new()
    clock.elapsed=270000.0
    clock.save_state("test")
    var bank=ConfigFile.new()
    bank.set_value("shared","value",123)
    bank.save("user://v288_untouched_test.cfg")
    if not STORY.reset_for_new_game():fail("reset failed");return
    if STORY.flag("intro_seen") or STORY.flag("first_portal_activated"):fail("story markers survived New Game");return
    if FileAccess.file_exists("user://world_clock.cfg"):fail("old elapsed days survived New Game");return
    var fresh=CLOCK.new()
    fresh.load_state("test")
    if fresh.day()!=1 or not is_equal_approx(fresh.hour(),8.0):fail("new day not Day 1, 8 AM");return
    var retained=ConfigFile.new()
    if retained.load("user://v288_untouched_test.cfg")!=OK or int(retained.get_value("shared","value",0))!=123:fail("unrelated save altered");return
    var scene:CanvasLayer=CINEMATIC.new()
    scene.configure(STORY.script_for("intro"),Callable(),true)
    root.add_child(scene)
    await process_frame
    if scene.portrait_model==null or scene.portrait_camera==null:
        fail("Vae portrait unavailable");return
    # Her source rig faces +X, not the +Z implied by a zero yaw. Check the
    # actual forward vector against the camera, rather than a bare angle.
    var source_forward:Vector3=scene.portrait_model.global_basis*Vector3.RIGHT
    var toward_camera:Vector3=scene.portrait_camera.global_position-scene.portrait_model.global_position
    source_forward.y=0.0
    toward_camera.y=0.0
    if source_forward.normalized().dot(toward_camera.normalized())<0.95:
        fail("Vae's real source forward axis is not facing the cinematic camera");return
    var animation=scene.portrait_model.find_child("AnimationPlayer",true,false) as AnimationPlayer
    if animation==null or animation.current_animation!="origin_retarget/Idle_10":
        fail("Vae not using Idle_10");return
    animation.seek(1.0,true)
    source_forward=scene.portrait_model.global_basis*Vector3.RIGHT
    source_forward.y=0.0
    toward_camera=scene.portrait_camera.global_position-scene.portrait_model.global_position
    toward_camera.y=0.0
    if source_forward.normalized().dot(toward_camera.normalized())<0.95:
        fail("Idle_10 no longer faces the cinematic camera");return
    for i in scene.dialogue.size():scene._advance()
    await process_frame
    if change_scene_to_file("res://world_hub.tscn")!=OK:fail("hub scene unavailable");return
    for i in 38:await process_frame
    var world:Node3D=current_scene
    if world==null or world.pc_mode or world.hud==null:fail("mobile hub missing");return
    if not world.hud.buttons.has("Camera View"):fail("mobile camera toggle missing");return
    world.hud_action("Camera View")
    world.player_camera.update_camera()
    if not world.first_person or world.camera.projection!=Camera3D.PROJECTION_PERSPECTIVE:
        fail("first person did not switch to perspective");return
    if not is_equal_approx(world.camera.global_position.y-world.player.global_position.y,world._camera_eye_height()):
        fail("eye height incorrect");return
    if not world.hud.mobile_first_person:fail("mobile HUD mode indicator wrong");return
    var yaw:float=world.camera_yaw
    var drag:=InputEventScreenDrag.new()
    drag.index=9
    drag.position=Vector2(750,280)
    drag.relative=Vector2(70,-30)
    world._unhandled_input(drag)
    if is_equal_approx(yaw,world.camera_yaw):fail("right-side touch look missing");return
    yaw=world.camera_yaw
    drag.index=world.hud.finger
    drag.relative=Vector2(70,0)
    world._unhandled_input(drag)
    if not is_equal_approx(yaw,world.camera_yaw):fail("movement finger rotated camera");return
    world.hud_action("Camera View")
    world.player_camera.update_camera()
    if world.first_person or world.camera.projection!=Camera3D.PROJECTION_ORTHOGONAL:
        fail("third-person mode failed to restore");return
    print("MOBILE_V288_OK new_game_day1 story_reset vae_face_idle10 first_person_touch_toggle")
    quit(0)
