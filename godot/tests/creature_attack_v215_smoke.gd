extends SceneTree
const SHARED=preload("res://humanoid_shared_animations.gd")
const GOBLINS=preload("res://goblin_variants.gd")
const COMBAT=preload("res://creature_combat_stats.gd")
const SPAWNER=preload("res://enemy_spawner.gd")
func _initialize() -> void:call_deferred("_run")
func _run() -> void:
 var enemy=SPAWNER.new()
 root.add_child(enemy)
 for item in [
  {"kind":"Goblin Warrior","asset":str(GOBLINS.ENTRIES[0].asset),"clip":"Axe_Spin_Attack"},
  {"kind":"Twig Blight","asset":"res://assets/twig_blight.glb","clip":"Attack_Claw_01_BackSwipe"}
 ]:
  var root_model:Node3D=(load(item.asset) as PackedScene).instantiate()
  root.add_child(root_model)
  var a:AnimationPlayer=SHARED.attach(root_model)
  assert(a!=null,"No animation player for "+str(item.kind))
  var expected:String=str(item.clip)
  assert(a.has_animation(expected),"Missing "+expected)
  var mob:Dictionary={"kind":str(item.kind),"animator":a,"stats":COMBAT.get_monster(str(item.kind)),"attack_cooldown":0.0,"attack_anim":0.0}
  enemy._enemy_attack(mob)
  var length:float=a.get_animation(a.current_animation).length
  var interval:float=float(mob.stats.attack_interval)
  print("ATTACK_CLIP ",mob.kind," name ",a.current_animation," source_length ",length," playback_speed ",a.get_playing_speed()," gameplay_interval ",interval," visual_duration ",mob.attack_anim)
  assert(a.is_playing())
  assert(a.get_animation(a.current_animation).loop_mode==Animation.LOOP_NONE)
  assert(is_equal_approx(float(mob.attack_anim),interval))
  assert(is_equal_approx(a.get_playing_speed(),length/interval))
  assert(length>0.48, "Imported attack clip was longer than the old cutoff")
  a.advance(interval*0.40)
  assert(enemy._is_visual_attack_playing(mob),"attack must play all frames within interval")
  a.advance(interval*0.60+0.05)
  assert(not enemy._is_visual_attack_playing(mob),"attack completion should release animation lock")
  enemy._set_anim(mob,"idle")
  assert(a.is_playing())
  root_model.queue_free()
  await process_frame
 var mob_beetle:Dictionary={"kind":"Fire Beetle","animator":null,"stats":COMBAT.get_monster("Fire Beetle"),"attack_cooldown":0.0,"attack_anim":0.0}
 enemy._enemy_attack(mob_beetle)
 assert(is_equal_approx(mob_beetle.attack_anim,0.48))
 assert(enemy._is_visual_attack_playing(mob_beetle))
 mob_beetle.attack_anim=0.0
 assert(not enemy._is_visual_attack_playing(mob_beetle))
 print("CREATURE_ATTACK_V215_OK full imported Goblin/Twig animation duration; Beetle preserves 0.48sec lunge")
 quit(0)
