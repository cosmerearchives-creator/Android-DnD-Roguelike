extends SceneTree
## New Game / Continue, the first switch to a new character, the level-up screen and Vae's
## restart. Run with APPDATA isolated.
const SHIFTER=preload("res://predefined_shifter.gd")
const STORY=preload("res://story_progress.gd")
const ROSTER=preload("res://hub_party_roster.gd")
const PROGRESSION=preload("res://progression_rules.gd")
const LEVEL=preload("res://level_up.gd")
var failures:Array[String]=[]
func _initialize()->void:call_deferred("run")
func check(ok:bool,why:String)->void:
	if not ok:failures.append(why);printerr("START_FAIL ",why)
func shot(name:String)->void:
	if DisplayServer.get_name()=="headless" or OS.get_environment("CHOICE_SHOTS")=="":return
	for i in 12:await process_frame
	root.get_texture().get_image().save_png(OS.get_environment("CHOICE_SHOTS")+"/"+name+".png")
func scene(path:String)->Node:
	for i in 1500:
		await process_frame
		var s=current_scene
		if s!=null and s.scene_file_path==path and (not s is Node3D or (s.quest_controller!=null and s._gameplay_started_once)):
			for j in 6:await process_frame
			return s
	check(false,"scene ready "+path)
	return null
func captions(menu:Node)->Array:
	return menu.content.get_children().filter(func(c):return c is Button).map(func(c):return c.text)
func stand_by(w:Node3D,id:String)->void:
	for i in 900:
		if w.hub_party_controller.companions.has(id):break
		w.hub_party_controller._update_mobile_streaming()
		await process_frame
	w.player.global_position=w.hub_party_controller.companions[id].global_position+Vector3(0.6,0.1,0)
	await process_frame
func shown(ui:Control)->int:
	return ui.stage_figures.filter(func(f):return f!=null).size()
## Fill every list and walk to the end.
func finish(ui:Control)->void:
	for guard in 20:
		if ui.current_step in ["Cantrips","Spells"]:ui._fill_picks()
		if ui._is_last_step(ui.current_step):break
		var before:String=ui.current_step+ui.spell_phase
		ui._proceed()
		if ui.current_step+ui.spell_phase==before:check(false,"stuck at "+before);break
	ui._proceed()
