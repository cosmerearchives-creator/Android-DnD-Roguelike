extends Node
## Extracted world responsibility: spell_targeting. Existing gameplay behavior preserved.
var game:Node3D
var missile_targets:Array[CharacterBody3D]=[]
var bane_targets:Array[CharacterBody3D]=[]
var pending_ground_spell:=""
var water_ground_mode:=""
var _spell_aim_point: Variant = null

func _ready()->void:
	game=get_parent()

func _magic_missile_targets(range_ft:float=120.0)->Array[CharacterBody3D]:
	var eligible:Array[CharacterBody3D]=[]
	for mob in game.enemies.mobs:
		var target:CharacterBody3D=mob.body
		if game.enemies.target_is_alive(target) and game.enemies.flat_distance(game.player.global_position,target.global_position)<=range_ft*game.FOOT and game._player_can_see(target) and game._can_attack_target(target):
			eligible.append(target)
	return eligible

func _acid_target_eligible(target:CharacterBody3D)->bool:
	return game.enemies.target_is_alive(target) and game.enemies.flat_distance(game.player.global_position,target.global_position)<=60.0*game.FOOT and game._player_can_see(target)

func _begin_acid_splash()->void:
	var first=game._selected_enemy(60.0*game.FOOT)
	if not _acid_target_eligible(first):return
	for child in game._abilities_list.get_children():
		game._abilities_list.remove_child(child)
		child.queue_free()
	var solo=Button.new()
	solo.text="Cast at selected target"
	solo.pressed.connect(_cast_acid_splash.bind(first,null))
	game._abilities_list.add_child(solo)
	var index=0
	for mob in game.enemies.mobs:
		var second:CharacterBody3D=mob.body
		if first==second or not _acid_target_eligible(second):continue
		if first.global_position.distance_to(second.global_position)>5.0*game.FOOT:continue
		index+=1
		var pair=Button.new()
		pair.text="Also target %s %d" % [str(mob.kind),index]
		pair.pressed.connect(_cast_acid_splash.bind(first,second))
		game._abilities_list.add_child(pair)
	var cancel=Button.new()
	cancel.text="Cancel"
	cancel.pressed.connect(game._open_class_spells)
	game._abilities_list.add_child(cancel)

func _cast_acid_splash(first:CharacterBody3D,second:CharacterBody3D)->void:
	if game._cast_blocker("Acid Splash")!="" or not _acid_target_eligible(first) or not game._can_attack_target(first):return
	if second!=null:
		if second==first or not _acid_target_eligible(second) or not game._can_attack_target(second):return
		if first.global_position.distance_to(second.global_position)>5.0*game.FOOT:return
	game._spend_primary_action()
	game.last_action_spell_level=0
	game.class_spell_effects.erase("Sanctuary")
	var strike=game.CLASS_CASTING.strike_profile(game._hero_class,game.player_character.get("scores",{}),"Acid Splash",0,int(game.player_character.get("level",1)))
	strike["shared_damage"]=game.COMBAT.damage_roll(game.rng,strike)
	var first_result:Dictionary=game.enemies.damage_target(first,strike)
	var total=int(first_result.damage)
	if second!=null:
		var second_result:Dictionary=game.enemies.damage_target(second,strike)
		total+=int(second_result.damage)
	game._play_cantrip_visual("Acid Splash",first)
	if is_instance_valid(second):game._play_cantrip_visual("Acid Splash",second)
	game._reveal_attack_noise()
	game._show_combat_notice("Acid Splash dealt %d damage" % total)
	game._save_combat_status()
	game._abilities_popup.hide()

func _begin_bane()->void:
	bane_targets.clear()
	_show_magic_missile_targets(true)

func _assign_bane(target:CharacterBody3D)->void:
	if target not in _magic_missile_targets(30.0) or target in bane_targets or bane_targets.size() >= 2 + maxi(1, game._spell_slot_level("Bane")):return
	bane_targets.append(target)
	_show_magic_missile_targets(true)

