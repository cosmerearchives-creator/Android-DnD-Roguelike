extends Node
## General/racial ability menus, execution and owned runtime state.
const POTIONS:=preload("res://healing_potions.gd")
var game:Node3D
var divine_sense_left:=0.0
var divine_sense_markers:Dictionary={}
var tinkered_items:Array[String]=[]
var _abilities_popup:PopupPanel
var _abilities_list:VBoxContainer

func _ready()->void:
	game=get_parent()

func _is_player_fighter()->bool:
	return game._hero_class=="Fighter" and bool(game.player_character.get("complete",false))

func _fighter_style()->String:
	# Paladins choose a Fighting Style at level 2: Great Weapon Fighting.
	if game._hero_class=="Paladin" and int(game.player_character.get("level",1))>=2:
		return "Great Weapon Fighting" # chosen for the Paladin; character files default everyone to Defense
	return str(game.player_character.get("fighting_style","Defense")) if _is_player_fighter() else ""

func _second_wind_uses()->int:
	return int(game.rest_state.get("resources",{}).get(game.SECOND_WIND_RESOURCE,{}).get("remaining",0))

func _war_priest_available()->bool:
	return game._hero_class=="Cleric" and not game.CLASS_CASTING.light_domain(game.player_character) and game.player_hp>0 and game.war_priest_followup_left>0.0 and game.CLASS_CASTING.remaining(game.rest_state,game.CLASS_CASTING.WAR_PRIEST)>0 and game.ACTIONS.available(game.player_actions,game.player_conditions,"bonus") and not game.WEAPON_STATS.data(game.player_weapon_item).is_empty()

func _nearby_sleeper()->CharacterBody3D:
	for mob in game.enemies.mobs:
		var body:CharacterBody3D=mob.body
		if not game.enemies.target_is_alive(body) or game.player.global_position.distance_to(body.global_position)>5.0*game.FOOT or game._line_blocked(game.player,body):continue
		for effect in game.CONDITIONS.sources(mob.get("conditions",[]),"unconscious"):
			if str(effect.get("source",""))=="Sleep":return body
	return null

func _general_ability_available(name:String)->bool:
	if name.begins_with(POTIONS.PREFIX):return POTIONS.can_drink(game,POTIONS.id_for_action(name))
	if name=="Sustain Witch Bolt":return game._witch_bolt_connected() and game.ACTIONS.available(game.player_actions,game.player_conditions)
	if name=="Retreat Dash":return game.class_effect_active("Expeditious Retreat") and game.ACTIONS.available(game.player_actions,game.player_conditions,"bonus")
	if name=="Inspect Magical Auras":return game.class_effect_active("Detect Magic") and game.ACTIONS.available(game.player_actions,game.player_conditions)
	if name=="Wake Sleeper":return game.ACTIONS.available(game.player_actions,game.player_conditions) and is_instance_valid(_nearby_sleeper())
	if name=="War Priest":return _war_priest_available()
	if name=="Off-Hand Attack":
		return game.offhand_followup_left>0.0 and game.player_hp>0 and game.ACTIONS.available(game.player_actions,game.player_conditions,"bonus") and game._offhand_weapon()==game.offhand_followup_weapon and is_instance_valid(game._selected_enemy())
	if name=="Second Wind":
		return _is_player_fighter() and game.player_hp>0 and game.player_hp<game._effective_player_max_hp() and _second_wind_uses()>0 and game.ACTIONS.available(game.player_actions,game.player_conditions,"bonus")
	if name=="Release Grapple":
		return is_instance_valid(game.player_grappled_enemy)
	if name=="Stand Up":
		return game.player_stand_left<=0.0 and game.ACTIONS.can_stand(game.player_conditions)
	if name=="Escape Grapple":
		return game.CONDITIONS.has_condition(game.player_conditions,"grappled") and game.ACTIONS.available(game.player_actions,game.player_conditions)
	if name in ["Grapple","Shove","Knock Prone"]:
		return game.ACTIONS.available(game.player_actions,game.player_conditions) and is_instance_valid(game._selected_enemy())
	if name in ["Turn Undead","Radiance of the Dawn"]:
		return game._hero_class=="Cleric" and int(game.player_character.get("level",1))>=2 \
			and (name=="Turn Undead" or game.CLASS_CASTING.light_domain(game.player_character)) \
			and game.CLASS_CASTING.remaining(game.rest_state,game.CLASS_CASTING.CHANNEL_DIVINITY)>0 \
			and game.player_hp>0 and game.ACTIONS.available(game.player_actions,game.player_conditions)
	if name in ["Lay on Hands","Lay on Hands: Neutralize Poison","Healing Hands","Divine Sense",game.TINKERING_LIGHT]:
		if not game.ACTIONS.available(game.player_actions,game.player_conditions):return false
		match name:
			"Lay on Hands":return game._hero_class=="Paladin" and game.player_hp<game._effective_player_max_hp() and game.CLASS_CASTING.remaining(game.rest_state,game.LAY_ON_HANDS)>0
			"Lay on Hands: Neutralize Poison":
				return game._hero_class=="Paladin" and game.CONDITIONS.has_condition(game.player_conditions,"poisoned") and game.CLASS_CASTING.remaining(game.rest_state,game.LAY_ON_HANDS)>=5
			"Healing Hands":
				return str(game.player_character.get("race",""))=="Aasimar" and game.player_hp<game._effective_player_max_hp() and game.CLASS_CASTING.remaining(game.rest_state,game.HEALING_HANDS)>0
			"Divine Sense":return game._hero_class=="Paladin" and game.CLASS_CASTING.remaining(game.rest_state,game.DIVINE_SENSE)>0
			game.TINKERING_LIGHT:
				var gear=game.INVENTORY.new()
				return game._hero_class=="Artificer" and gear.equipped_id("Main Hand")!="" and (gear.count_of("tinker_tools")>0 or gear.count_of("smith_tools")>0)
	if name in ["Cunning Dash","Cunning Disengage","Cunning Hide"]:
		return game._hero_class=="Rogue" and int(game.player_character.get("level",1))>=2 and game.player_hp>0 \
			and game.ACTIONS.available(game.player_actions,game.player_conditions,"bonus") \
			and (name!="Cunning Hide" or game._can_hide_now())
	if name=="Hide":
		return game.ACTIONS.available(game.player_actions,game.player_conditions) and game._can_hide_now()
	return game.ACTIONS.available(game.player_actions,game.player_conditions)

