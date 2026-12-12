extends Node
## Extracted world responsibility: player_controls. Existing gameplay behavior preserved.
var game:Node3D
var action_preferences:RefCounted
var active_combat_action:String=""
## Alt + left click runs this (a bonus action by default); Alt + number sets it.
var secondary_combat_action:String=""
var _dash_pending:bool=false
var _pc_pause:Control

func _ready()->void:
	game=get_parent()

func _sync_pc_mouse_mode() -> void:
	if not game.pc_mode: return
	var ui_open= game.get_tree().get_first_node_in_group("modal_ui")!=null or (is_instance_valid(game.quest_controller) and game.quest_controller.menu_open()) or game.pending_ground_spell!="" or ForestLoading.visible or is_instance_valid(game.inventory_panel) or is_instance_valid(game.loot_dialog) or (is_instance_valid(_pc_pause) and _pc_pause.visible) or (is_instance_valid(game.menu_panel) and game.menu_panel.visible) or (is_instance_valid(game._rest_popup) and game._rest_popup.visible)
	game.mouse_looking = not ui_open
	if DisplayServer.get_name() != "headless":
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE if ui_open else Input.MOUSE_MODE_CAPTURED

func _open_pc_advanced_options()->void:
	if not game.pc_mode or not is_instance_valid(_pc_pause):return
	# Preserve existing Rest, Wait, terrain sliders and update controls in a
	# secondary PC settings route; they never clutter the approved pause view.
	_pc_pause.close_pause()
	game.get_tree().paused=false
	game.menu_panel.show()
	_sync_pc_mouse_mode()

func _set_pause_visible(open:bool)->void:
	game._q_pressed_at_msec=0
	if game.pc_mode and is_instance_valid(_pc_pause):
		if open:
			game.menu_panel.hide()
			_pc_pause.open_pause()
		else:
			_pc_pause.close_pause()
		game.get_tree().paused=open
	else:
		game.menu_panel.visible=open
	game.stick=Vector2.ZERO
	_sync_pc_mouse_mode()

func _unhandled_key(event: InputEvent) -> void:
	if not game.pc_mode or not (event is InputEventKey): return
	var key= event as InputEventKey
	if is_instance_valid(game.targeting_overlay) or game.get_tree().paused:return
	if game.targeting_controller.handle_lock_key(key):return
	if not key.pressed or key.echo: return
	if key.keycode == KEY_ESCAPE:
		if is_instance_valid(game.inventory_panel):
			game.toggle_inventory()
		elif not is_instance_valid(game.loot_dialog):
			hud_action("Menu")
	elif key.keycode == KEY_I:
		game.toggle_inventory()
	elif is_instance_valid(game.inventory_panel) or game.menu_panel.visible or (is_instance_valid(_pc_pause) and _pc_pause.visible):
		return
	elif game.ACTION_PREFERENCES.digit_for(key)>=0:
		var digit:int=game.ACTION_PREFERENCES.digit_for(key)
		var chosen:String=action_preferences.action_for(digit)
		if chosen!="" and key.alt_pressed:
			_select_secondary_action(chosen)
			game.get_viewport().set_input_as_handled()
		elif chosen!="":
			_select_combat_action(chosen)
			game.get_viewport().set_input_as_handled()
	elif key.keycode == KEY_E:
		if game.procedural_expedition_mode and is_instance_valid(game.expedition_controller) and game.expedition_controller.interact():
			pass
		elif game.hub_mode and is_instance_valid(game.hub_party_controller) and game.hub_party_controller.interact():
			pass
		elif not is_instance_valid(game.quest_controller) or not game.quest_controller.interact():
			game._search_nearest_corpse()
		game.get_viewport().set_input_as_handled()
	elif key.keycode == KEY_SPACE:
		action("Jump")
	elif key.keycode == KEY_SHIFT:
		_queue_dash()
	elif key.keycode == KEY_C:
		if key.shift_pressed:
			# Shift+C is the crouch chord, not a Dash.
			_dash_pending=false
			hud_action("Crouch")
		elif game.player_hidden:
			game.player_status.leave_hiding()
		else:
			game._use_general_ability("Hide")
		game.get_viewport().set_input_as_handled()
	elif key.keycode == KEY_V:
		game.set_first_person(not game.first_person)
	elif key.keycode == KEY_TAB:
		if not is_instance_valid(game.targeting_overlay) and not is_instance_valid(game.inventory_panel) and not game.menu_panel.visible:
			game._begin_combat_targeting(active_combat_action,"QT",_action_record(active_combat_action))
			game.get_viewport().set_input_as_handled()
	elif key.keycode == KEY_F:
		hud_action("A")