func _cast_bane()->void:
	if bane_targets.is_empty() or game._cast_blocker("Bane")!="":return
	var eligible=_magic_missile_targets(30.0)
	for target in bane_targets:
		if target not in eligible:return
	var level= game._spend_casting_slot("Bane")
	if level == 0: return
	game._spend_primary_action()
	game.last_action_spell_level=level
	var dc=game.CLASS_CASTING.save_dc(game._hero_class,game.player_character.get("scores",{}))
	game.start_concentration("Bane",60.0)
	var afflicted:Array[int]=[]
	for target in bane_targets:
		game._play_cantrip_visual("Bane",target)
		if not game.enemies._mob_saves_against_spell(game.enemies.mob_for_target(target),"CHA",dc):
			afflicted.append(target.get_instance_id())
	game.player_concentration["bane_targets"]=afflicted
	game.class_spell_effects.erase("Sanctuary")
	game._reveal_attack_noise()
	game._show_combat_notice("Bane affected %d creatures" % afflicted.size())
	game._save_combat_status()
	game._abilities_popup.hide()

func _begin_magic_missile()->void:
	missile_targets.clear()
	_show_magic_missile_targets()

func _show_magic_missile_targets(bane:bool=false)->void:
	for child in game._abilities_list.get_children():
		game._abilities_list.remove_child(child)
		child.queue_free()
	var title=Label.new()
	var limit= 2 + maxi(1, game._spell_slot_level("Bane" if bane else "Magic Missile"))
	title.text = "Bane targets (%d/%d)" % [bane_targets.size(), limit] if bane else "Assign missile %d of %d" % [missile_targets.size() + 1, limit]
	game._abilities_list.add_child(title)
	var scroll=ScrollContainer.new()
	scroll.custom_minimum_size=Vector2(320,240)
	game._abilities_list.add_child(scroll)
	var list=VBoxContainer.new()
	list.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	scroll.add_child(list)
	var targets=_magic_missile_targets(30.0 if bane else 120.0)
	for i in targets.size():
		var target=targets[i]
		var details:Dictionary=game.enemies.get_target_stats(target)
		var button=Button.new()
		var distance:float=game.enemies.flat_distance(game.player.global_position,target.global_position)/game.FOOT
		button.text="%d. %s (%d ft, %d assigned)" % [i+1,str(details.kind),roundi(distance),bane_targets.count(target) if bane else missile_targets.count(target)]
		if bane:
			button.disabled=target in bane_targets or bane_targets.size() >= 2 + maxi(1, game._spell_slot_level("Bane"))
			if target in bane_targets:button.text+=" (selected)"
			button.pressed.connect(_assign_bane.bind(target))
		else:button.pressed.connect(_assign_magic_missile.bind(target))
		list.add_child(button)
	if bane:
		var confirm=Button.new()
		confirm.text="Cast Bane"
		confirm.disabled=bane_targets.is_empty()
		confirm.pressed.connect(_cast_bane)
		game._abilities_list.add_child(confirm)
	var back=Button.new()
	back.text="Cancel"
	back.pressed.connect(game._open_class_spells)
	game._abilities_list.add_child(back)

func _assign_magic_missile(target:CharacterBody3D)->void:
	if target not in _magic_missile_targets():return
	missile_targets.append(target)
	if missile_targets.size() < 2 + maxi(1, game._spell_slot_level("Magic Missile")):
		_show_magic_missile_targets()
		return
	var eligible=_magic_missile_targets()
	for selected in missile_targets:
		if selected not in eligible:
			game._show_combat_notice("A missile target is no longer available")
			_begin_magic_missile()
			return
	if not game._cast_blocker("Magic Missile").is_empty():return
	var level= game._spend_casting_slot("Magic Missile")
	if level == 0: return
	game._spend_primary_action()
	game.last_action_spell_level=level
	game.class_spell_effects.erase("Sanctuary")
	var missile_damage=game.rng.randi_range(1,4)+1
	var unique:Array[CharacterBody3D]=[]
	for selected in missile_targets:
		if selected not in unique:unique.append(selected)
	for selected in unique:
		game._play_cantrip_visual("Magic Missile",selected)
		game.enemies.damage_target(selected,{"automatic_hit":true,"shared_damage":missile_damage*missile_targets.count(selected),"attack_type":"force","melee":false})
	missile_targets.clear()
	game._reveal_attack_noise()
	game._show_combat_notice("Magic Missile cast")
	game._save_combat_status()
	game._abilities_popup.hide()

