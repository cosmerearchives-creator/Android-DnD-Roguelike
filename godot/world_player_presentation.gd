extends Node
## Extracted world responsibility: player_presentation. Existing gameplay behavior preserved.
var game:Node3D
var _condition_icons:HBoxContainer
var combat_notice := ""
var combat_notice_left := 0.0
var _last_fitted_clip := ""
var _last_fitted_weapon := ""

func _ready()->void:
	game=get_parent()

func _refresh_condition_icons()->void:
	if not is_instance_valid(_condition_icons):
		return
	for child in _condition_icons.get_children():
		_condition_icons.remove_child(child)
		child.queue_free()
	if game.player_hidden:
		var hidden_label=Button.new()
		hidden_label.text="Hidden"
		hidden_label.tooltip_text="Stealth %d; enemies compare Perception." % game.player_stealth_total
		hidden_label.pressed.connect(func():_show_combat_notice(hidden_label.tooltip_text))
		_condition_icons.add_child(hidden_label)
	for id in game.CONDITIONS.names(game.player_conditions):
		var button=Button.new()
		button.text=id.capitalize()+(" %d" % game.CONDITIONS.exhaustion_level(game.player_conditions) if id=="exhaustion" else "")
		button.tooltip_text=game.CONDITIONS.tooltip(game.player_conditions,id)
		button.custom_minimum_size=Vector2(75,31)
		button.pressed.connect(func():_show_combat_notice(button.tooltip_text.replace("\n"," | ")))
		_condition_icons.add_child(button)
	if not game.player_concentration.is_empty():
		var concentration_button=Button.new()
		concentration_button.text="Focus: "+str(game.player_concentration.get("spell",""))
		concentration_button.tooltip_text="Concentrating; taking damage requires a CON save."
		concentration_button.pressed.connect(func():_show_combat_notice(concentration_button.tooltip_text))
		_condition_icons.add_child(concentration_button)

func _update_active_attack_display()->void:
	if not is_instance_valid(game.hud):return
	var weapon_id:String=game.player_weapon_item if game.active_combat_action=="Weapon Attack" else ""
	game.hud.set_primary_action(game.active_combat_action,weapon_id)

func play_imported_animation(state: String) -> void:
	if game.player_hp<=0:return
	if is_instance_valid(game.origin_source_anim):
		if not is_instance_valid(game.origin_source_anim):return
		var attack_clip=game._original_predefined_attack()
		if state=="attack":
			if not attack_clip.is_empty() and game.origin_source_anim.has_animation(attack_clip):game.origin_source_anim.play(attack_clip)
			return
		# Keep the existing world/camera/action cadence. Reuse ONLY source clips.
		if not attack_clip.is_empty() and game.origin_source_anim.assigned_animation==attack_clip and game.origin_source_anim.is_playing():return
		if state=="idle":
			var idle_clip:String="origin_retarget/Idle_03" if game._is_predefined_gnome() else "runtime_idle/Idle_03" if game._origin_visual_id()==game.SHIFTER_MONK.ID else "Idle_03"
			if not game.origin_source_anim.has_animation(idle_clip):
				game.origin_source_anim.stop()
				return
			if game.origin_source_anim.assigned_animation!=idle_clip or not game.origin_source_anim.is_playing():
				game.origin_source_anim.play(idle_clip)
			return
		var clip="Running" if state=="run" else "Walking"
		if game.origin_source_anim.has_animation(clip) and (game.origin_source_anim.assigned_animation!=clip or not game.origin_source_anim.is_playing()):
			game.origin_source_anim.play(clip)
		return
	var visual= game.player.get_node_or_null("CharacterVisual")
	if visual == null: return
	var animator= visual.get_node_or_null("SharedHumanoidAnimations") as AnimationPlayer
	if animator == null: animator = game.SHARED.attach(visual)
	if animator == null: return
	var clip:String=""
	match state:
		"run":clip="Running"
		"walk":clip=game.SHARED.gameplay_walk_clip(game.MODELS[game.model_index])
		"sneak":clip="Movement_Sneak_01_Standard"
		"jump":clip="Movement_Jump_01_Standard"
		"ritual":clip="Cast_Self_01_Standard"
		"attack":
			clip=game.WEAPONS.attack_clip(game.player_weapon_item)
			if clip=="" or not animator.has_animation(clip):
				clip="Attack_MeleeOneHanded_01_Standard" if game.MODELS[game.model_index]=="female_goblin" else "Attack_MeleeTwoHanded_01_OverheadSmash"
		_:clip=game.WEAPONS.idle_clip(game.player_weapon_item)
	if not animator.has_animation(clip) and state=="idle":clip="Idle"
	if not animator.has_animation(clip): return
	var resource= animator.get_animation(clip)
	# Do not force source attacks into a half-second window. The existing
	# six-second action cycle and 2x/3x cooldown reduction are independent
	# of the authored animation speed (and remain interruptible).
	var speed:float=resource.length / 0.65 if state == "jump" else 1.0
	speed*=game.WEAPONS.animation_rate(visual,game.player_weapon_item,clip)
	# Idle/walk animation may be requested 60 times a second. Saved profile
	# reads and 66/82-bone grip remapping need only run on a clip change.
	if clip != _last_fitted_clip or game.player_weapon_item != _last_fitted_weapon:
		game.WEAPONS.apply_fit(visual,clip)
		_last_fitted_clip = clip
		_last_fitted_weapon = game.player_weapon_item
	var layered=visual.get_node_or_null(game.LAYERED.NODE_NAME) as AnimationTree
	if layered!=null:
		if state in ["attack", "ritual"]:
			game.LAYERED.attack(layered,clip,speed)
		else:
			game.LAYERED.locomote(layered,clip,speed)
		return
	animator.speed_scale=speed
	if animator.assigned_animation == clip and animator.is_playing(): return
	animator.play(clip)

