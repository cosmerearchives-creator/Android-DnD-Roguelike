extends SceneTree
## Ogres: their animations exist, the Wilds encounter is placed outside notice range, and the
## boulder thrower hurls a boulder at the player from range.
var failures:=0
func check(ok:bool,label:String)->void:
	print(("PASS " if ok else "FAIL ")+label)
	if not ok:failures+=1

func _init()->void:_run.call_deferred()

func _run()->void:
	var COMBAT:=preload("res://creature_combat_stats.gd")
	var AXE:=COMBAT.get_monster("Axe Ogre")
	var ROCK:=COMBAT.get_monster("Boulder Ogre")
	check(int(AXE.hp)==59 and int(AXE.ac)==11 and int(AXE.xp)==450,"ogre stats follow the Monster Manual")
	check(bool(ROCK.thrown_attack) and int(ROCK.thrown_range_ft)==60,"boulder ogre throws at 60/240 ft")
	for kind in ["Axe Ogre","Boulder Ogre"]:
		var packed:=load("res://assets/ogres/%s_playable.scn"%("axe_ogre" if kind=="Axe Ogre" else "boulder_ogre")) as PackedScene
		check(packed!=null,kind+" scene loads")
		if packed==null:continue
		var model:=packed.instantiate()
		var anim:=model.find_child("AnimationPlayer",true,false) as AnimationPlayer
		var needed:Array=["Idle","Walk","Run","Attack"]+(["Throw"] if kind=="Boulder Ogre" else [])
		for clip in needed:check(anim!=null and anim.has_animation(clip),kind+" has "+clip)
		model.free()
	var world:Node=load("res://world.tscn").instantiate()
	root.add_child(world)
	await create_timer(1.0).timeout
	var enemies:Node3D=world.get("enemies")
	var player:Node3D=world.get("player")
	check(enemies!=null and player!=null,"world has enemies and a player")
	if enemies==null or player==null:quit(failures);return
	var SPAWNER:=preload("res://sewer_enemies.gd")
	check(SPAWNER.spawn_wilds_ogres(enemies)==2,"both ogres spawn")
	for mob in enemies.mobs:
		if mob.kind in ["Axe Ogre","Boulder Ogre"]:
			var away:float=enemies.flat_distance((mob.body as Node3D).global_position,Vector3(0,0,9.5))
			check(away>float(mob.stats.notice_m) and away<60.0,"%s stands in view but outside notice range (%.0f m vs %.0f)"%[mob.kind,away,float(mob.stats.notice_m)])
	# The thrower hurls a boulder from a distance and the result reaches the player.
	var hits:Array=[]
	enemies.on_player_hit=func(kind:String,hit:bool,damage:int,label:String,_at:Vector3)->void:hits.append([kind,hit,damage,label])
	var thrower:Dictionary={}
	for mob in enemies.mobs:
		if mob.kind=="Boulder Ogre":thrower=mob
	var home:Vector3=(thrower.body as Node3D).global_position
	# Stand 14 m away on whichever side the test map leaves open.
	for step in 12:
		player.global_position=home+Vector3(0,0,14.0).rotated(Vector3.UP,TAU*float(step)/12.0)
		var q:=PhysicsRayQueryParameters3D.create((thrower.body as Node3D).global_position+Vector3.UP*1.2,player.global_position+Vector3.UP*1.2)
		q.collision_mask&=~4
		q.exclude=[thrower.body.get_rid(),player.get_rid()]
		var hit:Dictionary=root.get_world_3d().direct_space_state.intersect_ray(q)
		print("DEBUG step ",step," hit=",hit.get("collider",null)," at ",hit.get("position",null))
		if hit.is_empty():break
	for i in 600:
		await physics_frame
		if hits.size()>0:break
	check(hits.size()>0 and hits[0][0]=="Boulder Ogre" and hits[0][3]=="Boulder","the boulder ogre throws a boulder at range")
	if hits.size()>0 and hits[0][1]:check(int(hits[0][2])>=6 and int(hits[0][2])<=24,"a boulder hit does 2d10+4 (6 to 24)")
	check(enemies.flat_distance((thrower.body as Node3D).global_position,home)<1.5,"it holds its ground while throwing")
	print("failures=",failures)
	quit(failures)
