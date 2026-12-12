extends Node3D
var failures:Array[String]=[]
func _ready()->void:
	process_mode=Node.PROCESS_MODE_ALWAYS
	call_deferred("run")
func check(value:bool,reason:String)->void:
	if not value:failures.append(reason)
func key(code:int,pressed:bool)->void:
	var event:=InputEventKey.new()
	event.keycode=code
	event.physical_keycode=code
	event.pressed=pressed
	Input.parse_input_event(event)
	Input.flush_buffered_events()
func run()->void:
	var world=get_node("Room")
	for i in 120:
		await get_tree().process_frame
		if world.enemies!=null and world.enemies.mobs.size()==1:break
	world.set_physics_process(false)
	world.enemies.set_physics_process(false)
	world.enemies.set_process(false)
	world.lock_enabled=false
	world.locked_target=null
	world.player.global_position=Vector3.ZERO
	for i in 8:
		await get_tree().physics_frame
		world.player_motion.move_player(1.0/60.0,0.0)
	var rig:Skeleton3D=world.player.find_child("Skeleton3D",true,false)
	var original_bones:int=rig.get_bone_count()
	world.pc_mode=false
	world.yaw=0.0
	world.stick=Vector2(0,0.5)
	var walk:Dictionary=world.player_motion.move_player(1.0/60.0,0.0)
	check(walk.direction.is_equal_approx(Vector3(0,0,0.5)) and world.player.velocity.z>0,"mobile stick movement")
	var walk_speed:float=world.player.velocity.z
	world.stick=Vector2(0,1)
	var sprint:Dictionary=world.player_motion.move_player(1.0/60.0,0.0)
	check(sprint.is_running and world.player.velocity.z>walk_speed*3.9,"mobile sprint threshold")
	world.player_hidden=true
	world._sync_crouch_stance()
	check(world.sneaking and world.hud.toggles.Crouch,"hide crouch sync")
	world.player_motion.move_player(1.0/60.0,0.0)
	check(world.player.velocity.z<walk_speed*2.0,"crouch speed")
	world.player_hidden=false
	world.manual_crouch=true
	world._sync_crouch_stance()
	check(world.sneaking,"manual crouch preserved")
	world.manual_crouch=false
	world._sync_crouch_stance()
	world.pc_mode=true
	world.camera_yaw=PI*0.5
	key(KEY_W,true)
	world.player_motion.move_player(1.0/60.0,0.0)
	key(KEY_W,false)
	check(world.player.velocity.x< -1.0 and absf(world.player.velocity.z)<0.01,"W movement relative to camera yaw")
	key(KEY_W,true)
	var pc_walk:Dictionary=world.player_motion.move_player(1.0/60.0,0.0)
	var pc_walk_speed:float=absf(world.player.velocity.x)
	key(KEY_SHIFT,true)
	var held_shift:Dictionary=world.player_motion.move_player(1.0/60.0,0.0)
	check(not held_shift.is_running and is_equal_approx(absf(world.player.velocity.x),pc_walk_speed),"holding Shift alone no longer sprints")
	world.player_actions["dash"]=6.0
	var pc_run:Dictionary=world.player_motion.move_player(1.0/60.0,0.0)
	check(pc_run.is_running and absf(world.player.velocity.x)>pc_walk_speed*1.9,"Dash action doubles PC speed")
	world.player_actions["dash"]=0.0
	key(KEY_W,false)
	key(KEY_S,true)
	world.player_motion.move_player(1.0/60.0,0.0)
	check(absf(absf(world.player.velocity.x)-pc_walk_speed*0.5)<pc_walk_speed*0.05,"backpedalling away from the look direction is half speed")
	key(KEY_S,false)
	key(KEY_W,true)
	world.player_stand_left=0.5
	world.player_motion.move_player(1.0/60.0,0.0)
	check(absf(world.player.velocity.x)<0.001,"standing delay blocks movement")
	world.player_stand_left=0.0
	var hp:int=world.player_hp
	world.player_hp=0
	world.player_motion.move_player(1.0/60.0,0.0)
	check(absf(world.player.velocity.x)<0.001,"defeated player cannot walk")
	world.player_hp=hp
	key(KEY_W,false)
	key(KEY_SHIFT,false)
	world.stick=Vector2.ZERO
	world.player.global_position=Vector3(0,0.01,0)
	world.player.velocity=Vector3.ZERO
	for i in 8:
		await get_tree().physics_frame
		world.player_motion.move_player(1.0/60.0,0.0)
	world.jump_cooldown=0
	world.action("Jump")
	check(world.player.velocity.y>0 and world.jump_animation_left>0,"existing jump entry point")
	world.player.velocity=Vector3.ZERO
	world.jump_animation_left=0
	world.mouse_looking=true
	world.camera_yaw=0
	world.camera_pitch=0
	var motion:=InputEventMouseMotion.new()
	motion.relative=Vector2(50,20)
	world._unhandled_input(motion)
	check(is_equal_approx(world.camera_yaw,-50*world.MOUSE_SENSITIVITY) and is_equal_approx(world.camera_pitch,20*world.MOUSE_SENSITIVITY),"mouse-look routing")
	motion.relative=Vector2(0,100000)
	world._unhandled_input(motion)
	check(is_equal_approx(world.camera_pitch,deg_to_rad(85)),"pitch upper limit")
	world.first_person=false
	world.pc_camera_distance=5.0
	var wheel:=InputEventMouseButton.new()
	wheel.button_index=MOUSE_BUTTON_WHEEL_UP
	wheel.pressed=true
	world._unhandled_input(wheel)
	check(is_equal_approx(world.pc_camera_distance,4.5),"third-person wheel zoom")
	world.player_character.origin_id="unknown_shifter"
	world.camera_yaw=0
	world.camera_pitch=0
	world.set_first_person(true)
	world.player_camera.update_camera()
	check(world.camera.projection==Camera3D.PROJECTION_PERSPECTIVE,"first-person projection")
	check(is_equal_approx(world.camera.position.y-world.player.position.y,world._camera_eye_height()),"first-person source eye height")
	world.camera_fov=72
	world._unhandled_input(wheel)
	check(is_equal_approx(world.camera_fov,70) and is_equal_approx(world.camera.fov,70),"first-person wheel FOV")
	var cache_count:int=world.first_person_meshes.size()
	check(cache_count>0,"first-person mesh cache populated")
	world.set_first_person(false)
	for entry in world.first_person_meshes:
		check(entry.instance.mesh==entry.original,"original mesh restored")
	world.set_first_person(true)
	check(world.first_person_meshes.size()==cache_count,"first-person cache reused")
	world.set_first_person(false)
	world.player_camera.update_camera()
	check(is_equal_approx(world.camera.position.y-world.player.position.y,world._camera_third_person_focus_height()),"third-person source focus height")
	world.pc_mode=false
	world.camera_angle=60
	world.yaw=0.2
	world.player_camera.update_camera()
	var expected:Vector3=world.player.position+Vector3(0,20*sin(deg_to_rad(60)),20*cos(deg_to_rad(60))).rotated(Vector3.UP,0.2)
	check(world.camera.position.is_equal_approx(expected) and world.camera.v_offset==0 and world.camera.h_offset==0,"mobile camera framing")
	check(rig.get_bone_count()==original_bones,"original rig preserved")
	print("MOTION_CAMERA_REFACTOR_RESULT failures=",failures)
	get_tree().quit(0 if failures.is_empty() else 1)
