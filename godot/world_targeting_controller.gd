extends Node
## Target locking and paused aiming orchestration. Combat rules remain in world.
var game:Node3D

func _ready()->void:
	game=get_parent()

func _begin_combat_targeting(id:String,mode:String,record:Dictionary)->void:
	if (not game.pc_mode and mode!="Mobile") or is_instance_valid(game.targeting_overlay) or not is_instance_valid(game.camera):return
	if not bool(record.get("implemented",true)):return
	var targeted:bool=record.get("kind","")=="weapon" or (record.get("kind","")=="spell" and (record.get("target","")=="enemy" or bool(record.get("area",false))))
	if not targeted:return
	game._q_pressed_at_msec=0
	var max_range:float=60.0
	if record.get("kind","")=="weapon":
		max_range=game._player_attack_range()/game.FOOT
	elif str(record.get("kind",""))=="spell":
		max_range=float(game.CLASS_CASTING.SPELLS.detail(id).get("range",60))
	if max_range<=0.0:return
	if id=="Sacred Flame":
		var blocker:String=game._cast_blocker(id)
		# Out-of-range without an automatic target is permitted when the
		# player explicitly chooses a target during Hold or Tactical.
		if not blocker.is_empty() and blocker!="No visible target in range":
			game._show_combat_notice(blocker)
			return
	game.target_action=id
	game.target_mode=mode
	game.tactical_camera_restore=game.camera.global_transform
	game.tactical_camera_projection=game.camera.projection
	game.targeting_overlay=game.TARGETING.new()
	game.targeting_overlay.name="CombatTargeting"
	game.targeting_overlay.process_mode=Node.PROCESS_MODE_ALWAYS
	game.hud.get_parent().add_child(game.targeting_overlay)
	game.targeting_overlay.begin(game,id,mode,max_range,bool(record.get("area",false)))
	game.targeting_overlay.confirmed.connect(game._confirm_combat_targeting)
	game.targeting_overlay.cancelled.connect(game._cancel_combat_targeting)
	if mode=="Tactical":
		game.camera.projection=Camera3D.PROJECTION_PERSPECTIVE
		game.camera.position=game.player.global_position+Vector3(0,25.0,1.3)
		game.camera.look_at(game.player.global_position,Vector3.UP)
	game.get_tree().paused=true
	if DisplayServer.get_name()!="headless":Input.mouse_mode=Input.MOUSE_MODE_CAPTURED if mode=="QT" else Input.MOUSE_MODE_VISIBLE
	if mode!="Mobile":game.targeting_overlay._preview(game.get_viewport().get_visible_rect().size*0.5 if mode=="QT" else game.get_viewport().get_mouse_position())

func _finish_combat_targeting()->void:
	var ui:Control=game.targeting_overlay
	game.targeting_overlay=null
	game.target_mode=""
	game.target_action=""
	if is_instance_valid(ui):ui.queue_free()
	game.get_tree().paused=false
	if is_instance_valid(game.camera):
		game.camera.projection=game.tactical_camera_projection
		game.camera.global_transform=game.tactical_camera_restore
	game._sync_pc_mouse_mode()

func _cancel_combat_targeting()->void:
	if not is_instance_valid(game.targeting_overlay):return
	game._finish_combat_targeting()
	game._show_combat_notice("Targeting cancelled; no action spent")

func _confirm_combat_targeting(enemy:CharacterBody3D,point:Vector3)->void:
	var id:String=game.target_action
	var record:Dictionary=game._action_record(id)
	var kind:String=str(record.get("kind",""))
	var ground_spell:bool=bool(record.get("area",false))
	var range_m:float=game._player_attack_range() if kind=="weapon" else float(game.CLASS_CASTING.SPELLS.detail(id).get("range",0))*game.FOOT
	var valid:bool=false
	if ground_spell:
		valid=game.player.global_position.distance_to(point)<=range_m and game._spell_point_is_valid(id,point)
	else:
		valid=is_instance_valid(enemy) and game.enemies.target_is_alive(enemy) and game.enemies.flat_distance(game.player.global_position,enemy.global_position)<=range_m and game._player_can_see(enemy)
		if valid and id!="Sacred Flame":valid=not game._line_blocked(game.player,enemy)
	if not valid:
		game._finish_combat_targeting()
		game._show_combat_notice("Invalid target; no action spent")
		return
	game._finish_combat_targeting()
	if is_instance_valid(enemy):
		game.locked_target=enemy
		game.lock_enabled=true
		game._refresh_target()
	if id=="Sacred Flame" and is_instance_valid(enemy):
		# Preserve the selected creature for this resolution even if lock-on
		# is disabled; no nearest-enemy substitution during confirmation.
		game._cast_sacred_flame_at(enemy)
		return
	if ground_spell and game.CLASS_CASTING.is_ground_spell(id):
		game.pending_ground_spell=id
		game._aim_ground_spell(Vector2.ZERO,point)
	elif ground_spell and id in ["Burning Hands","Thunderwave"]:
		game._cast_class_spell(id,"",game._spell_direction(point))
	else:
		game._execute_action_direct(id)