func handle_unhandled_input(event: InputEvent) -> void:
	# The touch HUD owns joystick and action-button fingers. Only drags on
	# the remaining right-hand gameplay viewport rotate a first-person view.
	if not game.pc_mode and game.first_person and event is InputEventScreenDrag:
		if not game.get_tree().paused and game.pending_ground_spell.is_empty() and not is_instance_valid(game.targeting_overlay) and not is_instance_valid(game.inventory_panel) and not game.menu_panel.visible:
			var drag:InputEventScreenDrag=event
			if drag.index!=game.hud.finger and drag.position.x>game.hud.size.x*0.40:
				var on_controls:bool=false
				for rect in game.hud.touch_layout().values():
					if (rect as Rect2).has_point(drag.position):on_controls=true;break
				if not on_controls:
					game.camera_yaw -= drag.relative.x*game.MOUSE_SENSITIVITY
					game.camera_pitch=clampf(game.camera_pitch+drag.relative.y*game.MOUSE_SENSITIVITY,deg_to_rad(-75),deg_to_rad(85))
					game.get_viewport().set_input_as_handled()
					return
	if game.pending_ground_spell!="":
		if event is InputEventMouseMotion or event is InputEventScreenDrag:
			game._move_spell_preview(event.position)
			game.get_viewport().set_input_as_handled()
			return
		if event is InputEventMouseButton and event.pressed:
			if event.button_index==MOUSE_BUTTON_RIGHT:game._cancel_ground_spell()
			elif event.button_index==MOUSE_BUTTON_LEFT:game._aim_ground_spell(event.position)
			game.get_viewport().set_input_as_handled()
			return
		if event is InputEventScreenTouch and event.pressed:
			game._aim_ground_spell(event.position)
			game.get_viewport().set_input_as_handled()
			return
		if event is InputEventKey and event.pressed and event.keycode==KEY_ESCAPE:
			game._cancel_ground_spell()
			game.get_viewport().set_input_as_handled()
			return
	if not game.pc_mode: return
	if event is InputEventKey:
		_unhandled_key(event)
		return
	if game.player_camera.handle_mouse(event):return
	if event is InputEventMouseButton:
		var mouse= event as InputEventMouseButton
		if mouse.button_index == MOUSE_BUTTON_LEFT and mouse.pressed and not game.menu_panel.visible and not is_instance_valid(game.inventory_panel):
			if mouse.alt_pressed:_execute_secondary_action()
			else:_execute_active_action()

func _action_definitions()->Array[Dictionary]:
	return game.ACTION_CATALOG.build(game._hero_class,game.player_character,game.player_weapon_item)

func _action_record(id:String)->Dictionary:
	for entry in _action_definitions():
		if str(entry.get("id",""))==id:return entry
	return {}

func _select_combat_action(id:String)->void:
	if _action_record(id).is_empty():return
	if str(_action_record(id).get("kind",""))=="toggle":
		_toggle_action(id)
		return
	if is_instance_valid(game.targeting_overlay):game._cancel_combat_targeting()
	active_combat_action=id
	if action_preferences!=null:action_preferences.select(id)
	game._update_active_attack_display()
	game._show_combat_notice("Selected: "+id)

var quick_picker:Control

func open_quick_actions()->void:
	if is_instance_valid(quick_picker) or is_instance_valid(game.targeting_overlay) or game.get_tree().paused:return
	game.stick=Vector2.ZERO
	game.hud.set_process_input(false)
	quick_picker=preload("res://quick_action_picker.gd").new()
	quick_picker.configure(_action_definitions(),active_combat_action)
	quick_picker.picked.connect(func(id:String):
		close_quick_actions()
		_select_combat_action(id))
	quick_picker.closed.connect(close_quick_actions)
	game.hud.get_parent().add_child(quick_picker)
	game.get_tree().paused=true

func close_quick_actions()->void:
	if not is_instance_valid(quick_picker):return
	quick_picker.queue_free()
	quick_picker=null
	game.get_tree().paused=false
	# The finger that was steering may have lifted while input was off.
	game.hud.finger=-1
	game.hud.stick=Vector2.ZERO
	game.hud.set_process_input(true)
	game.hud.queue_redraw()

## Shift spends the Dash action: double speed for the round. A short delay lets
## the Shift+C crouch chord cancel it.
func _queue_dash()->void:
	if _dash_pending:return
	_dash_pending=true
	await game.get_tree().create_timer(0.12).timeout
	if not _dash_pending:return
	_dash_pending=false
	game._use_general_ability("Dash")

func _secondary_id()->String:
	var stored:String=secondary_combat_action
	if stored=="" and action_preferences!=null:stored=str(action_preferences.secondary)
	if stored!="" and not _action_record(stored).is_empty():return stored
	for item in _action_definitions():
		if str(item.get("category",""))=="bonus" and bool(item.get("implemented",true)):
			return str(item.get("id",""))
	return ""

