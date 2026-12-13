extends SceneTree
## Idle monsters stroll around where they started, in every area that has them, and do not fall.
var failures:=0
func check(ok:bool,label:String)->void:
	print(("PASS " if ok else "FAIL ")+label)
	if not ok:failures+=1

func _init()->void:_run.call_deferred()

func _run()->void:
	root.set_disable_input(true)
	for scene:String in ["world","procedural_expedition","sewer_area","forest_area","graveyard_area","goblin_bounty_area","combat_test_arena"]:
		if not ResourceLoader.exists("res://%s.tscn" % scene):
			print("SKIP no scene ",scene)
			continue
		change_scene_to_file("res://%s.tscn" % scene)
		var w:Node3D=null
		for i in 3600:
			await process_frame
			if current_scene!=null and current_scene.get("_gameplay_started_once")==true:
				w=current_scene
				break
		check(w!=null,scene+" loads")
		if w==null:continue
		var far:={}
		var start:={}
		var fell:=0
		for i in 2400:
			await physics_frame
			w._gameplay_active=true
			w.player_hp=999
			for mob:Dictionary in w.enemies.mobs:
				if not is_instance_valid(mob.body) or mob.has("training_dummy") or not mob.has("home"):continue
				var id:int=mob.body.get_instance_id()
				if not start.has(id):start[id]=mob
				var off:Vector3=mob.body.global_position-mob.home
				if str(mob.awareness)=="unaware" and not bool(mob.provoked):far[id]=maxf(far.get(id,0.0),Vector2(off.x,off.z).length())
				if off.y<-3.0:
					fell+=1
					mob.home.y=mob.body.global_position.y
		var moved:=far.values().filter(func(d):return d>0.5).size()
		var worst:float=far.values().reduce(func(a,b):return maxf(a,b),0.0)
		if start.is_empty():
			print("NOTE ",scene," has no monsters")
			continue
		check(moved*2>=far.size(),"%s: idle monsters wander (%d of %d moved)" % [scene,moved,far.size()])
		check(worst<=w.enemies.WANDER_M+2.0,"%s: they stay in their area (%.1f m at most)" % [scene,worst])
		check(fell==0,"%s: none fall (%d)" % [scene,fell])
	print("WANDER_SMOKE ","OK" if failures==0 else "FAILED %d" % failures)
	quit(failures)