func _open_racial_abilities()->void:
	if not is_instance_valid(_abilities_popup):return
	for child in _abilities_list.get_children():
		_abilities_list.remove_child(child)
		child.queue_free()
	var title=Label.new()
	title.text="Racial Abilities"
	_abilities_list.add_child(title)
	var traits:Array=game.player_racial_profile.get("traits",[])
	if traits.is_empty():
		var empty=Label.new()
		empty.text="No racial features selected."
		_abilities_list.add_child(empty)
	else:
		for feature in traits:
			var line=Label.new()
			line.text=str(feature).replace("_"," ").capitalize()
			_abilities_list.add_child(line)
	var note=Label.new()
	note.text="Passive traits shown; active racial actions are planned for a later phase."
	note.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	_abilities_list.add_child(note)
	_abilities_popup.popup_centered()

func _open_general_abilities()->void:
	if not is_instance_valid(_abilities_popup):
		return
	for child in _abilities_list.get_children():
		_abilities_list.remove_child(child)
		child.queue_free()
	var heading=Label.new()
	heading.text="General Combat Abilities"
	_abilities_list.add_child(heading)
	var abilities:Array=game.ACTIONS.GENERAL.duplicate()
	if is_instance_valid(_nearby_sleeper()):abilities.append("Wake Sleeper")
	if game.class_effect_active("Detect Magic"):abilities.append("Inspect Magical Auras")
	if game.class_effect_active("Witch Bolt"):abilities.append("Sustain Witch Bolt")
	if game.class_effect_active("Expeditious Retreat"):abilities.append("Retreat Dash")
	if _is_player_fighter():abilities.append("Second Wind")
	if game._hero_class=="Cleric" and not game.CLASS_CASTING.light_domain(game.player_character) and bool(game.player_character.get("complete",false)):abilities.append("War Priest")
	if game._hero_class=="Paladin":abilities.append_array(["Lay on Hands","Lay on Hands: Neutralize Poison","Divine Sense"])
	if game._hero_class=="Rogue" and int(game.player_character.get("level",1))>=2:
		abilities.append_array(["Cunning Dash","Cunning Disengage","Cunning Hide"])
	if game._hero_class=="Cleric" and int(game.player_character.get("level",1))>=2:
		abilities.append("Turn Undead")
		if game.CLASS_CASTING.light_domain(game.player_character):abilities.append("Radiance of the Dawn")
	if str(game.player_character.get("race",""))=="Aasimar":abilities.append("Healing Hands")
	if game._hero_class=="Artificer":abilities.append(game.TINKERING_LIGHT)
	if game._offhand_weapon()!="":abilities.append("Off-Hand Attack")
	abilities.append_array(POTIONS.actions(game))
	for name in abilities:
		var item=Button.new()
		item.text=name if name!="Second Wind" else "Second Wind (%d/1)" % _second_wind_uses()
		if name.begins_with(POTIONS.PREFIX):item.text+=" (%d)" % game.INVENTORY.new().count_of(POTIONS.id_for_action(name))
		if name=="Lay on Hands":item.text+=" (%d HP)" % game.CLASS_CASTING.remaining(game.rest_state,game.LAY_ON_HANDS)
		if name=="Divine Sense":item.text+=" (%d uses)" % game.CLASS_CASTING.remaining(game.rest_state,game.DIVINE_SENSE)
		if name in ["Turn Undead","Radiance of the Dawn"]:item.text+=" (Channel Divinity %d/1)" % game.CLASS_CASTING.remaining(game.rest_state,game.CLASS_CASTING.CHANNEL_DIVINITY)
		if name=="War Priest":item.text+=" (%d uses)" % game.CLASS_CASTING.remaining(game.rest_state,game.CLASS_CASTING.WAR_PRIEST)
		item.disabled=not _general_ability_available(name)
		if name in ["Dodge","Dash","Disengage"]:
			item.text+="  (%ds active)" % ceili(float(game.player_actions.get(name.to_lower(),0.0))) if float(game.player_actions.get(name.to_lower(),0.0))>0.0 else ""
		item.pressed.connect(_use_general_ability.bind(name))
		_abilities_list.add_child(item)
	if not game.CLASS_CASTING.available_spells(game._hero_class,game.player_character).is_empty() and bool(game.player_character.get("complete",false)):
		var spells=Button.new()
		spells.text="Spells"
		spells.pressed.connect(game._open_class_spells)
		_abilities_list.add_child(spells)
	if not game._extended_cast.is_empty():
		var cancel= Button.new()
		cancel.text = "Cancel Casting"
		cancel.pressed.connect(func():
			game._cancel_extended_cast()
			_abilities_popup.hide())
		_abilities_list.add_child(cancel)
	var reactions= Button.new()
	reactions.text = "Reaction Settings"
	reactions.pressed.connect(game._show_reaction_settings)
	_abilities_list.add_child(reactions)
	var cooldown=Label.new()
	cooldown.text="Action: %ds | Bonus: %ds | Reaction: %ds" % [
		ceili(float(game.player_actions.get("action",0.0))),
		ceili(float(game.player_actions.get("bonus",0.0))),
		ceili(float(game.player_actions.get("reaction",0.0)))]
	_abilities_list.add_child(cooldown)
	_abilities_popup.popup_centered()