func run()->void:
	root.size=Vector2i(1280,720)
	change_scene_to_file("res://front_menu.tscn")
	var menu=await scene("res://front_menu.tscn")
	check(captions(menu)==["New Game","Settings"],"nothing to continue yet: %s" % str(captions(menu)))
	var hero:=ConfigFile.new()
	SHIFTER.write(hero)
	hero.set_value("hero","generation","start-over-test")
	hero.save("user://hero.cfg")
	menu.main_menu()
	check(captions(menu)==["Continue","New Game","Settings"],"continue appears: %s" % str(captions(menu)))
	await shot("menu")
	for seen in ["spoke_before_portal","first_portal_activated","first_quest_entered","intro_seen"]:STORY.mark(seen)
	menu._enter_hub()
	var w=await scene("res://world_hub.tscn")
	if w==null:quit(1);return
	# ---- First switch ----
	check(ROSTER.is_set_up("unknown_shifter") and not ROSTER.is_set_up("unknown_gnome"),"only the starter has been played")
	await stand_by(w,"unknown_tiefling")
	check(w.hub_party_controller.interact(),"asks first")
	var box=w.get_node_or_null("TalkBox")
	check(box!=null and box.answers.get_child_count()==3 and w.hub_party_controller.active_id=="unknown_shifter","three answers, nobody switched yet")
	await shot("first_switch")
	box.pick(2)
	check(not paused and not ROSTER.is_set_up("unknown_tiefling"),"not now")
	await process_frame
	w.hub_party_controller.interact()
	w.get_node("TalkBox").pick(0)
	for i in 4:await process_frame
	check(w.hub_party_controller.active_id=="unknown_tiefling" and ROSTER.is_set_up("unknown_tiefling"),"default character taken over: "+w.hub_party_controller.active_id)
	check(int(w.player_character.level)==1 and w.player_hp==w.player_max_hp,"at level 1, unhurt")
	for i in 5:await process_frame
	check(not LEVEL.is_open(w) and (w.player_character.spell_picks.cantrips as Array).size()==3,"a default caster comes with spells")
	check(not paused,"free to play")
	await stand_by(w,"unknown_gnome")
	var bought:int=int(preload("res://hub_essence_bank.gd").amount()*100)
	w.hub_party_controller.interact()
	w.get_node("TalkBox").pick(1)
	var ui=await scene("res://origin_character_select.tscn")
	if ui==null:quit(1);return
	check(ui.mode=="create" and str(ui.ROSTER[ui.selection].id)=="unknown_gnome" and shown(ui)==1,"only the Gnome is on show (%d)" % shown(ui))
	check(ui.portrait_row.get_child_count()==1 if "portrait_row" in ui else true,"one portrait")
	await shot("create_one")
	finish(ui)
	w=await scene("res://world_hub.tscn")
	check(w.hub_party_controller.active_id=="unknown_gnome" and ROSTER.is_set_up("unknown_gnome"),"the custom Gnome is in play")
	check(str(ROSTER.hero("unknown_shifter").get("generation",""))=="start-over-test","the Shifter is kept")
	check(int(preload("res://hub_essence_bank.gd").amount()*100)==bought,"Essence unchanged")
	check(not paused and not LEVEL.is_open(w),"nothing to choose at level 1")
	# ---- Leveling up ----
	var owner:String=w._combat_owner_key()
	w.player_character["level"]=2
	w.player_max_hp+=4
	preload("res://subclass_choice.gd").offer_if_needed(w,true)
	check(LEVEL.is_open(w) and paused,"the level-up screen opens")
	ui=w.get_node("LevelUp").get_child(0)
	check(shown(ui)==1 and ui._steps()==["Level","Spells"] and ui.action_button.disabled,"Wizard 2: %s" % str(ui._steps()))
	await shot("level_up")
	ui.find_child("Pick_School_of_Evocation",true,false).pressed.emit()
	check(not ui.action_button.disabled,"tradition chosen")
	var known:Array=ui.chosen_wizard_spells.duplicate()
	ui._proceed()
	check(ui.current_step=="Spells" and ui.spell_phase=="book" and ui._pick_limit()==8,"two more spells: %s" % ui._pick_limit())
	ui._toggle_pick(str(known[0]))
	check(known[0] in ui.chosen_wizard_spells,"learned spells stay learned")
	await shot("level_up_spells")
	finish(ui)
	await process_frame
	check(not paused and not LEVEL.is_open(w) and w.player_character.subclass=="School of Evocation" and LEVEL.seen(owner)==2,"chosen and closed")
	check((preload("res://spell_loadout.gd").chosen("Wizard",w.player_character).book as Array).size()==8,"eight spells in the book")
	preload("res://subclass_choice.gd").offer_if_needed(w,true)
	check(not LEVEL.is_open(w),"the same level is not shown twice")
	# ---- Vae ----
	var cfg:=ConfigFile.new()
	cfg.load(PROGRESSION.SAVE)
	cfg.set_value("best_level",owner,3)
	cfg.save(PROGRESSION.SAVE)
	w.player.global_position=w.hub_scenery.get_node("VaelithAstralElf").global_position+Vector3(0.8,0.1,-0.6)
	await process_frame
	check(w.quest_controller.nearby()=="vae","Vae can be spoken to: "+w.quest_controller.nearby())
	w.quest_controller.interact()
	await shot("vae")
	w.get_node("TalkBox").pick(0)
	w.get_node("TalkBox").pick(0)
	ui=await scene("res://origin_character_select.tscn")
	check(ui.mode=="respec" and shown(ui)==1,"creation again, alone")
	finish(ui)
	w=await scene("res://world_hub.tscn")
	check(w._combat_owner_key()==owner and PROGRESSION.best_level(owner)==3,"the experience is kept")
	for i in 1500:
		if LEVEL.is_open(w):break
		await process_frame
	check(LEVEL.is_open(w) and str(w.player_character.get("subclass",""))=="","the levels are chosen again")
	if LEVEL.is_open(w):
		ui=w.get_node("LevelUp").get_child(0)
		check(ui._level_rule().level==2 and int(ui.level_record.level)==3,"straight to level 3")
		await shot("level_up_after_restart")
		ui.find_child("Pick_School_of_Abjuration",true,false).pressed.emit()
		finish(ui)
		check(w.player_character.subclass=="School of Abjuration" and not paused,"a different tradition this time")
	# ---- New Game ----
	ForestLoading_free()
	change_scene_to_file("res://front_menu.tscn")
	menu=await scene("res://front_menu.tscn")
	var sound:=ConfigFile.new()
	sound.set_value("audio","test",5)
	sound.save("user://draw_distance.cfg")
	menu._new_game()
	check(captions(menu)==["Start from scratch","Back"] and STORY.has_progress(),"asks before erasing")
	await shot("new_game")
	check(STORY.reset_for_new_game(),"reset")
	for name in STORY.PROGRESS:check(not FileAccess.file_exists("user://"+name),name+" cleared")
	check(FileAccess.file_exists("user://draw_distance.cfg"),"settings stay")
	var kept:=DirAccess.get_directories_at(STORY.OLD_GAMES)
	check(kept.size()==1 and FileAccess.file_exists(STORY.OLD_GAMES+"/"+kept[0]+"/hero.cfg"),"the old game is in the backup")
	print("START_OVER_SMOKE ","OK" if failures.is_empty() else "FAILED "+str(failures))
	quit(0 if failures.is_empty() else 1)
func ForestLoading_free()->void:
	paused=false
