extends Node3D
const PREFS=preload("res://combat_action_preferences.gd")
const RULES=preload("res://combat_action_rules.gd")
const CAST=preload("res://class_spellcasting.gd")
const VFX=preload("res://cantrip_cast_vfx.gd")
const QUALITY=preload("res://phone_quality.gd")
var failures:Array[String]=[]
var room:Node3D

func check(value:bool,message:String)->void:
	if not value:
		failures.append(message)
		printerr("CONTINUATION_FAIL ",message)

func key(code:int,pressed:bool=true)->InputEventKey:
	var event:=InputEventKey.new()
	event.keycode=code
	event.pressed=pressed
	return event

func _ready()->void:
	process_mode=Node.PROCESS_MODE_ALWAYS
	call_deferred("run")

func run()->void:
	room=get_node("Room")
	for i in 120:
		await get_tree().process_frame
		if room.enemies!=null and room.enemies.mobs.size()==1 and room.enemies.initial_remaining==0:break
	check(room.enemies.mobs.size()==1,"real testing scene loaded")
	if room.enemies.mobs.is_empty():get_tree().quit(1);return
	room.set_physics_process(false)
	room.enemies.set_physics_process(false)
	room.enemies.set_process(false)
	var target:CharacterBody3D=room.enemies.mobs[0].body
	room.enemies.mobs[0].hp=80
	room.enemies.mobs[0].max_hp=80
	target.position=room.player.position+Vector3(0,0,-4)
	room.camera.global_position=room.player.global_position+Vector3(0,3,7)
	room.camera.look_at(target.global_position+Vector3.UP*0.8)
	room._select_combat_action("Sacred Flame")
	room._unlock_target()
	room._unhandled_key(key(KEY_Q))
	room._unhandled_key(key(KEY_Q,false))
	check(room.locked_target==target and room.target_lock_circle.visible,"Q tap locks with red ground ring")
	await capture("lock-and-spell-hud")
	room._unhandled_key(key(KEY_Q))
	room._q_pressed_at_msec-=400
	room._unhandled_key(key(KEY_Q,false))
	check(room.locked_target==null and not room.target_lock_circle.visible,"Q hold unlocks")
	# Multiple enemies exercise stable cycling, range priority and death handling.
	var copies:Array[CharacterBody3D]=[]
	for offset in [Vector3(0.7,0,-0.7),Vector3(-1.4,0,-5.0)]:
		var other:=CharacterBody3D.new()
		other.collision_layer=2
		other.collision_mask=1
		room.enemies.add_child(other)
		other.global_position=room.player.global_position+offset
		var stats:Dictionary=room.enemies.mobs[0].duplicate(true)
		stats.body=other
		stats.hp=10
		room.enemies.mobs.append(stats)
		copies.append(other)
	room._select_combat_action("Weapon Attack")
	var cursor:Vector2=room.camera.unproject_position(target.global_position+Vector3.UP*0.8)
	room.targeting_controller.lock_near_cursor(cursor)
	check(room.locked_target==target,"Q uses cursor instead of melee range priority")
	room.targeting_controller.lock_near_cursor(Vector2(-1000,-1000))
	check(room.locked_target==target,"empty-space aim retains target")
	room.enemies.mob_for_target(target).hp=0
	room._refresh_target()
	check(room.locked_target==null,"dead target clears without unrelated replacement")
	room.enemies.mob_for_target(target).hp=80
	for other in copies:
		room.enemies.mobs.erase(room.enemies.mob_for_target(other))
		other.free()
	room._unlock_target()
	room._select_combat_action("Sacred Flame")
	var original:Transform3D=room.camera.global_transform
	var mana:int=CAST.remaining(room.rest_state,CAST.MANA)
	for projection in [Camera3D.PROJECTION_PERSPECTIVE,Camera3D.PROJECTION_ORTHOGONAL]:
		room.camera.projection=projection
		room._unhandled_key(key(KEY_TAB))
		check(is_instance_valid(room.targeting_overlay) and get_tree().paused,"Tab starts QT")
		var motion:=InputEventMouseMotion.new()
		motion.relative=Vector2(50,10)
		room.targeting_overlay._input(motion)
		check(not room.camera.global_transform.is_equal_approx(original),"QT mouse aims camera")
		room.targeting_overlay._input(key(KEY_ESCAPE))
		check(room.camera.global_transform.is_equal_approx(original) and room.camera.projection==projection,"Escape restores camera transform and projection")
		check(not get_tree().paused,"Escape resumes")
		await get_tree().process_frame
	room.camera.projection=Camera3D.PROJECTION_PERSPECTIVE
	room._unhandled_key(key(KEY_TAB))
	room.targeting_overlay.can_confirm=false
	room.targeting_overlay._input(key(KEY_TAB,false))
	check(RULES.available(room.player_actions,room.player_conditions) and CAST.remaining(room.rest_state,CAST.MANA)==mana,"invalid QT costs nothing")
	await get_tree().process_frame
	room._unhandled_key(key(KEY_TAB))
	check(room.targeting_overlay.can_confirm and room.targeting_overlay.chosen_enemy==target,"central reticle picks enemy")
	room.targeting_overlay._input(key(KEY_TAB,false))
	check(not RULES.available(room.player_actions,room.player_conditions),"valid QT resolves cast")
	check(room.camera.global_transform.is_equal_approx(original),"confirm restores camera")
	await get_tree().process_frame
	room.player_actions=RULES.initial()
	var ids:Array[String]=["Weapon Attack","Sacred Flame","Dodge","Dash","Disengage","Grapple","Shove","Knock Prone","Hide","Search"]
	for i in 10:room.action_preferences.assign(i,ids[i])
	var restored=PREFS.new("testing_branch_cleric")
	for i in 10:
		check(restored.action_for(i)==ids[i],"binding persisted "+str(i))
		for base in [KEY_0,KEY_KP_0]:
			room._unhandled_key(key(base+i))
			check(room.active_combat_action==ids[i] and room.hud.primary_action==ids[i],"digit and keypad selection "+str(i))
			check(room.hud.primary_icon()!=null,"selected action icon "+ids[i])
	room.toggle_inventory()
	room.inventory_panel._set_main_view("Actions")
	var panel=room.inventory_panel.actions_panel
	check(panel!=null,"actual actions panel reachable")
	if panel:
		panel._hovered="Sacred Flame"
		panel._unhandled_input(key(KEY_KP_9))
		check(room.action_preferences.action_for(9)=="Sacred Flame","panel keypad assignment")
	room._inventory_closed()
	get_tree().paused=false
	check(room._spell_point_is_valid("Grease",target.global_position),"AoE can target ground beneath creature")
	print("CONTINUATION_TARGETING_HUD_PASS")

	var effects:=Node3D.new()
	add_child(effects)
	for spell in CAST.LIVE:
		if spell=="Sacred Flame":continue # its dedicated integration test covers saved/hit outcomes
		var effect=VFX.new()
		var d:Dictionary=CAST.SPELLS.detail(spell)
		effect.configure(spell,Vector3(0,1,0),Vector3(0,1,-2),d.get("target","")=="enemy","",1.5 if d.get("area",false) else 0.0)
		effects.add_child(effect)
	await get_tree().create_timer(0.40).timeout
	check(effects.get_child_count()==CAST.LIVE.size()-1,"all live spell impacts still visible at 0.4s")
	await get_tree().create_timer(0.5).timeout
	check(effects.get_child_count()==0,"all effect parents cleaned up")
	effects.queue_free()
	print("CONTINUATION_VFX_PASS spells=",CAST.LIVE.size())

	var fitting=load("res://origin_weapon_fitting.tscn").instantiate()
	add_child(fitting)
	await get_tree().process_frame
	fitting._load_target(1)
	await capture("minotaur-fitting")
	check(fitting.current_origin=="minotaur_blacksmith","smith picker")
	check(fitting.model.find_child("Skeleton3D",true,false).get_bone_count()==28,"smith original 28 bones")
	check(fitting.animator.has_animation("Heavy_Hammer_Swing"),"smith source swing")
	check(fitting.model.find_child("TwoHandedMaul",true,false)!=null,"smith original maul")
	check(fitting.finger_enabled.Right.disabled,"no invented smith fingers")
	fitting.attachment_hand.select(1)
	fitting._fit_changed(0)
	check(fitting._save_fit(),"save smith per-clip hand")
	fitting._load_target(0)
	fitting._load_target(1)
	check(fitting.attachment_hand.selected==1,"reload smith hand")
	fitting._reset_fit()
	fitting._save_fit()
	fitting.queue_free()
	await get_tree().process_frame
	print("CONTINUATION_FITTING_PASS")

	var hub=load("res://hub_v1.tscn").instantiate()
	hub.scenery_only=true
	hub.position.y=5.0
	add_child(hub)
	await get_tree().physics_frame
	check(hub.get_node_or_null("ArcanePortalNearVaelith/PortalPlatformCollision")!=null,"portal platform collision")
	hub.set_portal_active(true)
	check(hub.portal_on_model.visible and not hub.portal_off_model.visible,"portal on preserved")
	hub.set_portal_active(false)
	# The portal can be moved in the editor, so measure from wherever it stands.
	var portal:Node3D=hub.get_node("ArcanePortalNearVaelith")
	var frame:Transform3D=portal.global_transform.orthonormalized()
	var heights:Array[float]=[]
	for side in [0.0,1.5,3.0]:
		var above:Vector3=frame*Vector3(side,1.0,0.5)
		var ray:=PhysicsRayQueryParameters3D.create(above,above+Vector3.DOWN*1.1,1)
		var hit:=get_world_3d().direct_space_state.intersect_ray(ray)
		check(not hit.is_empty(),"platform collision at "+str(side))
		if not hit.is_empty():heights.append(hit.position.y)
	print("PORTAL_STEP_HEIGHTS ",heights)
	room.hub_mode=true
	# Start on the ground in front of the platform and walk straight up to it.
	var start:=Vector3(0,0.04,6.5)
	room.player.global_position=frame*start
	var heading:Vector3=frame.basis*(Vector3(-start.x,0,-start.z).normalized()*1.2)
	for i in 200:
		await get_tree().physics_frame
		room.player.velocity=heading+Vector3(0,-0.5,0)
		room._step_up_portal(heading/60.0)
		room.player.move_and_slide()
	var ended:Vector3=frame.affine_inverse()*room.player.global_position
	print("STAIR_WALK_END ",room.player.position," local ",ended)
	check(ended.y>0.50 and Vector2(ended.x,ended.z).length()<4.0,"walk up generated portal platform")
	room.camera.global_position=frame*Vector3(-4.5,3.0,9.0)
	room.camera.look_at(frame*Vector3(0,1.3,3.5))
	await capture("portal-stairs")
	print("CONTINUATION_PORTAL_PASS")

	var tiles=room.get_node("GroundTileStream")
	check(room.get_node_or_null("StreamedFoliage")==null,"separate foliage removed")
	check(tiles.grass_mesh.get_surface_count()==1,"ground and blades share one mesh surface")
	check(tiles.grass_mesh.get_aabb().size.y>0.25,"dense upright grass tile")
	check(tiles.grass_batch.multimesh.instance_count>0,"grass tile batch populated")
	var colors:PackedColorArray=tiles.grass_mesh.surface_get_arrays(0)[Mesh.ARRAY_COLOR]
	check(colors[0].r<0.5 and colors[6].r>0.5,"ground and grass tagged in same surface")
	var old_center:Vector2i=tiles.center
	room.player.position.x+=6.5
	tiles._process(0)
	check(tiles.center!=old_center,"tile streaming follows player")
	check(tiles.material.get_shader_parameter("character_priority"),"screen character priority enabled")
	OS.set_environment("FOH_TEST_MOBILE_STARTUP","1")
	for preset in QUALITY.NAMES:
		QUALITY.save(preset)
		var mobile=preload("res://ground_tile_stream.gd").new()
		add_child(mobile)
		check(mobile.grass_enabled==(preset in [QUALITY.PERFORMANCE,QUALITY.BALANCED,QUALITY.QUALITY]),"grass quality threshold "+preset)
		check(is_equal_approx(mobile.density,float(QUALITY.values(preset).ground_cover_density)),"phone density "+preset)
		mobile.queue_free()
	OS.set_environment("FOH_TEST_MOBILE_STARTUP","")
	print("INTEGRATED_GRASS_QUALITY_PASS")
	print("CONTINUATION_RESULT failures=",failures)
	get_tree().quit(0 if failures.is_empty() else 1)

func capture(label:String)->void:
	if DisplayServer.get_name()=="headless":return
	await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("C:/Users/thebl/Documents/ChatGPT/Android DnD Roguelike/Local Development QA/Continuation/"+label+".png")
