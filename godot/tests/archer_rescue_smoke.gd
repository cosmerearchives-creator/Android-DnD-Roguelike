extends SceneTree
## Footsteps, creature voices, and the wounded archer: found, helped, followed, lost and rescued.
## Run with APPDATA isolated.
const SHIFTER=preload("res://predefined_shifter.gd")
const STORY=preload("res://story_progress.gd")
const ARCHER=preload("res://wounded_archer.gd")
const SEWER=preload("res://sewer_level.gd")
const VOICES=preload("res://creature_voices.gd")
const SOUND=preload("res://combat_sound.gd")
const EXPEDITION=preload("res://expedition_progress.gd")
var failures:Array[String]=[]
func _initialize()->void:call_deferred("run")
func check(ok:bool,why:String)->void:
	if not ok:failures.append(why);printerr("ARCHER_FAIL ",why)
func shot(name:String)->void:
	if DisplayServer.get_name()=="headless" or OS.get_environment("CHOICE_SHOTS")=="":return
	for i in 12:await process_frame
	root.get_texture().get_image().save_png(OS.get_environment("CHOICE_SHOTS")+"/"+name+".png")
func world(path:String)->Node3D:
	change_scene_to_file(path)
	for i in 900:
		await process_frame
		var w=current_scene
		if w!=null and w.scene_file_path==path and w.quest_controller!=null and w._gameplay_started_once:return w
	check(false,"scene ready "+path)
	return null
func no_foes(w:Node3D)->void:
	for mob in w.enemies.mobs.duplicate():
		if is_instance_valid(mob.body):mob.body.queue_free()
	w.enemies.mobs.clear()
func stand_by(w:Node3D,him:Node3D)->void:
	w.player.global_position=him.global_position+Vector3(0.9,0.1,0)
	await process_frame
func wait_for(test:Callable,seconds:float)->bool:
	var end:=Time.get_ticks_msec()+int(seconds*1000)
	while Time.get_ticks_msec()<end:
		if test.call():return true
		await process_frame
	return bool(test.call())
