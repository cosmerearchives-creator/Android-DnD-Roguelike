extends Node
## Extracted world responsibility: spellbook. Existing gameplay behavior preserved.
var game:Node3D
var _spell_hotbar: Array[String] = ["", "", "", ""]
var _spell_hotbar_keys: Array[int] = [KEY_1, KEY_2, KEY_3, KEY_4]
var _spell_slot_mode := 0
var _manual_level := 0
var _manual_spell := ""
var _ritual_pending := false
var _extended_cast: Dictionary = {}

func _ready()->void:
	game=get_parent()

func _open_class_spells()->void:
	for child in game._abilities_list.get_children():
		game._abilities_list.remove_child(child)
		child.queue_free()
	var title=Label.new()
	title.text="Spellbook  |  Mana %d/%d" % [game.CLASS_CASTING.remaining(game.rest_state,game.CLASS_CASTING.MANA),
		int(game.rest_state.get("resources",{}).get(game.CLASS_CASTING.MANA,{}).get("max",2))]
	game._abilities_list.add_child(title)
	_manual_spell = ""
	_manual_level = 0
	var slot_mode= OptionButton.new()
	for choice: String in game.CLASS_CASTING.SLOT_SELECTION: slot_mode.add_item(choice)
	slot_mode.select(_spell_slot_mode)
	slot_mode.item_selected.connect(func(selected: int):
		_spell_slot_mode = selected
		game._save_combat_status())
	game._abilities_list.add_child(slot_mode)
	var available= game.CLASS_CASTING.available_spells(game._hero_class, game.player_character)
	_show_spell_hotbar(available)
	for name in available:
		var spell=str(name)
		var button=Button.new()
		if spell=="Shield":
			button.text = "Shield Reaction Settings"
			button.pressed.connect(_show_reaction_settings)
			game._abilities_list.add_child(button)
			continue
		var reason=_cast_blocker(spell)
		button.text=spell if reason.is_empty() else spell+" — "+reason
		button.disabled=not reason.is_empty()
		button.pressed.connect(_select_book_spell.bind(spell))
		game._abilities_list.add_child(button)
	# Old spellbook/prepared lists are retained for save migration only;
	# all class-level-eligible spells are already in 'available'.
	for name in game.CLASS_CASTING.ritual_spells(game._hero_class, game.player_character):
		var spell= str(name)
		var ritual= Button.new()
		ritual.text = spell + " ritual (10 min + 1 action)"
		ritual.disabled = not _cast_blocker(spell, true).is_empty()
		ritual.pressed.connect(_confirm_spell_ritual.bind(spell))
		game._abilities_list.add_child(ritual)
	var back=Button.new()
	back.text="Back"
	back.pressed.connect(game._open_general_abilities)
	game._abilities_list.add_child(back)

func _show_reaction_settings() -> void:
	for child in game._abilities_list.get_children():
		game._abilities_list.remove_child(child)
		child.queue_free()
	var title= Label.new()
	title.text = "Automatic Reactions"
	game._abilities_list.add_child(title)
	if game._hero_class=="Cleric" and game.CLASS_CASTING.light_domain(game.player_character):
		var flare=CheckButton.new()
		flare.text="Warding Flare"
		flare.button_pressed=game.auto_warding_flare_armed
		flare.toggled.connect(func(enabled:bool):
			game.auto_warding_flare_armed=enabled
			game._save_combat_status())
		game._abilities_list.add_child(flare)
	var can_shield= "Shield" in game.CLASS_CASTING.available_spells(game._hero_class, game.player_character)
	for reaction: String in game._reaction_priority:
		if reaction == "Shield" and not can_shield: continue
		var row= HBoxContainer.new()
		var toggle= CheckButton.new()
		toggle.text = reaction
		toggle.button_pressed = game.auto_shield_armed if reaction == "Shield" else game._auto_opportunity_armed
		toggle.toggled.connect(func(enabled: bool):
			if reaction == "Shield": game.auto_shield_armed = enabled
			else: game._auto_opportunity_armed = enabled
			game._save_combat_status())
		row.add_child(toggle)
		if can_shield and reaction != game._reaction_priority[0]:
			var promote= Button.new()
			promote.text = "Move Up"
			promote.pressed.connect(func():
				game._reaction_priority.reverse()
				game._save_combat_status()
				_show_reaction_settings())
			row.add_child(promote)
		game._abilities_list.add_child(row)
	var back= Button.new()
	back.text = "Back"
	back.pressed.connect(game._open_general_abilities)
	game._abilities_list.add_child(back)
	if not game._abilities_popup.visible: game._abilities_popup.popup_centered()

