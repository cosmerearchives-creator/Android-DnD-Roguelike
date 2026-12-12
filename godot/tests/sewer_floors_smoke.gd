extends SceneTree
## Old Sewers floors 1 and 2, the drain between them (one hour passes), and the
## bounty board's posting list. Run with APPDATA isolated.
const SHIFTER=preload("res://predefined_shifter.gd")
const EXPEDITION=preload("res://expedition_progress.gd")
const SEWER=preload("res://sewer_level.gd")
var failures:Array[String]=[]
func _initialize()->void:call_deferred("run")
func check(ok:bool,why:String)->void:
	if not ok:failures.append(why);printerr("SEWER_FLOORS_FAIL ",why)
func wait_world(path:String)->Node3D:
	for i in 400:
		await process_frame
		var w=current_scene
		if w!=null and w.scene_file_path==path and w.quest_controller!=null and w._gameplay_started_once:return w
	check(false,"scene ready "+path)
	return null
func press_e(w:Node3D)->void:
	var key=InputEventKey.new()
	key.keycode=KEY_E
	key.pressed=true
	w._unhandled_key(key)
## Every dry cell of floor two can be reached from the entrance.
func floor_two_connected()->bool:
	var rows:PackedStringArray=SEWER.FLOOR2.ROWS
	var start:=Vector2i(SEWER.cell_of(SEWER.spot(SEWER.FLOOR2.ENTRANCE.x,SEWER.FLOOR2.ENTRANCE.y)))
	var goal:=Vector2i(SEWER.cell_of(SEWER.spot(SEWER.FLOOR2.DESCEND.x,SEWER.FLOOR2.DESCEND.y)))
	var open:={}
	for j in rows.size():
		for i in rows[j].length():
			if rows[j][i]!='.':open[Vector2i(SEWER.FLOOR2.X0+i,SEWER.FLOOR2.Z0+j)]=true
	var seen:={start:true}
	var queue:Array[Vector2i]=[start]
	while not queue.is_empty():
		var p:Vector2i=queue.pop_back()
		for d in [Vector2i(1,0),Vector2i(-1,0),Vector2i(0,1),Vector2i(0,-1)]:
			var n:Vector2i=p+d
			if open.has(n) and not seen.has(n):
				seen[n]=true
				queue.append(n)
	print("SEWER_FLOORS_TWO cells=",open.size()," reached=",seen.size())
	return seen.has(goal) and seen.size()==open.size()
func run()->void:
	var hero=ConfigFile.new()
	SHIFTER.write(hero)
	hero.set_value("hero","generation","sewer-floors-test")
	hero.save("user://hero.cfg")
	check(floor_two_connected(),"floor two is one connected area from the entrance to the drain")
	check(EXPEDITION.has_floor("sewer",2) and not EXPEDITION.has_floor("sewer",3),"two floors exist so far")
	EXPEDITION.set_current_floor(1)
	change_scene_to_file("res://sewer_area.tscn")
	var one=await wait_world("res://sewer_area.tscn")
	if one==null:quit(1);return
	var q=one.quest_controller
	check(q.floor_number==1,"floor one is entered first")
	check(one.enemies.mobs.size()==29,"floor one holds twice the kobolds (28) and the hobgoblin, got %d" % one.enemies.mobs.size())
	var level_one:Node3D=one.get_node("SewerLevel")
	for mob in one.enemies.mobs:
		check(level_one.is_walkable((mob.body as Node3D).global_position),"%s stands on floor at %s" % [(mob.body as Node3D).name,(mob.body as Node3D).global_position])
	check(level_one.is_walkable(one.player.global_position),"player starts on floor one's stone")
	one.player.global_position=SEWER.descend_at(1)
	check(q.nearby()=="sewer_descend","floor one's drain offers the descent")
	press_e(one)
	check(q.menu_open() and paused and not q.descend_button.disabled,"descent prompt opens and floor two is available")
	var clock_before:float=one.world_clock.elapsed
	q.descend()
	var two=null
	for i in 400:
		await process_frame
		if current_scene!=null and current_scene!=one and current_scene.scene_file_path=="res://sewer_area.tscn" and current_scene.quest_controller!=null and current_scene._gameplay_started_once:
			two=current_scene
			break
	if two==null:check(false,"floor two loads");quit(1);return
	check(not paused,"descending leaves the game unpaused")
	var q2=two.quest_controller
	check(q2.floor_number==2,"now on floor two")
	check(two.world_clock.elapsed>=clock_before+3600.0-1.0,"descending took an hour (%f -> %f)" % [clock_before,two.world_clock.elapsed])
	var hobgoblins:=0
	var kobolds:=0
	for mob in two.enemies.mobs:
		if mob.kind=="Hobgoblin":hobgoblins+=1
		else:kobolds+=1
	check(hobgoblins>=2 and hobgoblins<=3 and kobolds>=20,"floor two is filled with kobold groups and hobgoblin groups (%d hobgoblins, %d kobolds)" % [hobgoblins,kobolds])
	var level_two:Node3D=two.get_node("SewerLevel")
	check(level_two.is_walkable(two.player.global_position),"player starts on floor two's stone")
	check(two.player.global_position.distance_to(SEWER.entrance_at(2))<2.0,"player arrives at floor two's entrance")
	for mob in two.enemies.mobs:
		var at:Vector3=(mob.body as Node3D).global_position
		check(level_two.is_walkable(at),"%s stands on floor at %s" % [mob.kind,at])
		check(Vector2(at.x-SEWER.entrance_at(2).x,at.z-SEWER.entrance_at(2).z).length()>=20.0,"nobody starts at the entrance")
	two.player.global_position=SEWER.descend_at(2)
	press_e(two)
	check(q2.menu_open() and q2.descend_button.disabled,"nothing is below floor two yet")
	q2.close_descend()
	check(not paused and not q2.menu_open(),"closing the prompt resumes play")
	two.player.global_position=SEWER.way_out_at(2)
	check(q2.nearby()=="sewer_exit","floor two's gate still leads home")
	# Starting a new run from the hub returns to floor one.
	EXPEDITION.set_current_floor(1)
	check(EXPEDITION.current_floor()==1 and EXPEDITION.deepest("sewer")==2,"a new run starts on floor one but the deepest floor is remembered")
	change_scene_to_file("res://world_hub.tscn")
	var hub=await wait_world("res://world_hub.tscn")
	if hub==null:quit(1);return
	var hq=hub.quest_controller
	hub.player.global_position=hub.hub_scenery.get_node("BountyBoardCartographersShrine").to_global(Vector3(0,0,1.45))
	press_e(hub)
	check(hq.menu_open() and paused,"E opens the board")
	check(hq.posting_buttons.size()==3 and hq.posting_pages[0].visible and not hq.posting_pages[1].visible,"board opens on the first posting")
	hq.posting_buttons[1].button_pressed=true
	hq.posting_buttons[1].pressed.emit()
	check(not hq.posting_pages[0].visible and hq.posting_pages[1].visible,"picking the sewers shows its page")
	check(hq.sewer_depth.text.contains("2"),"the sewer page shows the deepest floor, said: "+hq.sewer_depth.text)
	var sewer_button=hq.panel.find_child("BoardOldSewers",true,false) as Button
	check(sewer_button!=null,"sewer button exists")
	if sewer_button:sewer_button.pressed.emit()
	check(hq.portal_destination=="sewer" and not hq.menu_open(),"choosing the sewers lights the portal")
	print("SEWER_FLOORS_RESULT failures=",failures.size())
	quit(1 if failures.size()>0 else 0)