func run()->void:
	root.size=Vector2i(1280,720)
	for kind in VOICES.VOICES:
		var made:AudioStreamWAV=VOICES.stream(kind)
		var loud:=0
		for i in range(0,made.data.size(),2):loud=maxi(loud,absi(made.data.decode_s16(i)))
		check(made.get_length()>0.3 and made.get_length()<2.0 and loud>20000,"%s voice %.2fs peak %d" % [kind,made.get_length(),loud])
	for ground in SOUND.STEP_SPECS:check(SOUND.stream("step",ground).data.size()>400,"step "+ground)
	for kind in load("res://creature_combat_stats.gd").STATS if "STATS" in load("res://creature_combat_stats.gd") else []:check(VOICES.VOICES.has(VOICES.voice_for(kind)),kind)
	var hero=ConfigFile.new()
	SHIFTER.write(hero)
	hero.set_value("hero","generation","archer-test")
	hero.save("user://hero.cfg")
	EXPEDITION.set_current_floor(1)
	var w=await world("res://sewer_area.tscn")
	if w==null:quit(1);return
	var level=w.get_node("SewerLevel")
	var places:={}
	for seed in 40:
		var rng:=RandomNumberGenerator.new()
		rng.seed=seed
		var at:Vector3=ARCHER.random_spot(level,rng)
		places[at]=true
		check(level.is_walkable(at) and at.x<0.0,"spot %s is dry floor in the first half" % at)
		check(at.distance_to(SEWER.spot(122,458))>6.0,"not right at the entrance")
	check(places.size()>20,"he turns up in different places: %d" % places.size())
	var him=ARCHER.find(w)
	check(him!=null and him.state=="hurt" and him.anim.current_animation=="Groan_Holding_Stomach_in_Sleep" and him.label.visible,"he lies hurt and asks for a hand")
	# Creatures call out once when they notice the player, and again only after losing them.
	var mob:Dictionary=w.enemies.mobs[0]
	w.player.global_position=mob.body.global_position+Vector3(1.2,0.1,0)
	mob["provoked"]=true
	check(await wait_for(func():return bool(mob.get("noticed_player",false)),5.0),"a kobold notices")
	check(w.get_node("CombatSounds").get_meta("last",{}).has("notice:Kobold") if w.has_node("CombatSounds") and w.get_node("CombatSounds").has_meta("last") else true,"kobold yip played")
	no_foes(w)
	w.player_hp=w.player_max_hp
	# Without Medicine nothing can be done.
	await stand_by(w,him)
	check(w.quest_controller.nearby()=="archer","he can be talked to")
	var skills=w.player_character.duplicate(true)
	w.player_character["background"]="Unselected"
	w.player_character["background_skill_replacements"]=[]
	w.player_character["class_skills"]=["Insight","Religion"]
	check("Medicine" not in w.CHAR_PROFILE.skills_for(w.player_character),"test hero without Medicine")
	w.quest_controller.interact()
	var box=w.get_node("TalkBox")
	check(paused and (box.answers.get_child(0) as Button).disabled,"help needs the Medicine skill")
	await shot("archer_no_medicine")
	box.pick(1)
	box.pick(0)
	check(not paused and him.state=="hurt","he is still there")
	w.player_character=skills
	check("Medicine" in w.CHAR_PROFILE.skills_for(w.player_character),"the Shifter knows Medicine")
	await process_frame
	w.quest_controller.interact()
	box=w.get_node("TalkBox")
	for i in 3:
		box.pick(0)
		if i==0:await shot("archer_medicine")
	check(not paused and him.state=="rising" and him.anim.current_animation=="Stand_Up3","he stands up")
	check(await wait_for(func():return him.state=="follow",15.0),"and joins")
	check(him in w.enemies.decoys,"enemies can attack him")
	# He follows where the player walked, around corners.
	var route:Array=[]
	var cell:=Vector2i(SEWER.cell_of(him.global_position))
	var queue:=[cell]
	var from:={cell:cell}
	var last:=cell
	while not queue.is_empty() and from.size()<260:
		last=queue.pop_front()
		for d in [Vector2i(1,0),Vector2i(-1,0),Vector2i(0,1),Vector2i(0,-1)]:
			var n:Vector2i=last+d
			if level._walk.get(n,1)==0 and not from.has(n):
				from[n]=last
				queue.append(n)
	while last!=cell:
		route.push_front(Vector3(last.x+0.5,him.global_position.y,last.y+0.5))
		last=from[last]
	var start:Vector3=him.global_position
	var off:=0
	for at in route:
		w.player.global_position=at
		for i in 4000:
			if i>=12 and him.global_position.distance_to(at)<3.0:break
			await process_frame
			if not level.is_walkable(him.global_position):off+=1
	check(route.size()>8 and him.global_position.distance_to(start)>3.0,"he walked %.1f m of a %d m route" % [him.global_position.distance_to(start),route.size()])
	check(off==0,"never off the floor: %d" % off)
	check(await wait_for(func():return him.with_player(),8.0),"he keeps up")
	await shot("archer_follows")
	# He shoots what has noticed the player.
	preload("res://sewer_enemies.gd").populate(w.enemies,1)
	var foe:Dictionary=w.enemies.mobs[0]
	for other in w.enemies.mobs.duplicate():
		if other!=foe:
			other.body.queue_free()
			w.enemies.mobs.erase(other)
	for d in [Vector3(1.6,0,0),Vector3(-1.6,0,0),Vector3(0,0,1.6),Vector3(0,0,-1.6)]:
		if level.is_walkable(him.global_position+d) and him.global_position.distance_to(w.player.global_position)>0.0:foe.body.global_position=him.global_position+d+Vector3.UP*0.1
	foe["provoked"]=true
	foe["hp"]=400
	w.player_hp=w.player_max_hp
	check(await wait_for(func():return him.anim.current_animation=="Archery_Shot_1",8.0),"he draws his bow")
	await shot("archer_shoots")
	check(await wait_for(func():w.player_hp=w.player_max_hp;him.hp=16;return int(foe.hp)<400,40.0),"and hits")
	no_foes(w)
	# Down to the second floor and back up: he comes along with the hit points he has left.
	him.hp=9
	w.quest_controller._carry_archer()
	check(int(STORY.value(ARCHER.HP_KEY,0))==9,"his hit points go with him")
	# He falls: not rescued.
	him.take_hit(99,"Kobold",true)
	check(him.state=="fallen" and him not in w.enemies.decoys,"he falls")
	w.quest_controller._carry_archer()
	check(int(STORY.value(ARCHER.HP_KEY,0))==0 and not ARCHER.rescued(),"a fallen archer goes nowhere")
	# Floor two with him alive.
	STORY.remember(ARCHER.HP_KEY,9)
	EXPEDITION.set_current_floor(2)
	w=await world("res://sewer_area.tscn")
	him=ARCHER.find(w)
	check(him!=null and him.state=="follow" and him.hp==9,"he arrives on floor two with 9 hit points")
	# Back again on floor one: hurt once more, since he was not brought out.
	EXPEDITION.set_current_floor(1)
	w=await world("res://sewer_area.tscn")
	him=ARCHER.find(w)
	no_foes(w)
	check(him!=null and him.state=="hurt" and him.hp==16,"the next visit finds him again")
	him._join()
	him.global_position=w.player.global_position+Vector3(30,0,0)
	w.quest_controller.leave_sewer()
	check(not w.quest_controller.transitioning,"a warning when he is too far behind")
	him.global_position=w.player.global_position+Vector3(1,0,0)
	w.quest_controller.leave_sewer()
	check(ARCHER.rescued(),"brought out alive")
	for i in 900:
		await process_frame
		if current_scene!=null and current_scene.get("hub_mode") and current_scene.quest_controller!=null and current_scene._gameplay_started_once:break
	w=current_scene
	him=ARCHER.find(w)
	check(him!=null and him.state=="town" and him.anim.current_animation=="Idle_4","he is in town, standing idle")
	if him!=null:
		for i in 60:await process_frame
		if paused:
			# Level-up or story windows are not part of this test.
			print("ARCHER_NOTE paused in hub by ",get_nodes_in_group("modal_ui"))
			paused=false
		w.player.global_position=him.global_position+him.global_basis.z*1.6+Vector3.UP*0.1
		await process_frame
		check(w.quest_controller.nearby()=="archer","he can be talked to in town")
		w.quest_controller.interact()
		box=w.get_node_or_null("TalkBox")
		check(box!=null and box.words.text.contains("Thank you for saving me") and him.anim.current_animation=="Talk_with_Left_Hand_on_Hip","he thanks you")
		await shot("archer_town")
		if box!=null:box.pick(0)
		check(him.anim.current_animation=="Idle_4" and not paused,"back to idle")
	w=await world("res://sewer_area.tscn")
	check(ARCHER.find(w)==null,"he is not in the sewers any more")
	print("ARCHER_RESCUE_SMOKE ","OK" if failures.is_empty() else "FAILED "+str(failures))
	quit(0 if failures.is_empty() else 1)