func _show_spell_hotbar(available: Array) -> void:
	var title= Label.new()
	title.text = "Spell Hotbar"
	game._abilities_list.add_child(title)
	for index in game.SPELL_HOTBAR_SIZE:
		var row= HBoxContainer.new()
		var assigned= _spell_hotbar[index]
		var cast= Button.new()
		var reason= "Unassigned" if assigned.is_empty() else _cast_blocker(assigned)
		cast.text = "Slot %d" % (index + 1) if assigned.is_empty() else assigned
		cast.tooltip_text = reason
		cast.custom_minimum_size.x = 130
		cast.clip_text = true
		cast.disabled = not reason.is_empty() and assigned != "Shield"
		cast.pressed.connect(_activate_hotbar.bind(index))
		row.add_child(cast)
		var choose= OptionButton.new()
		choose.clip_text = true
		choose.custom_minimum_size.x = 150
		choose.add_item("Assign spell" if assigned.is_empty() else "Clear assignment")
		for spell: String in available:
			choose.add_item(spell)
			if spell == assigned: choose.select(choose.item_count - 1)
		choose.item_selected.connect(func(item: int):
			_assign_spell_hotbar(index, "" if item == 0 else choose.get_item_text(item)))
		row.add_child(choose)
		if game.pc_mode:
			var key_picker= OptionButton.new()
			for code in range(KEY_1, KEY_9 + 1):
				key_picker.add_item(OS.get_keycode_string(code), code)
				if code == _spell_hotbar_keys[index]: key_picker.select(key_picker.item_count - 1)
			key_picker.item_selected.connect(func(item: int):
				var code= key_picker.get_item_id(item)
				var occupied= _spell_hotbar_keys.find(code)
				if occupied >= 0: _spell_hotbar_keys[occupied] = _spell_hotbar_keys[index]
				_spell_hotbar_keys[index] = code
				game._save_combat_status()
				_open_class_spells())
			row.add_child(key_picker)
		game._abilities_list.add_child(row)

func _assign_spell_hotbar(index: int, spell: String) -> void:
	if index < 0 or index >= game.SPELL_HOTBAR_SIZE: return
	if not spell.is_empty() and spell not in game.CLASS_CASTING.available_spells(game._hero_class, game.player_character): return
	_spell_hotbar[index] = spell
	game._save_combat_status()
	if is_instance_valid(game._abilities_list): _open_class_spells()

func _activate_hotbar(index: int) -> void:
	if index < 0 or index >= game.SPELL_HOTBAR_SIZE: return
	var spell= _spell_hotbar[index]
	if spell.is_empty(): return
	if spell == "Shield":
		if spell in game.CLASS_CASTING.available_spells(game._hero_class, game.player_character): _show_reaction_settings()
		return
	var reason= _cast_blocker(spell)
	if not reason.is_empty():
		game._show_combat_notice(reason)
		return
	_select_book_spell(spell)

func _spell_slot_level(spell: String) -> int:
	var levels= game.CLASS_CASTING.available_slot_levels(game._hero_class, game.rest_state)
	if levels.is_empty(): return 0
	if _manual_spell == spell and _manual_level in levels: return _manual_level
	return levels[-1] if _spell_slot_mode == 1 else levels[0]