func try_warding_flare(target:CharacterBody3D,already_disadvantaged:bool,blind_immune:bool)->bool:
	if not game.auto_warding_flare_armed or game._hero_class!="Cleric" or not game.CLASS_CASTING.light_domain(game.player_character):
		return false
	if already_disadvantaged or blind_immune or game.player_hp<=0 or not is_instance_valid(target):
		return false
	if game.enemies.flat_distance(target.global_position,game.player.global_position)>30.0*game.FOOT or not game._player_can_see(target):
		return false
	if not game.ACTIONS.available(game.player_actions,game.player_conditions,"reaction") or not game.REST.spend_resource(game.rest_state,game.CLASS_CASTING.WARDING_FLARE):
		return false
	game.player_actions=game.ACTIONS.spend(game.player_actions,"reaction")
	game._show_combat_notice("Warding Flare")
	game._save_combat_status()
	return true

func _heal_with_lay_on_hands(requested:int)->void:
	if not _general_ability_available("Lay on Hands"):return
	var amount=mini(requested,mini(game._effective_player_max_hp()-game.player_hp,game.CLASS_CASTING.remaining(game.rest_state,game.LAY_ON_HANDS)))
	if amount<=0:return
	for point in amount:
		game.REST.spend_resource(game.rest_state,game.LAY_ON_HANDS)
	game.player_hp+=amount
	game._spend_primary_action()
	game._show_combat_notice("Lay on Hands restored %d HP" % amount)
	game._save_combat_status()
	game._update_combat_hud()

