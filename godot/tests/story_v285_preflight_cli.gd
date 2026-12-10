extends SceneTree
const STORY=preload("res://story_progress.gd")
const CINEMATIC=preload("res://story_cinematic.gd")
const HUD=preload("res://hud.gd")
const BOUNTY=preload("res://bounty_quest_controller.gd")
var completed:bool=false

func _initialize()->void:call_deferred("_run")
func _fail(why:String)->void:
	printerr("STORY_V285_PREFLIGHT_FAIL ",why)
	paused=false
	quit(1)
func _run()->void:
	root.size=Vector2i(1536,708)
	for key in ["intro_seen","spoke_before_portal","first_portal_activated","first_activation_dialogue_seen","first_quest_entered","first_success_seen","first_death_seen"]:
		if not STORY.mark(key,false):_fail("story marker write "+key);return
	# Dialogue may be rewritten; it only has to exist for each story beat.
	if STORY.script_for("intro").is_empty() or STORY.script_for("success").is_empty() or STORY.script_for("death").is_empty():
		_fail("story dialogue missing");return
	if STORY.next_vae_dialogue()!="guidance":_fail("pre-quest guidance unavailable");return
	var cinematic:CanvasLayer=CINEMATIC.new()
	cinematic.configure(STORY.script_for("intro"),func()->void:completed=true,true)
	root.add_child(cinematic)
	await process_frame
	if not paused or not is_instance_valid(cinematic.portrait_model) or cinematic.portrait_camera==null:
		_fail("lit 3D human-form Vae cinematic not mounted/paused");return
	if not is_instance_valid(cinematic.light):_fail("portrait spotlight missing");return
	if cinematic.text_label.text!=STORY.INTRO[0]:_fail("opening dialogue not exact");return
	for i in STORY.INTRO.size():cinematic._advance()
	await process_frame
	if paused or not completed:_fail("opening did not complete cleanly");return
	if change_scene_to_file("res://world_hub.tscn")!=OK:_fail("hub could not load");return
	for i in 32:await process_frame
	var world:Node3D=current_scene
	if world==null or world.quest_controller==null or not world.hub_mode:
		_fail("first hub entry unavailable");return
	var camera_start:float=world.camera.size
	world.hud_action("Zoom In")
	if world.camera.size>=camera_start or world.camera.size!=world.camera_ortho_size:
		_fail("mobile zoom in did not change orthogonal projection");return
	world.hud_action("Zoom Out")
	if not is_equal_approx(world.camera.size,camera_start):
		_fail("mobile zoom out did not restore the original projection");return
	world.quest_controller.talk_to_vae()
	if not paused or STORY.next_vae_dialogue()!="":
		_fail("optional Vae guidance not triggered exactly once");return
	var dialogue:Node=root.get_child(root.get_child_count()-1)
	if dialogue.cinematic or dialogue.dialogue.size()!=3:
		_fail("guidance was not an in-hub conversation");return
	for i in 3:dialogue._advance()
	await process_frame
	if paused:_fail("guidance failed to resume");return
	world.quest_controller.accept_quest()
	if STORY.next_vae_dialogue()!="activation_taught":
		_fail("first portal activation branch does not respect prior guidance");return
	world.quest_controller.talk_to_vae()
	dialogue=root.get_child(root.get_child_count()-1)
	if not paused or dialogue.dialogue[0]!=STORY.FIRST_ACTIVATION_TAUGHT[0]:
		_fail("prior-guidance portal dialogue wrong");return
	dialogue._advance()
	await process_frame
	if paused or STORY.next_vae_dialogue()!="":
		_fail("first activation dialogue repeated");return
	print("STORY_V285_PREFLIGHT_OK opening=10 guidance=3 portal_branch=trained mobile_zoom=",camera_start)
	quit(0)
