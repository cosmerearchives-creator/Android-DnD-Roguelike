extends SceneTree
## Strict scene-level arena test. Run ONLY with isolated APPDATA/LOCALAPPDATA.
const ARMOR=preload("res://placeholder_leather_armor.gd")
const AP=preload("res://character_appearance.gd")
func _initialize()->void:call_deferred("_run")
func _run()->void:
 var marker:Dictionary={
  "combat_status.cfg":"forest-combat-preservation-test",
  "world_clock.cfg":"forest-clock-preservation-test",
  "rest_status.cfg":"forest-rest-preservation-test",
  "quest_progress.cfg":"forest-quest-preservation-test"
 }
 for key in marker:
  var file:=FileAccess.open("user://"+key,FileAccess.WRITE)
  assert(file!=null)
  file.store_string(marker[key])
  file.close()
 var scene:PackedScene=load("res://combat_test_arena.tscn") as PackedScene
 assert(scene!=null,"Missing combat arena scene")
 var arena:Node3D=scene.instantiate()
 root.add_child(arena)
 await process_frame
 assert(arena.combat_arena_mode)
 assert(arena.terrain_layer==null and arena.ground_cover_layer==null)
 assert(arena.terrain_chunk_mesh==null and arena.scenery_jobs.is_empty())
 assert(arena.chunk_jobs.is_empty() and arena.scenery_root==null)
 assert(arena.get_node_or_null("ArenaGroundOnly")==null)
 var floor:MeshInstance3D=arena.find_child("ArenaGroundOnly",true,false) as MeshInstance3D
 assert(floor!=null and floor.mesh is PlaneMesh)
 var material:StandardMaterial3D=floor.mesh.material as StandardMaterial3D
 assert(material!=null and material.albedo_texture!=null)
 assert(material.albedo_texture.get_width()==64)
 var wall_count:int=0
 for child in arena.get_children():
  if child is StaticBody3D and child.name.begins_with("ArenaBoundary"):wall_count+=1
 assert(wall_count==4)
 assert(not arena._sun.shadow_enabled)
 assert(arena.enemies.arena_mode)
 assert(arena.enemies.starting_scenes.is_empty() or arena.enemies.starting_scenes.size()==2)
 assert(arena.player!=null)
 var character:Node3D=arena.player.get_node("CharacterVisual") as Node3D
 assert(character!=null)
 var skeleton:Skeleton3D=AP._skeleton(character)
 assert(skeleton!=null and skeleton.get_bone_count()==28)
 # Check actual on-demand armor display and exact original bone map.
 var before:Array=[]
 for i in skeleton.get_bone_count():
  before.append([skeleton.get_bone_name(i),skeleton.get_bone_parent(i)])
 arena._on_equipment_changed("Body","leather_armor")
 var armor_parts:int=0
 for child in skeleton.get_children():
  if child is BoneAttachment3D and child.name.begins_with(ARMOR.ROOT_NAME):
   armor_parts+=1
 assert(armor_parts==7)
 var preview_button:Button=arena.find_child("ArenaLeatherPreview",true,false) as Button
 assert(preview_button!=null and preview_button.tooltip_text.contains("without changing AC"))
 var prior_ac:int=arena._current_player_ac()
 var original_inventory:String=FileAccess.get_file_as_string("user://inventory_v1.json")
 preview_button.pressed.emit()
 assert(arena.arena_leather_preview)
 assert(arena._current_player_ac()==prior_ac)
 preview_button.pressed.emit()
 assert(not arena.arena_leather_preview)
 assert(FileAccess.get_file_as_string("user://inventory_v1.json")==original_inventory)
 for i in skeleton.get_bone_count():
  assert(before[i][0]==skeleton.get_bone_name(i) and before[i][1]==skeleton.get_bone_parent(i))
 for i in 420:
  await physics_frame
  if arena._gameplay_active and arena.enemies.mobs.size()>=2:break
 print("ARENA_ENEMY_STATE count=",arena.enemies.mobs.size()," startup=",arena.enemies.initial_remaining," ready=",arena._gameplay_active)
 assert(arena._gameplay_active,"Arena did not finish startup")
 assert(arena.enemies.mobs.size()>=2 and arena.enemies.mobs.size()<=3)
 assert(arena.enemies.initial_remaining==0)
 var armor_enemies:int=0
 for mob in arena.enemies.mobs:
  var visual:Node3D=mob.body.get_node("CharacterVisual") as Node3D
  var rig:Skeleton3D=AP._skeleton(visual)
  assert(rig!=null and rig.get_bone_count() in [66,82])
  for child in rig.get_children():
   if child is BoneAttachment3D and child.name.begins_with(ARMOR.ROOT_NAME):armor_enemies+=1
 assert(armor_enemies>=7,"Arena humanoid lacks armor sample")
 arena._save_combat_status()
 arena._persist_world_clock()
 arena._persist_rest_state()
 for key in marker:assert(FileAccess.get_file_as_string("user://"+key)==marker[key],"Arena overwrote "+key)
 arena.queue_free()
 await process_frame
 print("MOBILE_COMBAT_ARENA_V271_OK")
 quit(0)