func _begin_ground_spell(spell:String)->void:
	var reason=game._cast_blocker(spell)
	if reason!="":
		game._show_combat_notice(reason)
		return
	pending_ground_spell=spell
	_spell_aim_point = null
	game._abilities_popup.hide()
	game._sync_pc_mouse_mode()
	if spell in ["Burning Hands", "Thunderwave"]:
		var locked= game._selected_enemy(15.0 * game.FOOT)
		if is_instance_valid(locked): game._preview_spell_point(locked.global_position)
	var instruction= "Move to aim, then click to cast." if game.pc_mode else "Tap to aim. Tap the same area again to cast."
	game._show_combat_notice("%s  %s" % [spell, instruction])

func _cancel_ground_spell()->void:
	pending_ground_spell=""
	_spell_aim_point = null
	game.spell_visuals.clear_preview()
	game._sync_pc_mouse_mode()

func _spell_point_is_valid(spell: String, point: Vector3) -> bool:
	var directional= spell in ["Burning Hands", "Thunderwave"]
	if directional: return Vector2(point.x - game.player.global_position.x, point.z - game.player.global_position.z).length() > 0.1
	var feet= float(game.CLASS_CASTING.SPELLS.detail(spell).range)
	if game.player.global_position.distance_to(point) > feet * game.FOOT: return false
	var cover= PhysicsRayQueryParameters3D.create(game.player.global_position + Vector3.UP, point + Vector3.UP * 0.05)
	cover.exclude = [game.player.get_rid()]
	cover.collision_mask=1
	return game.get_world_3d().direct_space_state.intersect_ray(cover).is_empty()

func _spell_ground_point(screen_position: Vector2) -> Variant:
	var origin=game.camera.project_ray_origin(screen_position)
	var direction=game.camera.project_ray_normal(screen_position)
	var ray=PhysicsRayQueryParameters3D.create(origin,origin+direction*180.0)
	ray.exclude=[game.player.get_rid()]
	ray.collision_mask=1
	var hit=game.get_world_3d().direct_space_state.intersect_ray(ray)
	if hit.is_empty() or (hit.normal as Vector3).dot(Vector3.UP)<0.6: return null
	return hit.position

func _spell_direction(point: Vector3) -> Vector2:
	var offset= point - game.player.global_position
	return Vector2(offset.x, offset.z).normalized()

func _aim_ground_spell(screen_position: Vector2, forced_point:Variant=null) -> void:
	var point: Variant = forced_point if forced_point is Vector3 else _spell_ground_point(screen_position)
	if not point is Vector3 or not _spell_point_is_valid(pending_ground_spell, point):
		game._show_combat_notice("Choose a clear point in range")
		return
	if not game.pc_mode and (not _spell_aim_point is Vector3 or _spell_aim_point.distance_to(point) > game.FOOT * 3.0):
		game._preview_spell_point(point)
		return
	var spell= pending_ground_spell
	if spell in ["Burning Hands", "Thunderwave"]:
		_cancel_ground_spell()
		game._cast_class_spell(spell, "", _spell_direction(point))
		return
	var reason=game._cast_blocker(spell)
	if reason!="":
		_cancel_ground_spell()
		game._show_combat_notice(reason)
		return
	var cantrip=bool(game.CLASS_CASTING.SPELLS.detail(spell).get("cantrip",false))
	var level= 0 if cantrip else game._spend_casting_slot(spell)
	if not cantrip and level == 0: return
	_cancel_ground_spell()
	game._spend_primary_action()
	game.last_action_spell_level=level
	game._play_spell_area_visual(spell,point)
	if spell=="Sleep":
		var pool=game.COMBAT.damage_roll(game.rng,{"damage_dice":5 + 2 * maxi(0, level - 1),"damage_sides":8})
		game._resolve_sleep(point,pool)
	elif spell=="Grease":
		game._create_grease(point,game.CLASS_CASTING.save_dc(game._hero_class,game.player_character.get("scores",{})))
	elif spell=="Fog Cloud":
		game._cast_fog_cloud(point, level)
	elif spell=="Faerie Fire":
		game._cast_faerie_fire(point)
	elif spell=="Create or Destroy Water":
		game._apply_water_area(point, level)
	elif spell=="Thaumaturgy":game._thaumaturgy_sound(point)
	game._save_combat_status()
	game._update_combat_hud()

