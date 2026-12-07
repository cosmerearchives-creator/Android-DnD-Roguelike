extends SceneTree
const ACTOR=preload("res://bounty_goblin_actor.gd")
const SHIFTER=preload("res://predefined_shifter.gd")
var failures:Array[String]=[]
func _initialize()->void:call_deferred("run")
func check(ok:bool,why:String)->void:
	if not ok:failures.append(why);printerr("CURSOR_HIDE_FAIL ",why)
func key(code:int,pressed:bool=true,shift:bool=false)->InputEventKey:
	var event=InputEventKey.new()
	event.keycode=code
	event.pressed=pressed
	event.shift_pressed=shift
	return event
func tap_q(w:Node3D)->void:
	w._unhandled_key(key(KEY_Q))
	w._unhandled_key(key(KEY_Q,false))
func run()->void:
	var profile=ConfigFile.new()
	SHIFTER.write(profile)
	profile.set_value("hero","generation","cursor-hide-baseline")
	profile.save("user://hero.cfg")
	change_scene_to_file("res://world_hub.tscn")
	for i in 180:
		await process_frame
		if current_scene!=null and current_scene.quest_controller!=null and current_scene._gameplay_started_once:break
	var w=current_scene
	if w==null:check(false,"hub ready");quit(1);return
	w.set_physics_process(false)
	w.enemies.set_physics_process(false)
	w.enemies.mobs.clear()
	w.player.global_position=Vector3(50,0,50)
	w.camera.global_position=Vector3(50,3,57)
	w.mouse_looking=true
	var a:CharacterBody3D=ACTOR.spawn(w.enemies,0,Vector3(50,0,46),0)
	var b:CharacterBody3D=ACTOR.spawn(w.enemies,1,Vector3(53,0,46),1)
	w.camera.look_at(b.global_position+Vector3.UP*0.7)
	w._unlock_target()
	tap_q(w)
	check(w.locked_target==b,"Q locks aimed enemy rather than first/nearest")
	w.camera.look_at(a.global_position+Vector3.UP*0.7)
	tap_q(w)
	check(w.locked_target==a,"Q switches when pointing at another enemy")
	tap_q(w)
	check(w.locked_target==a,"single pointed enemy does not cycle to distant neighbor")
	w.targeting_controller.lock_near_cursor(Vector2(-1000,-1000))
	check(w.locked_target==a and w.lock_enabled,"empty cursor preserves existing lock")
	w._unlock_target()
	w.targeting_controller.lock_near_cursor(Vector2(-1000,-1000))
	check(w.locked_target==null and not w.lock_enabled,"empty cursor does not select unrelated enemy")
	var c:CharacterBody3D=ACTOR.spawn(w.enemies,1,Vector3(50,0,44.7),2)
	for projection in [Camera3D.PROJECTION_PERSPECTIVE,Camera3D.PROJECTION_ORTHOGONAL]:
		w.camera.projection=projection
		w.camera.size=12.0
		w.camera.look_at(a.global_position+Vector3.UP*0.7)
		w._unlock_target()
		tap_q(w)
		check(w.locked_target==a,"initial overlap chooses front enemy "+str(projection))
		tap_q(w)
		check(w.locked_target==c,"Q cycles to overlapping enemy "+str(projection))
		tap_q(w)
		check(w.locked_target==a,"overlap cycle wraps "+str(projection))
		var pointer:Vector2=w.camera.unproject_position(b.global_position+Vector3.UP*0.7)
		w.targeting_controller.lock_near_cursor(pointer)
		check(w.locked_target==b,"cursor switches outside the overlap group")
		w.enemies.mob_for_target(b).hp=0
		w._refresh_target()
		check(w.locked_target==null and not w.lock_enabled,"dead target clears without auto-switch")
		w.enemies.mob_for_target(b).hp=7
	# Edge padding is local to each projected collider, not a global snap radius.
	var rect:Rect2=w.targeting_controller._target_screen_rect(b)
	w.targeting_controller.lock_near_cursor(Vector2(rect.end.x+5,rect.get_center().y))
	check(w.locked_target==b,"near silhouette edge is selectable")
	w.enemies.mob_for_target(b).conditions=w.CONDITIONS.add_condition([],"invisible","fixture")
	w._unlock_target()
	w.targeting_controller.lock_near_cursor(rect.get_center())
	check(w.locked_target==null,"invisible unmarked enemy cannot be selected")
	w.enemies.mob_for_target(b).conditions=[]
	w.camera.look_at(a.global_position+Vector3.UP*0.7)
	tap_q(w)
	w._unhandled_key(key(KEY_Q))
	w._q_pressed_at_msec-=400
	w._unhandled_key(key(KEY_Q,false))
	check(w.locked_target==null and not w.lock_enabled,"hold Q still unlocks")
	w.pc_mode=false
	w.hud_action("Lock")
	check(w.locked_target!=null,"existing touch Lock selection preserved")
	w.pc_mode=true
	w._unlock_target()
	for mob in w.enemies.mobs:mob.body.queue_free()
	w.enemies.mobs.clear()
	w.manual_crouch=false
	w.player_hidden=false
	w._sync_crouch_stance()
	w.player_actions=w.ACTIONS.initial()
	w.player_conditions=[]
	w._unhandled_key(key(KEY_C))
	check(w.player_hidden and w.sneaking and w.hud.toggles.Crouch,"C hides and automatically crouches")
	var actions:Dictionary=w.player_actions.duplicate(true)
	Input.parse_input_event(key(KEY_W))
	Input.flush_buffered_events()
	w.player_motion.move_player(0.016,0.016)
	var slow:float=Vector2(w.player.velocity.x,w.player.velocity.z).length()
	w._unhandled_key(key(KEY_C))
	check(not w.player_hidden and not w.sneaking and w.player_stealth_total==-1 and not w.hud.toggles.Crouch,"second C releases hide/crouch/HUD")
	check(w.player_actions==actions,"unhide is free without resetting action cooldown")
	w.player_motion.move_player(0.016,0.016)
	var normal:float=Vector2(w.player.velocity.x,w.player.velocity.z).length()
	check(slow>0.0 and is_equal_approx(normal,slow*2.0),"actual walking speed restored from hide slowdown")
	Input.parse_input_event(key(KEY_W,false))
	Input.flush_buffered_events()
	w._load_combat_status()
	check(not w.player_hidden and not w.sneaking,"unhide saved state does not restore slowdown")
	w._unhandled_key(key(KEY_C,true,true))
	check(w.manual_crouch and w.sneaking and not w.player_hidden,"Shift C manually crouches without hiding")
	w.player_actions=w.ACTIONS.initial()
	w._unhandled_key(key(KEY_C))
	w._unhandled_key(key(KEY_C))
	check(not w.player_hidden and w.manual_crouch and w.sneaking,"C unhide preserves independent manual crouch")
	w._unhandled_key(key(KEY_C,true,true))
	check(not w.manual_crouch and not w.sneaking,"Shift C releases remaining manual crouch")
	print("CURSOR_HIDE_RESULT failures=",failures," speed_hidden=",slow," speed_normal=",normal)
	quit(0 if failures.is_empty() else 1)