func _spend_casting_slot(spell: String) -> int:
	var level= _spell_slot_level(spell)
	if level == 0 or not game.CLASS_CASTING.spend_mana(game.rest_state,level):return 0
	game._persist_rest_state()
	_manual_spell = ""
	_manual_level = 0
	preload("res://wizard_school.gd").on_spell_cast(game,spell,level)
	return level

func _select_book_spell(spell: String) -> void:
	_manual_spell = ""
	_manual_level = 0
	var levels= game.CLASS_CASTING.available_slot_levels(game._hero_class, game.rest_state)
	if _spell_slot_mode == 2 and levels.size() > 1 and not bool(game.CLASS_CASTING.SPELLS.detail(spell).get("cantrip", false)):
		if not game._abilities_popup.visible: game._abilities_popup.popup_centered()
		var labels: Array[String] = []
		for level in levels: labels.append("Level %d · %s" % [level, game.CLASS_CASTING.slot_benefit(spell, level)])
		game._spell_choice_menu(labels, func(label: String):
			_manual_spell = spell
			_manual_level = levels[labels.find(label)]
			_dispatch_book_spell(spell))
		return
	_dispatch_book_spell(spell)

func _dispatch_book_spell(spell: String) -> void:
	if game.CLASS_CASTING.SPELLS.extra(spell) or spell == "Minor Illusion":
		_dispatch_row_spell(spell)
		return
	if spell in ["Magic Missile", "Bane", "Command", "Create or Destroy Water", "Thaumaturgy"] and not game._abilities_popup.visible:
		game._abilities_popup.popup_centered()
	match spell:
		"Magic Missile": game._begin_magic_missile()
		"Bane": game._begin_bane()
		"Chromatic Orb": game._open_chromatic_orb()
		"Command": game._open_command()
		"Create or Destroy Water": game._open_water_spell()
		"Thaumaturgy": game._open_thaumaturgy()
		"Acid Splash": game._begin_acid_splash()
		_:
			if game.CLASS_CASTING.is_ground_spell(spell) or spell in ["Thunderwave", "Burning Hands"]:
				game._begin_ground_spell(spell)
			else: game._cast_class_spell(spell)

## Spells with several forms (Enlarge/Reduce, Enhance Ability, Minor Illusion) ask which one first.
func _dispatch_row_spell(spell: String) -> void:
	var forms: Array[String] = []
	for row in game.ACTION_CATALOG.spell_forms(spell, game.player_character, game._hero_class): forms.append(str(row.id))
	var cast := func(id: String):
		if spell == "Minor Illusion": preload("res://wizard_school.gd").use(game, id)
		else: preload("res://second_level_spells.gd").use(game, id)
	if forms.size() < 2:
		game._abilities_popup.hide()
		cast.call(spell)
		return
	if not game._abilities_popup.visible: game._abilities_popup.popup_centered()
	game._spell_choice_menu(forms, func(id: String):
		game._abilities_popup.hide()
		cast.call(id))

