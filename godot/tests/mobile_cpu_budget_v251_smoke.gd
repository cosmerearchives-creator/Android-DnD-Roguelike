extends SceneTree
const TERRAIN=preload("res://terrain_layer.gd")
const SPAWNER=preload("res://enemy_spawner.gd")
func _initialize()->void:call_deferred("_run")
func fail(s:String)->void:
 printerr("MOBILE_CPU_BUDGET_V251_FAILED: "+s)
 quit(1)
func _run()->void:
 var root_node:=Node3D.new()
 root.add_child(root_node)
 # The forest now streams six atlas-backed ground materials, not forty
 # imported vegetation variants. Preserve the existing AI budget checks below.
 var terrain:=TERRAIN.new()
 root_node.add_child(terrain)
 if terrain.terrain_counts.size()!=6 or terrain.material.get_shader_parameter("ground_atlas")==null:
  fail("Six connected terrain surfaces missing");return
 var world:Node3D=(load("res://world.tscn") as PackedScene).instantiate()
 root_node.add_child(world)
 if world.ground_cover_layer!=null or world.terrain_chunk_mesh==null:
  fail("Deprecated ground-cover instanced during mobile world startup");return
 var mesh:MultiMesh=world.terrain_chunk_mesh.multimesh
 if mesh==null or mesh.instance_count!=81 or mesh.mesh==null:
  fail("Mobile terrain exceeded bounded streamed ground buffer");return
 world.queue_free()
 await process_frame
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
 print("MOBILE_CPU_BUDGET_V251_OK ground_types=6 ground_buffer=81 legacy_cover=0 distant_ai_interval=",SPAWNER.MOBILE_DISTANT_AI_INTERVAL)
 quit(0)
