extends SceneTree
## The Forest, level 1: high and low ground, goblins, and that everything can be reached on foot.
const SHIFTER=preload("res://predefined_shifter.gd")
const EXPEDITION=preload("res://expedition_progress.gd")
var failures:Array[String]=[]
func _initialize()->void:call_deferred("run")
func check(ok:bool,why:String)->void:
	if not ok:failures.append(why);printerr("FOREST_FAIL ",why)
func run()->void:
	var hero=ConfigFile.new()
	SHIFTER.write(hero)
	hero.set_value("hero","generation","forest-test")
	hero.save("user://hero.cfg")
	EXPEDITION.set_current_floor(1,"forest")
	change_scene_to_file("res://forest_area.tscn")
	var w=null
	for i in 600:
		await process_frame
		if current_scene!=null and current_scene.scene_file_path=="res://forest_area.tscn" and current_scene.quest_controller!=null and current_scene._gameplay_started_once:
			w=current_scene
			break
	if w==null:check(false,"forest loads");quit(1);return
	var level:Node3D=w.get_node("ForestLevel")
	var q=w.quest_controller
	check(w.dungeon=="forest" and q.floor_number==1,"level one of the forest")
	# High and low ground.
	var low:=99.0;var high:=-99.0
	for z in range(-38,38,2):
		for x in range(-58,58,2):
			var h:float=level.height_at(x,z)
			low=minf(low,h);high=maxf(high,h)
	check(high>=2.8 and low<=-1.4,"ground spans low river bed to high ruins (%f to %f)" % [low,high])
	# Eight goblins, one place holding two, all standing on the ground.
	check(w.enemies.mobs.size()==8,"eight goblins, got %d" % w.enemies.mobs.size())
	var pairs:=0
	for place in level.GOBLIN_SPOTS:
		if (place as Array).size()==2:pairs+=1
	check(pairs==1,"exactly one place holds two goblins")
	for mob in w.enemies.mobs:
		var at:Vector3=(mob.body as Node3D).global_position
		check(absf(at.y-level.height_at(at.x,at.z))<1.0,"goblin stands on the ground at %s" % at)
		check(at.distance_to(w.player.global_position)>18.0,"goblin starts well away from the entrance")
	check(level.height_at(w.player.global_position.x,w.player.global_position.z)>-0.5,"player starts on dry ground")
	# The cave leads on, the tent leads home.
	w.player.global_position=q._descend_point()
	check(q.nearby()=="sewer_descend","the cave offers the way deeper")
	w.player.global_position=q._way_out_point()
	check(q.nearby()=="sewer_exit","the tent leads back to the hub")
	# Everything is reachable on foot from the entrance: flood the height map
	# (stairs are gentle, cliffs are not) and cross the three bridges.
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
	var targets:Array=[["cave",level.CAVE],["tent",level.WAY_OUT]]
	for place in level.GOBLIN_SPOTS:
		for g in place:targets.append(["goblin",g])
	for t in targets:
		var p:Vector3=level.spot(t[1][0],t[1][1])
		var ci:=Vector2i(int((p.x-level._x0)/level.CELL),int((p.z-level._z0)/level.CELL))
		check(seen[ci.y*nx+ci.x]==1,"%s at %s is reachable on foot" % [t[0],t[1]])
	print("FOREST_RESULT failures=",failures.size())
	quit(1 if failures.size()>0 else 0)