func _use_divine_sense()->void:
	if not game.REST.spend_resource(game.rest_state,game.DIVINE_SENSE):return
	game._spend_primary_action()
	divine_sense_left=2.0*game.ACTIONS.ROUND_SECONDS
	_update_divine_sense(0.0)
	game._show_combat_notice("Divine Sense: %d creatures sensed" % divine_sense_markers.size())

func _update_divine_sense(dt:float)->void:
	# Detect Evil and Good reads six kinds of creature within 30 ft, through walls.
	var detecting:bool=str(game.player_concentration.get("spell",""))=="Detect Evil and Good"
	if divine_sense_left<=0.0 and not detecting and divine_sense_markers.is_empty():return
	divine_sense_left=maxf(0.0,divine_sense_left-dt)
	var visible_targets:Dictionary={}
	if (divine_sense_left>0.0 or detecting) and is_instance_valid(game.enemies):
		var colors:Dictionary={"celestial":Color.GOLD,"fiend":Color.RED,"undead":Color.MEDIUM_PURPLE}
		if detecting:colors.merge({"aberration":Color.CYAN,"elemental":Color.ORANGE,"fey":Color.LIGHT_GREEN})
		for mob in game.enemies.mobs:
			var body:CharacterBody3D=mob.get("body")
			var kind=str(mob.get("stats",{}).get("creature_type",""))
			if not is_instance_valid(body) or not colors.has(kind):continue
			var gap_ft:float=body.global_position.distance_to(game.player.global_position)/game.FOOT
			var sensed:bool=divine_sense_left>0.0 and kind in ["celestial","fiend","undead"] and gap_ft<=60.0 and not game._line_blocked(game.player,body)
			if not sensed and not (detecting and gap_ft<=30.0):continue
			var id=body.get_instance_id()
			visible_targets[id]=true
			if divine_sense_markers.has(id):continue
			var marker=Label3D.new()
			marker.text=kind.capitalize()
			marker.modulate=colors[kind]
			marker.billboard=BaseMaterial3D.BILLBOARD_ENABLED
			marker.position=Vector3.UP*2.0
			body.add_child(marker)
			divine_sense_markers[id]=marker
	for id in divine_sense_markers.keys():
		if visible_targets.has(id):continue
		var marker:Label3D=divine_sense_markers[id]
		if is_instance_valid(marker):marker.queue_free()
		divine_sense_markers.erase(id)

func _tinkering_item_key(gear:RefCounted)->String:
	return "%s:%d:%d" % [gear.equipped_id("Main Hand"),gear.equipped_variant("Main Hand"),gear.equipped_enhancement("Main Hand")]

func _toggle_tinkering_light()->void:
	var key=_tinkering_item_key(game.INVENTORY.new())
	if key in tinkered_items:
		tinkered_items.erase(key)
	else:
		var limit=maxi(1,game.CLASS_CASTING.casting_modifier("Artificer",game.player_character.get("scores",{})))
		while tinkered_items.size()>=limit:tinkered_items.pop_front()
		tinkered_items.append(key)
	game._spend_primary_action()
	game._sync_spell_light()
	game._show_combat_notice("Magical Tinkering: "+("light added" if key in tinkered_items else "light ended"))

func _channel_save_dc()->int:
	return game.CLASS_CASTING.save_dc(game._hero_class,game.player_character.get("scores",{}))

func _channel_divinity_turn_undead()->void:
	if not game.spend_rest_resource(game.CLASS_CASTING.CHANNEL_DIVINITY):return
	game._spend_primary_action()
	var result:Dictionary=game.enemies.turn_undead(30.0,_channel_save_dc())
	game._reveal_attack_noise()
	game._show_combat_notice("Turn Undead (WIS DC %d): %d of %d undead turned" % [_channel_save_dc(),int(result.turned),int(result.undead)])
	game._save_combat_status()
	game._update_combat_hud()

