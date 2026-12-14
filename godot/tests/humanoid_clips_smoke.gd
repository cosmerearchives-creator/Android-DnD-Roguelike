extends SceneTree
## Every humanoid creature must visibly move when it idles, walks and attacks. Bones are watched,
## so a clip that exists but moves nothing still fails.
const GOBLINS:=preload("res://bounty_goblin_actor.gd")
const SKIP:=["Fire Beetle","Training Dummy"]
var failures:=0
var seen:={}

func check(ok:bool,label:String)->void:
	print(("PASS " if ok else "CLIP_FAIL ")+label)
	if not ok:failures+=1

func _initialize()->void:call_deferred("_run")

func _rig(mob:Dictionary)->Skeleton3D:
	return mob.body.find_child("Skeleton3D",true,false) as Skeleton3D

func _pose(rig:Skeleton3D)->Array:
	var out:=[]
	for i in rig.get_bone_count():out.append(rig.get_bone_pose_rotation(i))
	return out

## Largest turn any bone makes over about a second, in degrees.
func _movement(w:Node3D,mob:Dictionary,state:String)->float:
	mob.last_anim_state=""
	w.enemies._set_anim(mob,state)
	await create_timer(0.25).timeout
	var rig:=_rig(mob)
	var first:=_pose(rig)
	var most:=0.0
	for step in 8:
		await create_timer(0.11).timeout
		var now:=_pose(rig)
		for i in now.size():most=maxf(most,rad_to_deg((first[i] as Quaternion).angle_to(now[i])))
	return most

func _audit(w:Node3D,area:String)->void:
	w.enemies.set_physics_process(false)
	for mob:Dictionary in w.enemies.mobs:
		var kind:String=str(mob.kind)
		if mob.has("variant_name"):kind=str(mob.variant_name)
		if kind in SKIP or seen.has(kind) or not is_instance_valid(mob.body) or _rig(mob)==null:continue
		seen[kind]=area
		mob.body.visible=true
		mob["mobile_anim_sleeping"]=false
		for state in ["idle","walk","attack"]:
			var turned:float=await _movement(w,mob,state)
			check(turned>(0.4 if state=="idle" else 8.0),"%s (%s) %s moves: %.1f degrees" % [kind,area,state,turned])

## The goblins of the Wilds camp are allies rather than enemies, so they are checked apart.
func _camp_grunt()->void:
	var ally:Node3D=preload("res://goblin_ally.gd").new()
	current_scene.add_child(ally)
	ally.global_position=current_scene.player.global_position+Vector3(3,0,3)
	ally.setup(current_scene)
	ally.set_physics_process(false)
	ally.set_process(false)
	var rig:=ally.find_child("Skeleton3D",true,false) as Skeleton3D
	for state:String in ["Idle",ally.ATTACK,"Walking"]:
		ally.anim.play(state)
		await create_timer(0.25).timeout
		var first:=_pose(rig)
		var most:=0.0
		for step in 8:
			await create_timer(0.11).timeout
			var now:=_pose(rig)
			for i in now.size():most=maxf(most,rad_to_deg((first[i] as Quaternion).angle_to(now[i])))
		check(most>(0.4 if state=="Idle" else 8.0),"camp goblin %s moves: %.1f degrees" % [state,most])

## As on a phone, where distant creatures stop animating: a walking kobold must not slide.
func _phone_walking()->void:
	OS.set_environment("FOH_TEST_MOBILE_STARTUP","1")
	change_scene_to_file("res://sewer_area.tscn")
	var w:Node3D=null
	for i in 3600:
		await process_frame
		if current_scene!=null and current_scene.scene_file_path.ends_with("sewer_area.tscn") and current_scene.get("_gameplay_started_once")==true:
			w=current_scene
			break
	if w==null:check(false,"phone sewer loads");return
	var last:={}
	var walked:=0
	var stepped:=0
	for i in 1500:
		await physics_frame
		w._gameplay_active=true
		w.player_hp=999
		if i%12!=0:continue
		for mob:Dictionary in w.enemies.mobs:
			if str(mob.kind)!="Kobold" or not is_instance_valid(mob.body):continue
			var id:int=mob.body.get_instance_id()
			var pose:=_pose(_rig(mob))
			var away:float=w.enemies.flat_distance(mob.body.global_position,w.player.global_position)
			var speed:float=Vector2(mob.body.velocity.x,mob.body.velocity.z).length()
			if last.has(id) and last[id].moving and speed>0.3 and away>18.0 and away<44.0:
				walked+=1
				for b in pose.size():
					if rad_to_deg((pose[b] as Quaternion).angle_to(last[id].pose[b]))>3.0:
						stepped+=1
						break
			last[id]={"pose":pose,"moving":speed>0.3}
	OS.set_environment("FOH_TEST_MOBILE_STARTUP","")
	check(walked>10 and stepped>=walked*9/10,"distant kobolds step as they walk on a phone (%d of %d)" % [stepped,walked])

func _run()->void:
	root.set_disable_input(true)
	for scene:String in ["sewer_area","forest_area","graveyard_area","world","procedural_expedition"]:
		change_scene_to_file("res://%s.tscn" % scene)
		var w:Node3D=null
		for i in 3600:
			await process_frame
			if current_scene!=null and current_scene.scene_file_path.ends_with(scene+".tscn") and current_scene.get("_gameplay_started_once")==true:
				w=current_scene
				break
		check(w!=null,scene+" loads")
		if w==null:continue
		for i in 600:
			await process_frame
			w._gameplay_active=true
		if scene=="world":
			for variant in 2:GOBLINS.spawn(w.enemies,variant,w.player.global_position+Vector3(4+variant*2,0,4),variant)
		w._gameplay_active=true
		await _audit(w,scene)
	await _camp_grunt()
	await _phone_walking()
	print("KINDS ",seen.keys())
	print("CLIP_SMOKE ","OK" if failures==0 else "FAILED %d" % failures)
	quit(failures)