func _cast_blocker(spell:String,ritual:bool=false,action_already_spent:=false)->String:
	if game.player_hp<=0:return "Cannot cast"
	if ritual:
		if spell not in game.CLASS_CASTING.ritual_spells(game._hero_class, game.player_character): return "Ritual unavailable"
		if _spell_combat_active(): return "Ritual unavailable during combat"
	elif spell not in game.CLASS_CASTING.available_spells(game._hero_class,game.player_character):return "Spell unavailable at current level"
	if not game.CLASS_CASTING.is_live(spell):return "Effect pending"
	# Steering a spell that is already running is not a new casting.
	if (spell=="Dancing Lights" and game.get_node_or_null("DancingLights")!=null) or (spell=="Spiritual Weapon" and Time.get_ticks_msec()<int(game.get_meta("spiritual_weapon",0))):
		return "" if game.ACTIONS.available(game.player_actions,game.player_conditions,"bonus") else "Action unavailable"
	var detail=game.CLASS_CASTING.SPELLS.detail(spell)
	var cost=game.CLASS_CASTING.action_cost(spell)
	var level:int=game.CLASS_CASTING.SPELLS.spell_level(spell)
	if cost=="bonus" and float(game.player_actions.get("action",0.0))>0.0 and game.last_action_spell_level>0:
		return "Leveled spell already cast"
	if cost=="action" and level>0 and float(game.player_actions.get("bonus",0.0))>0.0 and game.last_bonus_was_spell:
		return "Cantrip only after a bonus spell"
	if not action_already_spent and not _extended_cast.is_empty() and cost == "action": return "Already casting"
	if not action_already_spent and not game.ACTIONS.available(game.player_actions,game.player_conditions,cost):return "Action unavailable"
	if not ritual and cost!="free" and level>0 and (game.CLASS_CASTING.remaining(game.rest_state,game.CLASS_CASTING.MANA)<level or (not bool(detail.get("extra",false)) and _spell_slot_level(spell)==0)):return "Not enough mana"
	if game.testing_branch_room:
		var test_components=game.CLASS_CASTING.component_blocker(spell,_can_speak(),{
			"free_hand":true,"held_focus":false,"displayed_symbol":false,"pouch":false,
			"diamond":false,"holy_water":false})
		if not test_components.is_empty():return test_components
	else:
		var gear=game.INVENTORY.new()
		var main:String=gear.equipped_id("Main Hand")
		var off:String=gear.equipped_id("Off Hand")
		var armor:String=gear.equipped_id("Body")
		if not game.ARMOR.proficient(armor,off=="shield",game._hero_class,game.player_racial_profile.get("armors",[]),str(game.player_character.get("subclass",""))):return "Armor proficiency required"
		if spell=="Mage Armor" and not game.ARMOR.data(armor).is_empty():return "Remove armor first"
		if spell=="Light" and main=="":return "Equip an object to illuminate"
		var components= _spell_component_blocker(spell, gear)
		if not components.is_empty(): return components
	if spell in ["Magic Missile","Bane"]:return "No visible target in range" if game._magic_missile_targets(30.0 if spell=="Bane" else 120.0).is_empty() else ""
	if str(detail.get("target",""))=="enemy":
		var target=game._selected_enemy(float(detail.range)*game.FOOT)
		if not is_instance_valid(target) or not game._player_can_see(target):return "No visible target in range"
	return ""

func _can_speak() -> bool:
	return game.CONDITIONS.can_speak(game.player_conditions) and not preload("res://more_spells.gd").silenced(game, game.player.global_position)

func _spell_component_blocker(spell: String, gear: RefCounted) -> String:
	var main: String = gear.equipped_id("Main Hand")
	var off: String = gear.equipped_id("Off Hand")
	return game.CLASS_CASTING.component_blocker(spell, _can_speak(), {
		"free_hand": main.is_empty() or off.is_empty(),
	})

func _spell_combat_active() -> bool:
	if not is_instance_valid(game.enemies) or not is_instance_valid(game.player): return false
	for mob in game.enemies.mobs:
		var hostile: CharacterBody3D = mob.get("body")
		if not game.enemies.target_is_alive(hostile): continue
		var distance= game.player.global_position.distance_to(hostile.global_position)
		if str(mob.get("awareness", "")) == "detected" and distance <= float(mob.stats.notice_m):
			return true
	return false

func _confirm_spell_ritual(spell: String) -> void:
	if not _cast_blocker(spell, true).is_empty(): return
	var confirm= ConfirmationDialog.new()
	confirm.title = spell + " ritual"
	confirm.dialog_text = "Cast as a ritual? The world advances by 10 minutes and one action."
	confirm.ok_button_text = "Cast Ritual"
	game.add_child(confirm)
	confirm.confirmed.connect(_cast_ritual.bind(spell))
	confirm.popup_hide.connect(confirm.queue_free)
	confirm.popup_centered()

func _cast_detect_magic_ritual() -> void:
	await _cast_ritual("Detect Magic")