func _select_secondary_action(id:String)->void:
	if _action_record(id).is_empty():return
	secondary_combat_action=id
	if action_preferences!=null:action_preferences.select_secondary(id)
	game._show_combat_notice("Secondary (Alt+click): "+id)

func _execute_secondary_action()->void:
	if not game.pc_mode:return
	if is_instance_valid(game.targeting_overlay) or is_instance_valid(game.inventory_panel) or game.menu_panel.visible:return
	var id:String=_secondary_id()
	if id=="":
		game._show_combat_notice("No secondary action: hold Alt and press a number")
		return
	_execute_chosen_action(id)

func _execute_active_action()->void:
	if not game.pc_mode:
		# The phone attack button uses the action chosen on the Actions page,
		# auto-targeting like PC Instant mode; a plain swing is the fallback.
		var chosen:Dictionary=_action_record(active_combat_action)
		if chosen.is_empty() or not bool(chosen.get("implemented",true)) or str(chosen.get("kind",""))=="weapon":
			action("Attack")
		else:
			if not game._extended_cast.is_empty():return
			_execute_action_direct(active_combat_action)
		return
	if is_instance_valid(game.targeting_overlay) or is_instance_valid(game.inventory_panel) or game.menu_panel.visible:return
	_execute_chosen_action(active_combat_action)

func _execute_chosen_action(id:String)->void:
	var data:Dictionary=_action_record(id)
	if data.is_empty():
		game._show_combat_notice("Select an available action")
		return
	var mode:String=action_preferences.mode_for(id) if action_preferences!=null else "Instant"
	var kind:String=str(data.get("kind",""))
	var targeted:bool=kind=="weapon" or (kind=="spell" and (str(data.get("target",""))=="enemy" or bool(data.get("area",false))))
	if mode in ["Hold","Tactical"] and targeted:
		game._begin_combat_targeting(id,mode,data)
	else:
		_execute_action_direct(id)

## Toggle actions (Divine Smite) arm or disarm instead of becoming the active attack.
func _toggle_action(id:String)->void:
	if id=="Divine Smite":game.player_combat.toggle_divine_smite()

func _execute_action_direct(id:String)->void:
	var data:Dictionary=_action_record(id)
	if data.is_empty() or not bool(data.get("implemented",true)):return
	match str(data.get("kind","")):
		"toggle":
			_toggle_action(id)
		"weapon":
			game._attack_once()
		"monk","shifter":
			game._shift_command(id)
		"racial":
			preload("res://racial_powers.gd").use(game,id)
		"fighter":
			preload("res://fighter_features.gd").use(game,id)
		"artificer":
			preload("res://artificer_features.gd").use(game,id)
		"oath":
			preload("res://paladin_oath.gd").use(game,id)
		"second":
			preload("res://second_level_spells.gd").use(game,id)
		"school":
			preload("res://wizard_school.gd").use(game,id)
		"general":
			game._use_general_ability(id)
		"spell":
			var detail:Dictionary=game.CLASS_CASTING.SPELLS.detail(id)
			if game.CLASS_CASTING.is_ground_spell(id):
				# Instant AoE lands at the currently locked/nearest target,
				# never at a guessed position if none is visible.
				var target:CharacterBody3D=game._selected_enemy(float(detail.get("range",0))*game.FOOT)
				if not is_instance_valid(target):
					game._show_combat_notice("No visible target in range")
					return
				game.pending_ground_spell=id
				game._aim_ground_spell(Vector2.ZERO,target.global_position)
			elif id in ["Burning Hands","Thunderwave"]:
				var target:CharacterBody3D=game._selected_enemy(15.0*game.FOOT)
				var direction=game._spell_direction(target.global_position) if is_instance_valid(target) else Vector2.ZERO
				game._cast_class_spell(id,"",direction)
			elif id=="Magic Missile" and not game.pc_mode:
				_launch_magic_missile()
			elif id in ["Shield","Magic Missile","Bane","Acid Splash","Create or Destroy Water","Thaumaturgy","Chromatic Orb","Command"]:
				# Reuse existing resolver/choice dialogs rather than bypassing
				# spell-specific mechanics or material requirements.
				game._dispatch_book_spell(id)
			elif id=="Sacred Flame":
				var reach:float=float(detail.get("range",60))*game.FOOT
				var target:CharacterBody3D=game._selected_enemy(reach)
				if not is_instance_valid(target):
					game._show_combat_notice("Sacred Flame: aim at an enemy within 60 feet")
					return
				game._cast_sacred_flame_at(target)
			else:
				game._cast_class_spell(id)

