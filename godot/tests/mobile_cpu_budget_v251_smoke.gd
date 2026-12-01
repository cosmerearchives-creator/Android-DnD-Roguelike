extends SceneTree
const COVER=preload("res://ground_cover_layer.gd")
const TERRAIN=preload("res://terrain_layer.gd")
const SPAWNER=preload("res://enemy_spawner.gd")
func _initialize()->void:call_deferred("_run")
func fail(s:String)->void:
 printerr("MOBILE_CPU_BUDGET_V251_FAILED: "+s)
 quit(1)
func _run()->void:
 var root_node:=Node3D.new()
 root.add_child(root_node)
 root_node.add_child(TERRAIN.new())
 var cover:=COVER.new()
 root_node.add_child(cover)
 cover.set_density(0.38)
 cover.set_mobile_streaming(true)
 for i in 200:
  if cover.is_finished():break
  await process_frame
 if not cover.is_finished() or cover.chunk_sources.size()!=40:
  fail("The unchanged 40 ground cover source variants must be available");return
 var first_chunks:int=cover.chunk_batches.size()
 var first_batches:int=cover.batches.size()
 if first_chunks>1 or first_chunks<1 or first_batches<=0:
  fail("Mobile still allocated more than one cover chunk");return
 var before:MultiMesh=(cover.batches.values()[0] as MultiMeshInstance3D).multimesh
 cover.set_stream_center(Vector3(2,0,2))
 if cover.chunk_batches.size()!=first_chunks or (cover.batches.values()[0] as MultiMeshInstance3D).multimesh!=before:
  fail("Same-chunk position rebuilt GPU MultiMesh buffers");return
 cover.set_stream_center(Vector3(100,0,0))
 if cover.batches.size()!=0:
  fail("Distant cover batches were not freed");return
 cover.set_stream_center(Vector3.ZERO)
 if cover.chunk_batches.size()!=first_chunks or cover.batches.size()!=first_batches:
  fail("Original cover was not restored when returning");return
 var hero:=CharacterBody3D.new()
 root_node.add_child(hero)
 var enemy:=SPAWNER.new()
 root_node.add_child(enemy)
 enemy.set_physics_process(false)
 enemy.player=hero
 enemy.initial_population=true
 enemy.initial_remaining=0
 var far_body:=CharacterBody3D.new()
 enemy.add_child(far_body)
 far_body.position=Vector3(25,0,0)
 far_body.add_child(CollisionShape3D.new())
 var nearby_body:=CharacterBody3D.new()
 enemy.add_child(nearby_body)
 nearby_body.position=Vector3(2,0,0)
 nearby_body.add_child(CollisionShape3D.new())
 # Populate only the data required for movement and animation calculations;
 # exact real creature stats still come from the 2014 monster table.
 var stats:Dictionary=preload("res://creature_combat_stats.gd").get_monster("Twig Blight")
 var template:Dictionary={"kind":"Twig Blight","animator":null,"layered":null,"stats":stats,"hp":4,"max_hp":4,"provoked":false,
   "attack_cooldown":1.0,"attack_anim":0.0,"mobile_anim_sleeping":true,"last_anim_state":"","direction":Vector3.ZERO,
   "timer":8.0,"speed":0.0,"visual_rest_position":Vector3.ZERO}
 var far:Dictionary=template.duplicate()
 far["body"]=far_body
 var near:Dictionary=template.duplicate()
 near["body"]=nearby_body
 near["mobile_anim_sleeping"]=false
 enemy.mobs=[far,near]
 for i in 3:
  enemy._physics_process(0.016)
 if absf(float(enemy.mobs[0].attack_cooldown)-1.0)>0.0001:
  fail("Distant AI ran on an unbudgeted frame");return
 if float(enemy.mobs[1].attack_cooldown)>=0.99:
  fail("Nearby enemy combat was throttled");return
 enemy._physics_process(0.016)
 if absf(float(enemy.mobs[0].attack_cooldown)-(1.0-0.064))>0.005:
  fail("Distant enemy time delta was not accumulated accurately");return
 if absf(float(enemy.mobs[1].attack_cooldown)-(1.0-0.064))>0.005:
  fail("Nearby enemy timing diverged");return
 print("MOBILE_CPU_BUDGET_V251_OK cover_sources=40 active_chunks=",first_chunks," batches=",first_batches," distant_ai_interval=",SPAWNER.MOBILE_DISTANT_AI_INTERVAL)
 quit(0)