func _spell_choice_menu(options:Array,handler:Callable)->void:
	for child in game._abilities_list.get_children():
		game._abilities_list.remove_child(child)
		child.queue_free()
	for choice in options:
		var option=Button.new()
		option.text=str(choice)
		option.pressed.connect(handler.bind(str(choice)))
		game._abilities_list.add_child(option)
	var cancel=Button.new()
	cancel.text="Cancel"
	cancel.pressed.connect(game._open_class_spells)
	game._abilities_list.add_child(cancel)

func _open_water_spell()->void:
	_spell_choice_menu(["Fill waterskin","Empty waterskin","Rain on area","Clear fog in area"],_choose_water_spell)

func _choose_water_spell(mode:String)->void:
	if game._cast_blocker("Create or Destroy Water")!="":return
	if mode in ["Rain on area","Clear fog in area"]:
		water_ground_mode=mode
		_begin_ground_spell("Create or Destroy Water")
		return
	if game.INVENTORY.new().count_of("waterskin")==0:
		game._show_combat_notice("A waterskin is needed")
		return
	var fill=mode=="Fill waterskin"
	var amount=float(game.rest_state.get("water_storage",0.0))
	if (fill and amount>=0.5) or (not fill and amount<=0.0):
		game._show_combat_notice("Waterskin already full" if fill else "Waterskin already empty")
		return
	var level= game._spend_casting_slot("Create or Destroy Water")
	if level == 0: return
	game._spend_primary_action()
	game.last_action_spell_level=level
	game.rest_state["water_storage"]=0.5 if fill else 0.0
	game._persist_rest_state()
	game._save_combat_status()
	game._abilities_popup.hide()
	game._show_combat_notice("Waterskin filled" if fill else "Waterskin emptied")

func _open_thaumaturgy()->void:
	_spell_choice_menu(["Booming Voice","Flicker Flames","Harmless Tremor","Thunderclap"],_cast_thaumaturgy_choice)

func _cast_thaumaturgy_choice(mode:String)->void:
	if game._cast_blocker("Thaumaturgy")!="":return
	if mode=="Thunderclap":
		_begin_ground_spell("Thaumaturgy")
		return
	var fire=game._loaded_campfire()
	if mode=="Flicker Flames" and (not is_instance_valid(fire) or fire.extinguished or game.player.global_position.distance_to(fire.global_position)>30.0*game.FOOT):
		game._show_combat_notice("No lit campfire within 30 feet")
		return
	game._spend_primary_action()
	game._play_cantrip_visual("Thaumaturgy")
	game.last_action_spell_level=0
	if mode=="Flicker Flames":
		fire.thaumaturgy_left=60.0
		game._show_combat_notice("Thaumaturgy: the flames flicker")
	elif mode=="Harmless Tremor":
		game.class_spell_effects["Harmless Tremor"]=60.0
		game._show_combat_notice("Thaumaturgy: the ground trembles")
	else:
		game.class_spell_effects["Booming Voice"]=60.0
		game.enemies.register_player_noise("booming_voice")
		game._show_combat_notice("Thaumaturgy: your voice booms")
	game._save_combat_status()
	game._abilities_popup.hide()