func _unlock_target()->void:
	game.lock_enabled=false
	game.locked_target=null
	game._refresh_target()
	game._show_combat_notice("Target lock released")

func _lock_candidates()->Array[CharacterBody3D]:
	var candidates:Array[CharacterBody3D]=[]
	if not is_instance_valid(game.enemies):return candidates
	var record=game._action_record(game.active_combat_action)
	var reach:float=game._player_attack_range() if record.get("kind","")=="weapon" else float(game.CLASS_CASTING.SPELLS.detail(game.active_combat_action).get("range",60))*game.FOOT
	for mob in game.enemies.mobs:
		var body:CharacterBody3D=mob.get("body")
		if not game.enemies.target_is_alive(body) or not game._player_can_see(body):continue
		if game.enemies.flat_distance(game.player.global_position,body.global_position)>game.AUTO_LOCK_RANGE:continue
		if is_instance_valid(game.camera) and not game.camera.is_position_in_frustum(body.global_position+Vector3.UP*0.8):continue
		candidates.append(body)
	# Stable order within each range tier, unaffected by tiny distance changes.
	candidates.sort_custom(func(a:CharacterBody3D,b:CharacterBody3D)->bool:
		var ar:bool=game.enemies.flat_distance(game.player.global_position,a.global_position)<=reach
		var br:bool=game.enemies.flat_distance(game.player.global_position,b.global_position)<=reach
		if ar!=br:return ar
		return a.get_instance_id()<b.get_instance_id())
	return candidates

func _target_screen_rect(body:CharacterBody3D)->Rect2:
	# Use the projected collision silhouette, allowing head/feet/edge aiming.
	var center:Vector3=body.global_position+Vector3.UP*0.8
	var half:Vector3=Vector3(0.35,0.8,0.35)
	var transform:Transform3D=Transform3D(Basis.IDENTITY,center)
	for child in body.get_children():
		if child is CollisionShape3D and child.shape is CapsuleShape3D:
			half=Vector3(child.shape.radius,child.shape.height/2.0,child.shape.radius)
			transform=child.global_transform
			break
	var rect:Rect2
	var initialized:bool=false
	for x in [-1,1]:
		for y in [-1,1]:
			for z in [-1,1]:
				var point:Vector3=transform*Vector3(x*half.x,y*half.y,z*half.z)
				if game.camera.is_position_behind(point):continue
				var screen:Vector2=game.camera.unproject_position(point)
				if initialized:rect=rect.expand(screen)
				else:rect=Rect2(screen,Vector2.ZERO);initialized=true
	return rect

func _cursor_lock_entries(position:Vector2)->Array[Dictionary]:
	var entries:Array[Dictionary]=[]
	var padding:float=clampf(game.get_viewport().get_visible_rect().size.y*14.0/900.0,10.0,24.0)
	for body in _lock_candidates():
		var rect:Rect2=_target_screen_rect(body)
		if not rect.has_area() or not rect.grow(padding).has_point(position):continue
		var nearest:Vector2=Vector2(clampf(position.x,rect.position.x,rect.end.x),clampf(position.y,rect.position.y,rect.end.y))
		entries.append({"body":body,"rect":rect,"distance":nearest.distance_squared_to(position),"depth":game.camera.global_position.distance_squared_to(body.global_position)})
	entries.sort_custom(func(a:Dictionary,b:Dictionary)->bool:
		if not is_equal_approx(a.distance,b.distance):return a.distance<b.distance
		if not is_equal_approx(a.depth,b.depth):return a.depth<b.depth
		return a.body.get_instance_id()<b.body.get_instance_id())
	return entries

func lock_near_cursor(position:Vector2)->void:
	if not is_instance_valid(game.enemies) or not is_instance_valid(game.camera):return
	var entries:Array[Dictionary]=_cursor_lock_entries(position)
	# Looking away is not an instruction to switch or release the current lock.
	if entries.is_empty():return
	var selected:CharacterBody3D=entries[0].body
	var closest_rect:Rect2=entries[0].rect
	var overlapping:Array[CharacterBody3D]=[]
	for entry in entries:
		if closest_rect.intersects(entry.rect):overlapping.append(entry.body)
	if overlapping.size()>1 and game.locked_target in overlapping:
		overlapping.sort_custom(func(a:CharacterBody3D,b:CharacterBody3D)->bool:return a.get_instance_id()<b.get_instance_id())
		selected=overlapping[(overlapping.find(game.locked_target)+1)%overlapping.size()]
	game.locked_target=selected
	game.lock_enabled=true
	game._refresh_target()
	game._show_combat_notice("Target locked")

func _cycle_locked_target()->void:
	var position:Vector2=game.get_viewport().get_mouse_position()
	if game.mouse_looking or Input.mouse_mode==Input.MOUSE_MODE_CAPTURED:
		position=game.get_viewport().get_visible_rect().size*0.5
	lock_near_cursor(position)