func _channel_divinity_radiance()->void:
	if not game.spend_rest_resource(game.CLASS_CASTING.CHANNEL_DIVINITY):return
	game._spend_primary_action()
	# It also dispels magical darkness within 30 feet.
	if str(game.player_concentration.get("spell",""))=="Darkness" and game.player_concentration.has("point"):
		if game.enemies.flat_distance(game.player.global_position,game.player_concentration.point)<=45.0*game.FOOT:game.end_concentration()
	var strike:Dictionary={"damage_dice":2,"damage_sides":10,"damage_bonus":int(game.player_character.get("level",1)),
		"attack_type":"radiant","saving_throw":"WIS","save_dc":_channel_save_dc(),"half_damage_on_save":true,"melee":false,"spell":"Radiance of the Dawn"}
	# One damage roll is shared by every creature caught in the burst.
	strike["shared_damage"]=game.COMBAT.damage_roll(game.rng,strike)
	var hit:=0
	var total:=0
	for mob in game.enemies.mobs.duplicate():
		var target:CharacterBody3D=mob.body
		if not game.enemies.target_is_alive(target):continue
		if game.enemies.flat_distance(game.player.global_position,target.global_position)>30.0*game.FOOT:continue
		if game._line_blocked(game.player,target):continue
		var result:Dictionary=game.enemies.damage_target(target,strike.duplicate())
		hit+=1
		total+=int(result.get("damage",0))
	game._reveal_attack_noise()
	game._show_combat_notice("Radiance of the Dawn (WIS DC %d): %d creatures, %d radiant damage" % [_channel_save_dc(),hit,total])
	game._save_combat_status()
	game._update_combat_hud()