func _open_command()->void:
	if game._cast_blocker("Command")!="":return
	for child in game._abilities_list.get_children():
		game._abilities_list.remove_child(child)
		child.queue_free()
	for command in game.CLASS_CASTING.COMMANDS:
		var option=Button.new()
		option.text=str(command)
		option.pressed.connect(_target_command.bind(str(command)))
		game._abilities_list.add_child(option)
	var cancel=Button.new()
	cancel.text="Cancel"
	cancel.pressed.connect(game._open_class_spells)
	game._abilities_list.add_child(cancel)

func _target_command(word: String) -> void:
	if game._spell_slot_level("Command") <= 1:
		game._cast_class_spell("Command", word)
		return
	var targets: Array[CharacterBody3D] = []
	var locked= game._selected_enemy(60.0 * game.FOOT)
	if locked in _magic_missile_targets(60.0): targets.append(locked)
	_show_command_targets(word, targets)

func _show_command_targets(word: String, selected: Array[CharacterBody3D]) -> void:
	for child in game._abilities_list.get_children():
		game._abilities_list.remove_child(child)
		child.queue_free()
	var limit= game._spell_slot_level("Command")
	var title= Label.new()
	title.text = "Command: %s (%d/%d)" % [word, selected.size(), limit]
	game._abilities_list.add_child(title)
	for target in _magic_missile_targets(60.0):
		var button= CheckButton.new()
		var stats: Dictionary = game.enemies.get_target_stats(target)
		button.text = "%s (%d ft)" % [str(stats.kind), roundi(game.player.global_position.distance_to(target.global_position) / game.FOOT)]
		button.button_pressed = target in selected
		button.disabled = not button.button_pressed and (selected.size() >= limit or not _command_target_near(selected, target))
		button.toggled.connect(func(active: bool):
			if active: selected.append(target)
			else: selected.erase(target)
			_show_command_targets(word, selected))
		game._abilities_list.add_child(button)
	var cast= Button.new()
	cast.text = "Cast Command"
	cast.disabled = selected.is_empty()
	cast.pressed.connect(_cast_command_targets.bind(word, selected))
	game._abilities_list.add_child(cast)
	var cancel= Button.new()
	cancel.text = "Cancel"
	cancel.pressed.connect(game._open_class_spells)
	game._abilities_list.add_child(cancel)

func _command_target_near(selected: Array[CharacterBody3D], target: CharacterBody3D) -> bool:
	for other in selected:
		if not is_instance_valid(other) or other.global_position.distance_to(target.global_position) > 30.0 * game.FOOT:
			return false
	return true

func _cast_command_targets(word: String, selected: Array[CharacterBody3D]) -> void:
	if selected.is_empty() or selected.size() > game._spell_slot_level("Command") or not game._cast_blocker("Command").is_empty():
		return
	var eligible= _magic_missile_targets(60.0)
	for target in selected:
		if target not in eligible or not _command_target_near(selected, target): return
	var level= game._spend_casting_slot("Command")
	if level == 0: return
	game._spend_primary_action()
	game.last_action_spell_level = level
	var dc= game.CLASS_CASTING.save_dc(game._hero_class, game.player_character.get("scores", {}))
	var affected= 0
	for target in selected:
		game._play_cantrip_visual("Command",target)
		affected += int(game.enemies.command_target(target, word, dc))
	game.class_spell_effects.erase("Sanctuary")
	game._reveal_attack_noise()
	game._show_combat_notice("Command affected %d creatures" % affected)
	game._save_combat_status()
	game._abilities_popup.hide()

func _open_chromatic_orb()->void:
	if game._cast_blocker("Chromatic Orb")!="":return
	for child in game._abilities_list.get_children():
		game._abilities_list.remove_child(child)
		child.queue_free()
	var heading=Label.new()
	heading.text="Chromatic Orb damage type"
	game._abilities_list.add_child(heading)
	for kind in game.CLASS_CASTING.ORB_DAMAGE_TYPES:
		var option=Button.new()
		option.text=str(kind).capitalize()
		option.pressed.connect(game._cast_class_spell.bind("Chromatic Orb",str(kind)))
		game._abilities_list.add_child(option)
	var cancel=Button.new()
	cancel.text="Cancel"
	cancel.pressed.connect(game._open_class_spells)
	game._abilities_list.add_child(cancel)