## Phone attack button: every dart flies at the current target, no pop-up.
func _launch_magic_missile()->void:
	var blocker:String=game._cast_blocker("Magic Missile")
	var target:CharacterBody3D=game._selected_enemy(120.0*game.FOOT)
	if blocker!="" or not is_instance_valid(target):
		game._show_combat_notice(blocker if blocker!="" else "Magic Missile: no visible target in range")
		return
	game.missile_targets.clear()
	for dart in 2+maxi(1,game._spell_slot_level("Magic Missile")):
		game._assign_magic_missile(target)

func hud_action(name: String):
	if name=="Mute":
		ForestLoading.toggle_mute()
		return
	if is_instance_valid(game.inventory_panel): return
	if (game.menu_panel.visible or (is_instance_valid(_pc_pause) and _pc_pause.visible)) and name != "Menu": return
	if name=="Sacred Flame" and game.testing_branch_room:
		_execute_active_action()
		return
	if name == "Menu":
		_set_pause_visible(not (_pc_pause.visible if game.pc_mode and is_instance_valid(_pc_pause) else game.menu_panel.visible))
	elif name == "Attack": _execute_active_action()
	elif name == "Active Attack":
		# On a phone this icon switches actions; the Attack button uses them.
		if game.pc_mode:_execute_active_action()
		else:open_quick_actions()
	elif name == "Abilities":
		if game.pending_ground_spell!="":game._cancel_ground_spell()
		game._open_general_abilities()
	elif name == "Racial": game._open_racial_abilities()
	elif name == "Speed": game._apply_gameplay_speed(game.world_clock.speed%3+1)
	elif name == "Lock":
		game.lock_enabled = not game.lock_enabled
		if not game.lock_enabled:
			game.locked_target = null
		game._refresh_target()
		game.hud.toggles["Lock"] = game.lock_enabled
		game.hud.queue_redraw()
	elif name == "A":
		game.auto_attack_enabled = not game.auto_attack_enabled
		game.hud.toggles["A"] = game.auto_attack_enabled
		game.hud.queue_redraw()
	elif name == "Tactical Strike":
		if not is_instance_valid(game.targeting_overlay):
			var id:String=active_combat_action
			var record:Dictionary=_action_record(id)
			var targeted:bool=str(record.get("kind",""))=="weapon" or (str(record.get("kind",""))=="spell" and (str(record.get("target",""))=="enemy" or bool(record.get("area",false))))
			if not targeted:
				for item in _action_definitions():
					if not bool(item.get("implemented",true)):continue
					var kind:String=str(item.get("kind",""))
					if kind=="weapon" or (kind=="spell" and (str(item.get("target",""))=="enemy" or bool(item.get("area",false)))):
						id=str(item.get("id",""))
						record=item
						break
			if id!="" and not record.is_empty():
				game._begin_combat_targeting(id,"Mobile",record)
	elif name == "Camera View":
		if not game.pc_mode and is_instance_valid(game.camera):
			game.set_first_person(not game.first_person)
	elif name == "Zoom In" or name == "Zoom Out":
		if not game.pc_mode and is_instance_valid(game.camera) and not game.first_person:
			game.camera_ortho_size=clampf(game.camera_ortho_size+(-1.5 if name=="Zoom In" else 1.5),6.0,24.0)
			game.camera.size=game.camera_ortho_size
			game._save_camera_preferences()
	elif name == "Jump": action("Jump")
	elif name == "Crouch":
		game.manual_crouch=not game.manual_crouch
		game._sync_crouch_stance()
	elif name == "Loot": game._search_nearest_corpse()
	elif name == "Inventory": game.toggle_inventory()
	elif name == "Pause":
		_set_pause_visible(true)
	else:
		var notice= AcceptDialog.new()
		notice.dialog_text = name + " is not yet migrated."
		game.hud.add_child(notice)
		notice.confirmed.connect(notice.queue_free)
		notice.canceled.connect(notice.queue_free)
		notice.popup_centered()

func toggle_angle():
	game.camera_angle = 75.0 if game.camera_angle == 60.0 else 60.0
	game._save_camera_preferences()
	game.angle_button.text = "Camera: %d┬░" % int(game.camera_angle)

func action(title: String):
	if title == "Attack" and not game._extended_cast.is_empty(): return
	if title == "Run": game.running = not game.running
	elif title == "Turn": game.yaw += PI/4
	elif title == "Jump":
		if game.jump_cooldown <= 0.0 and game.player.is_on_floor() and game.CONDITIONS.can_move(game.player_conditions) and game.player_stand_left<=0.0:
			game.jump_cooldown = game.TEST_JUMP_COOLDOWN_SECONDS
			game.jump_animation_left = 0.65
			game.empowered_jump_in_flight=game.class_effect_active("Jump")
			game.player.velocity.y=game.JUMP_VELOCITY*(sqrt(3.0) if game.empowered_jump_in_flight else 1.0)
	elif title == "Attack":
		game._attack_once()