func _show_combat_notice(message: String) -> void:
	combat_notice = message
	combat_notice_left = 1.6
	_update_combat_hud()

func _update_combat_hud() -> void:
	if not is_instance_valid(game.hud): return
	var value= "HP %d/%d%s   AC %d" % [
		game.player_hp,game._effective_player_max_hp(),(" +%d" % game.player_temp_hp if game.player_temp_hp>0 else ""),game._current_player_ac()]
	if game.auto_attack_enabled: value += "   AUTO"
	if game.lock_enabled: value += "   LOCK"
	if game.player_hidden: value += "   HIDDEN"
	if is_instance_valid(game.hud):
		var hp_value:int=game._effective_player_max_hp()
		# The level-one pool has the same 2-point numeric budget pending the
		# global multi-level mana conversion in the subsequent combat overhaul.
		var mana_max:int=int(game.rest_state.get("resources",{}).get(game.CLASS_CASTING.MANA,{}).get("max",2)) if game._hero_class in ["Cleric","Wizard"] else int(game.rest_state.get("resources",{}).get(game.CLASS_CASTING.MANA,{}).get("max",0)) if game._hero_class=="Paladin" else 0
		var mana_now:int=game.CLASS_CASTING.remaining(game.rest_state,game.CLASS_CASTING.FIRST_LEVEL_SLOTS) if mana_max>0 else 0
		if game.testing_branch_room and game.rest_state.get("resources",{}).get(game.CLASS_CASTING.FIRST_LEVEL_SLOTS,{}).is_empty():
			mana_now=2
		var primary:int=1 if game.ACTIONS.available(game.player_actions,game.player_conditions,"action") else 0
		var bonus:int=1 if game.ACTIONS.available(game.player_actions,game.player_conditions,"bonus") else 0
		# Round to tenths so the plates redraw ten times a second while a timer runs.
		var action_left:float=snappedf(float(game.player_actions.get("action",0.0)),0.1)
		var bonus_left:float=snappedf(float(game.player_actions.get("bonus",0.0)),0.1)
		if not is_equal_approx(game.hud.action_left,action_left) or not is_equal_approx(game.hud.bonus_left,bonus_left):
			game.hud.action_left=action_left
			game.hud.bonus_left=bonus_left
			game.hud.queue_redraw()
		if game.hud.hp_current!=game.player_hp or game.hud.hp_max!=hp_value or game.hud.mana_current!=mana_now or game.hud.mana_max!=mana_max or game.hud.action_count!=primary or game.hud.bonus_count!=bonus:
			game.hud.hp_current=game.player_hp
			game.hud.hp_max=hp_value
			game.hud.mana_current=mana_now
			game.hud.mana_max=mana_max
			game.hud.action_count=primary
			game.hud.bonus_count=bonus
			game.hud.queue_redraw()
	if game.hud.combat_status != value or game.hud.combat_notice != combat_notice:
		game.hud.combat_status = value
		game.hud.combat_notice = combat_notice
		game.hud.queue_redraw()