func _cast_ritual(spell: String) -> void:
	if _ritual_pending or not _cast_blocker(spell, true).is_empty(): return
	_ritual_pending = true
	game._abilities_popup.hide()
	game.start_concentration(spell + " ritual", 6.0)
	game.play_imported_animation("ritual")
	await game.get_tree().create_timer(0.35, false).timeout
	_ritual_pending = false
	if str(game.player_concentration.get("spell", "")) != spell + " ritual": return
	game.end_concentration()
	if not _cast_blocker(spell, true).is_empty(): return
	game.advance_wait(600.0 + game.ACTIONS.ROUND_SECONDS)
	if game.player_hp<=0: return
	game.start_concentration(spell, 600.0)
	if spell == "Silence":
		preload("res://more_spell_effects.gd").zone(game, spell, game.player.global_position)
		return
	game._play_cantrip_visual(spell)
	game._scan_detect_magic(0.0)
	game._show_combat_notice(spell + " ritual complete")

func _confirm_extended_cast(spell: String, detail: String, aim: Vector2, seconds: float) -> void:
	var in_combat= _spell_combat_active()
	if in_combat and seconds >= 600.0:
		game._show_combat_notice("This spell takes too long to cast in combat.")
		return
	if in_combat:
		_begin_extended_cast(spell, detail, aim, seconds, true)
		return
	var prompt= ConfirmationDialog.new()
	prompt.title = spell
	prompt.dialog_text = "Cast and advance world time by %d seconds?" % ceili(seconds)
	prompt.ok_button_text = "Cast"
	game.add_child(prompt)
	prompt.confirmed.connect(_begin_extended_cast.bind(spell, detail, aim, seconds, false))
	prompt.popup_hide.connect(prompt.queue_free)
	prompt.popup_centered()

func _begin_extended_cast(spell: String, detail: String, aim: Vector2, seconds: float, in_combat: bool) -> void:
	if not _cast_blocker(spell).is_empty() or in_combat != _spell_combat_active(): return
	game._abilities_popup.hide()
	var concentration= "Casting " + spell
	game.start_concentration(concentration)
	_extended_cast = {"name": spell, "detail": detail, "aim": aim, "seconds": seconds,
		"concentration": concentration, "combat": in_combat, "cycles": game.CLASS_CASTING.casting_cycles(seconds), "remaining": 0.0}
	game.play_imported_animation("ritual")
	if in_combat:
		_advance_extended_cast(0.0)
		return
	await game.get_tree().create_timer(0.35, false).timeout
	if _extended_cast.is_empty(): return
	if str(game.player_concentration.get("spell", "")) != concentration or _spell_combat_active():
		_cancel_extended_cast()
		return
	_finish_extended_cast(seconds, false)

func _advance_extended_cast(dt: float) -> void:
	if _extended_cast.is_empty() or not bool(_extended_cast.combat): return
	if str(game.player_concentration.get("spell", "")) != str(_extended_cast.concentration):
		_cancel_extended_cast()
		return
	_extended_cast.remaining = float(_extended_cast.remaining) - dt
	if float(_extended_cast.remaining) > 0.0: return
	if int(_extended_cast.cycles) == 0:
		_finish_extended_cast(0.0, true)
		return
	if not game.ACTIONS.available(game.player_actions, game.player_conditions): return
	game._spend_primary_action()
	_extended_cast.remaining = game.ACTIONS.ROUND_SECONDS
	_extended_cast.cycles = int(_extended_cast.cycles) - 1
	game._show_combat_notice("%s: %d actions remaining" % [_extended_cast.name, _extended_cast.cycles])

func _finish_extended_cast(wait: float, action_already_spent: bool) -> void:
	var cast= _extended_cast
	_extended_cast = {}
	game.end_concentration()
	if wait > 0.0: game.advance_wait(wait)
	if game.player_hp > 0: game._cast_class_spell(cast.name, cast.detail, cast.aim, true, action_already_spent)

func _cancel_extended_cast() -> void:
	if _extended_cast.is_empty(): return
	if str(game.player_concentration.get("spell", "")) == str(_extended_cast.concentration): game.end_concentration()
	_extended_cast.clear()
	game._show_combat_notice("Casting interrupted")