var _outline:MeshInstance3D
func _update_yellow_eligibility()->void:
	var enemy:CharacterBody3D=game.locked_target if game.lock_enabled else null
	var within:bool=false
	if is_instance_valid(enemy) and is_instance_valid(game.player):
		var record:Dictionary=game.player_controls._action_record(game.active_combat_action)
		var action_range:float=game._player_attack_range()
		if str(record.get("kind",""))=="spell":
			action_range=float(game.CLASS_CASTING.SPELLS.detail(game.active_combat_action).get("range",0))*game.FOOT
		within=action_range>0.0 and game.enemies.flat_distance(game.player.global_position,enemy.global_position)<=action_range
		within=within and game.enemies.target_is_alive(enemy) and game._player_can_see(enemy)
	if not within:
		if is_instance_valid(_outline):_outline.visible=false
		return
	if not is_instance_valid(_outline):
		_outline=preload("res://hub_target_outline.gd").new()
	if _outline.get_parent()!=enemy:
		if _outline.get_parent()!=null:_outline.get_parent().remove_child(_outline)
		enemy.add_child(_outline)
	_outline.visible=true

func _refresh_target() -> void:
	if not is_instance_valid(game.enemies): return
	if not game.lock_enabled:
		game.locked_target = null
	else:
		if not game.enemies.target_is_alive(game.locked_target) or game.enemies.flat_distance(game.player.global_position,game.locked_target.global_position)>game.AUTO_LOCK_RANGE*1.5 or not game._player_can_see(game.locked_target):
			var candidates:Array[CharacterBody3D]=[]
			if not game.pc_mode:candidates=_lock_candidates()
			game.locked_target=candidates[0] if not candidates.is_empty() else null
			if game.locked_target==null:game.lock_enabled=false
	if is_instance_valid(game.target_lock_circle):
		game.target_lock_circle.visible=is_instance_valid(game.locked_target)
		if is_instance_valid(game.locked_target):
			var foot:Vector3=game.locked_target.global_position
			var ray=PhysicsRayQueryParameters3D.create(foot+Vector3.UP,foot-Vector3.UP*3.0,1)
			ray.exclude=[game.player.get_rid()]
			var hit=game.get_world_3d().direct_space_state.intersect_ray(ray)
			game.target_lock_circle.global_position=(hit.get("position",foot) as Vector3)+Vector3.UP*0.035
	_update_yellow_eligibility()
	if is_instance_valid(game.target_marker):
		game.target_marker.visible = is_instance_valid(game.locked_target)
		if is_instance_valid(game.locked_target):
			var info: Dictionary = game.enemies.get_target_stats(game.locked_target)
			game.target_marker.global_position = game.locked_target.global_position + Vector3(0,1.8,0)
			if not info.is_empty():
				game.target_marker.text = "LOCK  %s  %d/%d HP" % [
					str(info.kind),int(info.hp),int(info.max_hp)]

func create_indicators()->void:
	var marker := Label3D.new()
	marker.name = "TargetLockMarker"
	marker.text = "LOCKED"
	marker.font_size = 52
	marker.pixel_size = 0.004
	marker.outline_size = 8
	marker.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	marker.no_depth_test = true
	marker.modulate = Color("#ffe17e")
	marker.visible = false
	game.add_child(marker)
	game.target_marker = marker
	game.target_lock_circle=MeshInstance3D.new()
	game.target_lock_circle.name="TargetLockGroundRing"
	var lock_ring:=TorusMesh.new()
	lock_ring.inner_radius=0.48
	lock_ring.outer_radius=0.55
	lock_ring.rings=32
	lock_ring.ring_segments=6
	game.target_lock_circle.mesh=lock_ring
	game.target_lock_circle.scale.y=0.15
	var lock_material:=StandardMaterial3D.new()
	lock_material.albedo_color=Color("#ff2424")
	lock_material.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	game.target_lock_circle.material_override=lock_material
	game.target_lock_circle.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	game.target_lock_circle.visible=false
	game.add_child(game.target_lock_circle)

func handle_lock_key(key:InputEventKey)->bool:
	if key.keycode!=KEY_Q:return false
	if is_instance_valid(game.inventory_panel) or game.menu_panel.visible:return true
	if key.pressed and not key.echo:
		game._q_pressed_at_msec=Time.get_ticks_msec()
		game._q_hold_released=false
		game.get_viewport().set_input_as_handled()
	elif not key.pressed and game._q_pressed_at_msec>0:
		var held_msec:int=Time.get_ticks_msec()-game._q_pressed_at_msec
		game._q_pressed_at_msec=0
		if not game._q_hold_released:
			if held_msec>=350:game._unlock_target()
			else:game._cycle_locked_target()
		game.get_viewport().set_input_as_handled()
	return true

func tick_hold()->void:
	if game._q_pressed_at_msec>0 and not game._q_hold_released and Time.get_ticks_msec()-game._q_pressed_at_msec>=350:
		game._q_hold_released=true
		game._unlock_target()