func _use_general_ability(name:String)->void:
	if is_instance_valid(_abilities_popup):_abilities_popup.hide()
	if not _general_ability_available(name):
		game._show_combat_notice(name+" unavailable")
		return
	if name.begins_with(POTIONS.PREFIX):
		POTIONS.drink(game,POTIONS.id_for_action(name))
		return
	match name:
		"Lay on Hands":
			_heal_with_lay_on_hands(game._effective_player_max_hp()-game.player_hp)
			return
		"Lay on Hands: Neutralize Poison":
			for point in 5:game.REST.spend_resource(game.rest_state,game.LAY_ON_HANDS)
			var poisons=game.CONDITIONS.sources(game.player_conditions,"poisoned")
			if not poisons.is_empty():game.clear_player_condition("poisoned",str(poisons[0].get("source","")))
			game._spend_primary_action()
			game._show_combat_notice("Lay on Hands neutralized poison")
		"Healing Hands":
			if not game.REST.spend_resource(game.rest_state,game.HEALING_HANDS):return
			game._spend_primary_action()
			game.player_hp=mini(game._effective_player_max_hp(),game.player_hp+int(game.player_character.get("level",1)))
			game._show_combat_notice("Healing Hands")
		"Divine Sense":
			_use_divine_sense()
		game.TINKERING_LIGHT:
			_toggle_tinkering_light()
		"Sustain Witch Bolt":
			game._sustain_witch_bolt()
		"Retreat Dash":
			game.player_actions=game.ACTIONS.spend(game.player_actions,"bonus")
			game.player_actions["dash"]=game.ACTIONS.ROUND_SECONDS
			game._show_combat_notice("Expeditious Retreat: bonus action Dash")
		"Inspect Magical Auras":
			game._spend_primary_action()
			var auras=game._nearby_magic(true)
			game._show_combat_notice("Visible magical auras: "+", ".join(auras) if not auras.is_empty() else "No visible magical auras")
		"Wake Sleeper":
			var sleeper=_nearby_sleeper()
			if is_instance_valid(sleeper):
				game._spend_primary_action()
				game.enemies.clear_target_condition(sleeper,"unconscious","Sleep")
				game._show_combat_notice("Creature awakened")
		"Turn Undead":
			_channel_divinity_turn_undead()
		"Radiance of the Dawn":
			_channel_divinity_radiance()
		"War Priest":
			game._attack_once(true)
		"Off-Hand Attack":
			game._offhand_attack()
		"Second Wind":
			if not game.spend_rest_resource(game.SECOND_WIND_RESOURCE):return
			game.player_actions=game.ACTIONS.spend(game.player_actions,"bonus")
			var healing=mini(game.rng.randi_range(1,10)+int(game.player_character.get("level",1)),game._effective_player_max_hp()-game.player_hp)
			game.player_hp+=healing
			game._save_combat_status()
			game._show_combat_notice("Second Wind restored %d HP" % healing)
		"Release Grapple":
			if is_instance_valid(game.enemies):
				game.enemies.clear_grapple_from_player(game.player_grappled_enemy)
			game.player_grappled_enemy=null
			game._show_combat_notice("Grapple released")
		"Stand Up":
			game.player_stand_left=3.0
			game._show_combat_notice("Standing up (3 seconds of movement)")
		"Cunning Dash","Cunning Disengage":
			var plain:String=name.replace("Cunning ","")
			game.player_actions=game.ACTIONS.spend(game.player_actions,"bonus")
			game.player_actions[plain.to_lower()]=game.ACTIONS.ROUND_SECONDS
			game._show_combat_notice("Cunning Action: %s active for six seconds" % plain)
		"Cunning Hide":
			var cunning_gear=game.INVENTORY.new()
			var cunning_armor:bool=game.ARMOR.stealth_disadvantage(cunning_gear.equipped_id("Body"))
			var handy:bool=preload("res://more_spells.gd").check_advantage(game,"DEX")
			var cunning_roll:Dictionary=game.STEALTH.hide(game.rng,game._guided_skill_bonus("Stealth"),
				cunning_armor and not handy,str(game.player_character.get("race",""))=="Halfling",handy and not cunning_armor)
			game.player_actions=game.ACTIONS.spend(game.player_actions,"bonus")
			game.player_hidden=true
			game._sync_crouch_stance()
			game.player_stealth_total=int(cunning_roll.total)
			if is_instance_valid(game.enemies):game.enemies.player_hides()
			game._refresh_condition_icons()
			game._show_combat_notice("Cunning Action: Hide (Stealth %d)" % game.player_stealth_total)
		"Dodge","Dash","Disengage":
			if game.class_effect_active("Witch Bolt"):game.end_concentration()
			game.player_actions=game.ACTIONS.begin(game.player_actions,name)
			game._show_combat_notice(name+" active for six seconds")
		"Grapple","Shove","Knock Prone":
			var target=game._selected_enemy()
			if not is_instance_valid(target):
				return
			var success:bool=false
			if name=="Grapple":
				var gear=game.INVENTORY.new()
				var free_hand:bool=gear.equipped_id("Main Hand")=="" or gear.equipped_id("Off Hand")==""
				success=game.enemies.player_grapple(target,game._player_size(),free_hand,game._guided_skill_bonus("Athletics"))
				if success:
					game.player_grappled_enemy=target
			else:
				success=game.enemies.player_shove(target,game._player_size(),game._guided_skill_bonus("Athletics"),name=="Knock Prone")
			game._spend_primary_action()
			game._show_combat_notice(name+(" succeeded" if success else " failed"))
		"Escape Grapple":
			var escaped:bool=false
			if is_instance_valid(game.player_grappled_by):
				escaped=game.enemies.player_escape_grapple(game.player_grappled_by,
					maxi(game._player_skill_bonus("Athletics"),game._player_skill_bonus("Acrobatics")))
			if escaped:
				game.clear_player_condition("grappled")
				game.player_grappled_by=null
			game._spend_primary_action()
			game._show_combat_notice("Escaped grapple" if escaped else "Escape failed")
		"Hide":
			var gear=game.INVENTORY.new()
			var armor_disadvantage:bool=game.ARMOR.stealth_disadvantage(gear.equipped_id("Body"))
			var handy:bool=preload("res://more_spells.gd").check_advantage(game,"DEX")
			var roll:Dictionary=game.STEALTH.hide(game.rng,game._guided_skill_bonus("Stealth"),
				armor_disadvantage and not handy,str(game.player_character.get("race",""))=="Halfling",handy and not armor_disadvantage)
			game._spend_primary_action()
			game.player_hidden=true
			game._sync_crouch_stance()
			game.player_stealth_total=int(roll.total)
			if is_instance_valid(game.enemies):game.enemies.player_hides()
			game._refresh_condition_icons()
			game._show_combat_notice("Hide (Stealth %d%s)" % [game.player_stealth_total,
				", armor disadvantage" if armor_disadvantage else ""])
		"Search":
			game._player_perception_search()
	game._save_combat_status()
	game._update_combat_hud()

func build_menu(ui:CanvasLayer)->void:
	_abilities_popup=PopupPanel.new()
	_abilities_popup.name="GeneralCombatAbilities"
	ui.add_child(_abilities_popup)
	var abilities_scroll:=ScrollContainer.new()
	abilities_scroll.custom_minimum_size=Vector2(330,405)
	_abilities_popup.add_child(abilities_scroll)
	_abilities_list=VBoxContainer.new()
	_abilities_list.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	abilities_scroll.add_child(_abilities_list)
