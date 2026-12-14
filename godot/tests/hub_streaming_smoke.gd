extends SceneTree
## On a phone the town loads and drops heroes as you walk about. No single frame may stall for it.
var failures:=0
func _initialize()->void:call_deferred("_run")
func check(ok:bool,label:String)->void:
	print(("PASS " if ok else "STREAM_FAIL ")+label)
	if not ok:failures+=1
func _run()->void:
	root.set_disable_input(true)
	OS.set_environment("FOH_TEST_MOBILE_HUB_STREAMING","1")
	change_scene_to_file("res://world_hub.tscn")
	var w:Node3D=null
	for i in 3600:
		await process_frame
		if current_scene!=null and current_scene.get("_gameplay_started_once")==true:
			w=current_scene
			break
	var party:Node=w.find_children("*","Node",true,false).filter(func(n):return n.get_script()!=null and str(n.get_script().resource_path).ends_with("hub_party_controller.gd"))[0]
	for i in 600:
		await process_frame
		w._gameplay_active=true
	var start:Vector3=w.player.global_position
	var away:=Vector3(400,0,400)
	for row in party.ROSTER.ENTRIES:
		var id:String=str(row.id)
		if id==party.active_id:continue
		for trip in 2:
			paused=false
			w.player.global_position=away
			for i in 900:
				await process_frame
				paused=false
				w.player.global_position=away
				if not party.companions.has(id):break
			var spot:Vector3=party.LAYOUT.hero(id).origin+Vector3(1.5,0.5,1.5)
			var began:=Time.get_ticks_msec()
			var last:=began
			var worst:=0
			while not party.companions.has(id) and Time.get_ticks_msec()-began<15000:
				paused=false
				w.player.global_position=spot
				await process_frame
				var now:=Time.get_ticks_msec()
				worst=maxi(worst,now-last)
				last=now
			check(party.companions.has(id) and worst<500,"%s appears on visit %d (%d ms)" % [id,trip+1,Time.get_ticks_msec()-began])
			print("DBG %s visit %d worst frame %d ms" % [id,trip+1,worst])
	print("STREAM_SMOKE ","OK" if failures==0 else "FAILED %d" % failures)
	quit(failures)
