extends SceneTree
## The Graveyard, level 1: terrain, five random Skeleton Archers that shoot, and that everything can be reached on foot.
const SHIFTER=preload("res://predefined_shifter.gd")
const EXPEDITION=preload("res://expedition_progress.gd")
var failures:Array[String]=[]
func _initialize()->void:call_deferred("run")
func check(ok:bool,why:String)->void:
	if not ok:failures.append(why);printerr("GRAVEYARD_FAIL ",why)
func run()->void:
	var hero=ConfigFile.new()
	SHIFTER.write(hero)
	hero.set_value("hero","generation","graveyard-test")
	hero.save("user://hero.cfg")
	EXPEDITION.set_current_floor(1,"graveyard")
	change_scene_to_file("res://graveyard_area.tscn")
	var w=null
	for i in 600:
		await process_frame
		if current_scene!=null and current_scene.scene_file_path=="res://graveyard_area.tscn" and current_scene.quest_controller!=null and current_scene._gameplay_started_once:
			w=current_scene
			break
	if w==null:check(false,"graveyard loads");quit(1);return
	var level:Node3D=w.get_node("GraveyardLevel")
	var q=w.quest_controller
	check(w.dungeon=="graveyard" and q.floor_number==1,"level one of the graveyard")
	var low:=99.0;var high:=-99.0
	for z in range(-38,38,2):
		for x in range(-58,58,2):
			var h:float=level.height_at(x,z)
			low=minf(low,h);high=maxf(high,h)
	check(high>=1.3 and low<=-1.0,"ground spans the stream bed to the raised terraces (%f to %f)" % [low,high])
	# Five skeleton archers, undead, standing on the ground and away from the gate.
	check(w.enemies.mobs.size()==5,"five skeleton archers, got %d" % w.enemies.mobs.size())
	for mob in w.enemies.mobs:
		var at:Vector3=(mob.body as Node3D).global_position
		check(str(mob.kind)=="Skeleton Archer" and str(mob.stats.creature_type)=="undead","a skeleton archer is undead")
		check(absf(at.y-level.height_at(at.x,at.z))<1.0,"archer stands on the ground at %s" % at)
		check(at.distance_to(w.player.global_position)>18.0,"archer starts well away from the gate")
	# The positions change from one visit to the next.
	var rng_a:=RandomNumberGenerator.new();rng_a.seed=1
	var rng_b:=RandomNumberGenerator.new();rng_b.seed=2
	check(str(level.random_archer_spots(rng_a,5))!=str(level.random_archer_spots(rng_b,5)),"archer spots are random")
	check(level.height_at(w.player.global_position.x,w.player.global_position.z)>-0.5,"player starts on dry ground")
	w.player.global_position=q._descend_point()
	check(q.nearby()=="sewer_descend","the cave offers the way deeper")
	w.player.global_position=q._way_out_point()
	check(q.nearby()=="sewer_exit","the gate leads back to the hub")
	# An archer in range looses an arrow instead of closing in.
	var archer:Dictionary=w.enemies.mobs[0]
	(archer.body as Node3D).global_position=w.player.global_position+Vector3(10.0,0.0,0.0)
	archer["attack_cooldown"]=0.0
	archer["actions"]=w.enemies.ACTIONS.initial()
	w.enemies._enemy_attack(archer)
	check(w.enemies.pending_throws.size()==1 and str(archer.sewer_clips.throw)=="Shoot","an archer in range shoots an arrow")
	# Everything is reachable on foot from the entrance: flood the height map
	# (stairs are gentle, cliffs are not) and cross the bridges.
	var nx:int=level._nx
	var nz:int=level._nz
	var seen:=PackedByteArray()
	seen.resize(nx*nz)
	var start:Vector3=q._entrance_point()
	var si:=Vector2i(int((start.x-level._x0)/level.CELL),int((start.z-level._z0)/level.CELL))
	var queue:Array[Vector2i]=[si]
	seen[si.y*nx+si.x]=1
	var links:Array=[]
	for bridge in level.BRIDGES:
		var a:Vector3=level.spot(bridge[0],bridge[1])
		var b:Vector3=level.spot(bridge[3],bridge[4])
		links.append([Vector2i(int((a.x-level._x0)/level.CELL),int((a.z-level._z0)/level.CELL)),Vector2i(int((b.x-level._x0)/level.CELL),int((b.z-level._z0)/level.CELL))])
	var head:=0
	while head<queue.size():
		var cell:Vector2i=queue[head]
		head+=1
		var here:float=level._heights[cell.y*nx+cell.x]
		var next:Array[Vector2i]=[]
		for d in [Vector2i(1,0),Vector2i(-1,0),Vector2i(0,1),Vector2i(0,-1)]:
			var n:Vector2i=cell+d
			if n.x<0 or n.y<0 or n.x>=nx or n.y>=nz:continue
			# A step steeper than about 40 degrees is a wall.
			if absf(level._heights[n.y*nx+n.x]-here)/level.CELL>0.85:continue
			if level._heights[n.y*nx+n.x]<-0.6:continue # in the water
			next.append(n)
		for link in links:
			for end in 2:
				if cell.distance_to(Vector2(link[end]))<=4.0:next.append(link[1-end])
		for n in next:
			if seen[n.y*nx+n.x]==0:
				seen[n.y*nx+n.x]=1
				queue.append(n)
	var targets:Array=[["cave",level.CAVE],["gate",level.WAY_OUT],["chapel steps",[240,380]],["mausoleum steps",[1105,236]],["dome steps",[1340,540]],["statue",level.STATUE]]
	for spot in w.enemies.mobs:
		var at:Vector3=(spot.body as Node3D).global_position
		targets.append(["archer",[at.x*level.PPM+level.CENTRE.x,at.z*level.PPM+level.CENTRE.y]])
	for t in targets:
		var p:Vector3=level.spot(t[1][0],t[1][1])
		var ci:=Vector2i(int((p.x-level._x0)/level.CELL),int((p.z-level._z0)/level.CELL))
		check(seen[ci.y*nx+ci.x]==1,"%s at %s is reachable on foot" % [t[0],t[1]])
	print("GRAVEYARD_RESULT failures=",failures.size())
	quit(1 if failures.size()>0 else 0)
