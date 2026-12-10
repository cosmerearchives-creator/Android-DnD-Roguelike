extends SceneTree
const STORY=preload("res://story_progress.gd")
const MOVIE=preload("res://story_cinematic.gd")
func _initialize()->void:call_deferred("_run")
func _fail(why:String)->void:
	printerr("STORY_V285_PORTAL_FAIL ",why)
	paused=false
	quit(1)
func _wait_for_scene(path:String)->Node3D:
	for i in 140:
		await process_frame
		if current_scene!=null and current_scene.scene_file_path==path and current_scene.quest_controller!=null:return current_scene
	return null
func _end_movie(movie:CanvasLayer)->void:
	for i in movie.dialogue.size():movie._advance()
func _run()->void:
	root.size=Vector2i(1536,708)
	for key in ["first_portal_activated","first_quest_entered","first_success_seen","first_death_seen","spoke_before_portal","first_activation_dialogue_seen"]:
		STORY.mark(key,false)
	STORY.clear_entry_snapshot()
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://bounty_quest.cfg"))
	if change_scene_to_file("res://world_hub.tscn")!=OK:_fail("hub load failed");return
	var hub:Node3D=await _wait_for_scene("res://world_hub.tscn")
	if not is_instance_valid(hub):_fail("hub not built");return
	var quest:Node=hub.quest_controller
	quest.accept_quest()
	if not STORY.flag("first_portal_activated") or str(quest.state.status)!="accepted":
		_fail("quest acceptance did not record first activation");return
	quest.enter_quest()
	if not STORY.flag("first_quest_entered") or not FileAccess.file_exists("user://forests_portal_snapshot_combat_status.cfg"):
		_fail("no entry save snapshot");return
	var area:Node3D=await _wait_for_scene("res://goblin_bounty_area.tscn")
	if not is_instance_valid(area):_fail("portal did not enter quest");return
	quest=area.quest_controller
	if str(quest.state.status)!="active":_fail("quest state did not resume in area");return
	quest.begin_return()
	quest._process(4.0)
	if not paused:_fail("first success cinematic did not pause");return
	var movie:CanvasLayer=root.get_child(root.get_child_count()-1)
	if movie.dialogue!=STORY.script_for("success") or not is_instance_valid(movie.portrait_model):
		_fail("first success has wrong dialogue or portrait");return
	_end_movie(movie)
	hub=await _wait_for_scene("res://world_hub.tscn")
	if not is_instance_valid(hub) or paused or not STORY.flag("first_success_seen"):
		_fail("first success did not return and persist");return
	if str(hub.quest_controller.state.status)!="available":
		_fail("portal still active after first success");return
	if not FileAccess.file_exists("user://combat_status.cfg") or not FileAccess.file_exists("user://rest_status.cfg"):
		_fail("return autosave missing");return
	quest=hub.quest_controller
	quest.accept_quest()
	quest.enter_quest()
	area=await _wait_for_scene("res://goblin_bounty_area.tscn")
	if not is_instance_valid(area):_fail("second portal entry failed");return
	var expected_hp:int=area.player_hp
	area.player_combat._on_enemy_attack("Enemy",true,999,"Lethal Attack")
	if area.player_hp!=0 or str(area.quest_controller.state.get("return_reason",""))!="death":
		_fail("death did not trigger portal retrieval hp="+str(area.player_hp)+" status="+str(area.quest_controller.state));return
	area.quest_controller._process(4.0)
	if not paused:_fail("first death cinematic not paused");return
	movie=root.get_child(root.get_child_count()-1)
	if movie.dialogue!=STORY.script_for("death"):
		_fail("first death approved dialogue missing");return
	_end_movie(movie)
	hub=await _wait_for_scene("res://world_hub.tscn")
	if not is_instance_valid(hub) or paused or not STORY.flag("first_death_seen"):
		_fail("first death not persisted or hub missing");return
	if hub.player_hp!=expected_hp or hub.player_hp<=0:
		_fail("portal failed to restore health snapshot expected "+str(expected_hp)+" actual "+str(hub.player_hp));return
	var cfg:=ConfigFile.new()
	if cfg.load("user://forests_story.cfg")!=OK or bool(cfg.get_value("portal","snapshot_active",true)):
		_fail("portal save was not cleared after hub return");return
	STORY.mark("first_activation_dialogue_seen",false)
	STORY.mark("first_quest_entered",false)
	STORY.mark("spoke_before_portal",false)
	if STORY.next_vae_dialogue()!="activation_independent":
		_fail("first activation independent dialogue branch unavailable");return
	print("STORY_V285_PORTAL_OK first_success first_death autosave restoration_hp=",expected_hp," branch=independent")
	quit(0)
