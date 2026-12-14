extends Node
## Extracted world responsibility: player_combat. Existing gameplay behavior preserved.
var game:Node3D
var offhand_followup_left:=0.0
var war_priest_followup_left:=0.0
var rogue_sneak_attack_left:=0.0
## Divine Smite is armed by its action slot and spent on the next melee weapon hit.
var divine_smite_armed:=false
var offhand_followup_weapon:=""

func _ready()->void:
	game=get_parent()

func _selected_enemy(max_distance:float=2.2)->CharacterBody3D:
	if not is_instance_valid(game.enemies) or not is_instance_valid(game.player):
		return null
	var target:CharacterBody3D=game.locked_target if game.enemies.target_is_alive(game.locked_target) else null
	if target==null:
		target=game.enemies.nearest_target(game.player.global_position,max_distance)
	if is_instance_valid(target) and game.enemies.flat_distance(game.player.global_position,target.global_position)<=max_distance:
		return target
	return null

func _cast_sacred_flame_at(target:CharacterBody3D)->void:
	if not is_instance_valid(target) or not is_instance_valid(game.enemies) or not game.enemies.target_is_alive(target):
		game._show_combat_notice("Sacred Flame: no living target")
		return
	var reach:float=float(game.CLASS_CASTING.SPELLS.detail("Sacred Flame").get("range",60))*game.FOOT
	if game.enemies.flat_distance(game.player.global_position,target.global_position)>reach:
		game._show_combat_notice("Sacred Flame: target outside 60 feet")
		return
	if not game._player_can_see(target):
		game._show_combat_notice("Sacred Flame: target out of sight")
		return
	var previous:CharacterBody3D=game.locked_target
	game.locked_target=target
	game._cast_class_spell("Sacred Flame")
	# Lock-on off must not leave a persistent invisible lock.
	if not game.lock_enabled:
		game.locked_target=previous if game.enemies.target_is_alive(previous) else null

func _play_sacred_flame_cast_animation()->void:
	var visual:Node=game.player.get_node_or_null("CharacterVisual")
	if not is_instance_valid(visual):return
	var animator:AnimationPlayer=visual.get_node_or_null("SharedHumanoidAnimations") as AnimationPlayer
	if not is_instance_valid(animator) or not animator.has_animation("Cast_RangedWeakOneHanded_01_Standard"):
		push_warning("Supplied ranged cast clip unavailable on player rig; Sacred Flame gameplay remains active")
		return
	var layer:AnimationTree=visual.get_node_or_null(game.LAYERED.NODE_NAME) as AnimationTree
	if is_instance_valid(layer):
		game.LAYERED.attack(layer,"Cast_RangedWeakOneHanded_01_Standard",1.0)
	else:
		animator.play("Cast_RangedWeakOneHanded_01_Standard")

func _player_reaction_attack(target:CharacterBody3D)->void:
	if not game._auto_opportunity_armed or game.CLASS_CASTING.preferred_reaction(game._reaction_priority, ["Opportunity Attack"]) != "Opportunity Attack": return
	if not is_instance_valid(game.enemies) or not game.enemies.target_is_alive(target):return
	if not game.ACTIONS.available(game.player_actions,game.player_conditions,"reaction"):return
	if game.CONDITIONS.has_condition(game.player_conditions,"blinded"):return
	var properties:Array=game.WEAPON_STATS.data(game.player_weapon_item).get("properties",[])
	if properties.has("ammunition") or game.player_weapon_item in ["dart","net"]:return
	var info:Dictionary=game.enemies.get_target_stats(target)
	if str(info.get("conditions","")).contains("Invisible"):return
	for charm in game.CONDITIONS.sources(game.player_conditions,"charmed"):
		if str(charm.get("source",""))=="enemy:%d" % target.get_instance_id():return
	game.player_actions=game.ACTIONS.spend(game.player_actions,"reaction")
	var strike:Dictionary=_player_attack_profile()
	strike["conditions"]=game.player_conditions
	strike["attack_bonus"]=int(strike.get("attack_bonus",0))+game._spell_attack_bonus()
	game._apply_true_strike(target,strike)
	game.class_spell_effects.erase("Sanctuary")
	game.enemies.damage_target(target,strike)
	if game.jump_animation_left<=0.0:game.play_imported_animation("attack")
	game._show_combat_notice("Opportunity attack used reaction")

func _on_enemy_grappled(attacker:CharacterBody3D)->void:
	game.player_grappled_by=attacker

func _on_enemy_grapple_ended(attacker:CharacterBody3D)->void:
	game.clear_player_condition("grappled","enemy:%d" % attacker.get_instance_id())
	if game.player_grappled_by==attacker:game.player_grappled_by=null

func _on_enemy_attack(kind: String, hit: bool, damage: int, attack_name: String, attacker_position:Vector3=Vector3.INF) -> void:
	if game.player_hp <= 0: return
	preload("res://combat_sound.gd").hurt(game,hit,attack_name)
	if hit and damage>0:preload("res://extra_spells.gd").rebuke(game,attacker_position)
	if hit:damage=preload("res://fighter_features.gd").parry(game,damage,attack_name in ["Arrow","Boulder"])
	# Monk Deflect Missiles (level 3): the reaction cuts a ranged weapon hit by 1d10 + DEX + level.
	if hit and damage>0 and attack_name in ["Arrow","Boulder"] and game._hero_class=="Monk" and int(game.player_character.get("level",1))>=3 \
			and game.ACTIONS.available(game.player_actions,game.player_conditions,"reaction"):
		var level:int=int(game.player_character.get("level",1))
		var cut:int=game.rng.randi_range(1,10)+game.CORE.modifier(int(game.player_character.get("scores",{}).get("DEX",10)))+level
		damage=maxi(0,damage-cut)
		game.player_actions=game.ACTIONS.spend(game.player_actions,"reaction")
		game._show_combat_notice("Deflect Missiles: -%d damage%s" % [cut," (caught the missile)" if damage==0 else ""])
	if hit:
		damage=preload("res://wizard_school.gd").absorb(game,damage)
		if damage>0 and is_instance_valid(game.damage_feedback) and is_instance_valid(game.player) and is_instance_valid(game.camera):
			var source:Vector3=attacker_position if attacker_position.is_finite() else game.player.global_position
			game.damage_feedback.indicate(source,game.player.global_position,game.camera.global_transform.basis)
		if damage>0:game.player_conditions=game.CONDITIONS.remove_condition(game.player_conditions,"unconscious","Sleep")
		var remaining:int=damage
		if game.player_temp_hp>0:
			var absorbed:int=mini(game.player_temp_hp,remaining)
			game.player_temp_hp-=absorbed
			remaining-=absorbed
			if game._is_shifter() and bool(game.shifter_shift.get("active",false)):
				game.shifter_shift["temp_hp"]=game.player_temp_hp
				game._update_shifter_status()
		game.player_hp = maxi(0,game.player_hp-remaining)
		if damage>0 and not game.player_concentration.is_empty():
			var con_bonus:int=game.CHAR_PROFILE.saving_throw_bonus(game.player_character,game._hero_class,"CON")
			# Resistance cannot protect the concentration keeping itself active.
			if game.class_effect_active("Bless"):con_bonus+=game.rng.randi_range(1,4)
			var focus_save:Dictionary=game.ACTIONS.concentration_save(game.rng,damage,con_bonus,game.player_conditions,
				str(game.player_character.get("race","")),str(game.player_character.get("subrace","")))
			if not bool(focus_save.get("success",false)):
				game._clear_faerie_fire()
				game.player_concentration.clear()
				game._refresh_player_ac()
				game._show_combat_notice("Concentration lost (CON DC %d)" % int(focus_save.dc))
		game._save_combat_status()
		if game.player_hp==0:
			game.player_conditions.clear()
			game._clear_faerie_fire()
			game.player_concentration.clear()
			game.player_actions=game.ACTIONS.initial()
			game._save_combat_status()
		game._show_combat_notice("%s %s: -%d HP  (%s)" % [kind, attack_name, damage,game.enemies.last_attack_roll_text])
		if game.player_hp == 0:
			var dead_visual=game.player.get_node_or_null("CharacterVisual") as Node3D
			if is_instance_valid(dead_visual):
				var dead_layer=dead_visual.get_node_or_null(game.LAYERED.NODE_NAME) as AnimationTree
				if dead_layer!=null:dead_layer.active=false
				var dead_anim=dead_visual.get_node_or_null("SharedHumanoidAnimations") as AnimationPlayer
				if dead_anim!=null:dead_anim.stop()
				if not game.bounty_area_mode:
					# The existing death animation requires finger joints absent from the
					# 28-bone source avatars. Quest death uses Vae's approved cinematic.
					game.DEATH.play(dead_visual)
			if game.bounty_area_mode and is_instance_valid(game.quest_controller):
				game.quest_controller.on_player_death()
				game._show_combat_notice("DEFEATED - the portal is retrieving your adventurer")
			elif game.procedural_expedition_mode:game._show_combat_notice("DEFEATED - returning to the hub")
			else:game._show_combat_notice("DEFEATED - return to the main menu")
	else:
		game._show_combat_notice("%s missed you  (%s)" % [kind,game.enemies.last_attack_roll_text])
	game._update_combat_hud()

func _offhand_weapon()->String:
	var gear=game.INVENTORY.new()
	var main:Dictionary=game.WEAPON_STATS.data(gear.equipped_id("Main Hand"))
	var off_id:String=gear.equipped_id("Off Hand")
	var off:Dictionary=game.WEAPON_STATS.data(off_id)
	for weapon in [main,off]:
		var properties:Array=weapon.get("properties",[])
		if not properties.has("light") or properties.has("ammunition"):return ""
	return off_id

func _offhand_attack()->void:
	var target=_selected_enemy()
	if not is_instance_valid(target) or game._line_blocked(game.player,target) or not _can_attack_target(target):return
	var strike=_player_attack_profile("Off Hand")
	if game.enemies.flat_distance(game.player.global_position,target.global_position)>maxf(game.AUTO_ATTACK_RANGE,float(strike.get("reach_ft",5))*game.FOOT):
		game._show_combat_notice("Target out of melee range")
		return
	game.player_actions=game.ACTIONS.spend(game.player_actions,"bonus")
	offhand_followup_left=0.0
	if game.jump_animation_left<=0.0:game.play_imported_animation("attack")
	_resolve_player_strike(target,strike)

func _player_attack_profile(slot:String="Main Hand")->Dictionary:
	if game._shifter_martial_eligible() and slot=="Main Hand" and game.INVENTORY.new().equipped_id("Main Hand")=="":
		return game.SHIFTER_MONK.attack(game.player_character.get("scores",{}),1,false)
	var gear=game.INVENTORY.new()
	var id:String=gear.equipped_id(slot)
	var rules:Dictionary=game.WEAPON_STATS.data(id)
	if rules.is_empty():
		if not bool(game.player_character.get("complete",false)):return game.COMBAT.TEST_PLAYER.duplicate()
		return preload("res://fighter_features.gd").unarmed(game,gear.equipped_id("Off Hand")=="")
	var race:String=str(game.player_character.get("race",""))
	var subrace:String=str(game.player_character.get("subrace",""))
	var strength_mod:int=game.CORE.modifier(game.CHAR_PROFILE.score(game.player_character,"STR")) if bool(game.player_character.get("complete",false)) else game.CORE.modifier(int(gear.strength))
	var dexterity_mod:int=game.CORE.modifier(game.CHAR_PROFILE.score(game.player_character,"DEX")) if bool(game.player_character.get("complete",false)) else 0
	var ability:int=strength_mod
	if game._shifter_martial_eligible():ability=maxi(strength_mod,dexterity_mod)
	if (rules.properties as Array).has("finesse"):
		ability=maxi(strength_mod,dexterity_mod)
	if (rules.properties as Array).has("ammunition"):
		ability=dexterity_mod
	var chosen:Array=game.player_character.get("choices",{}).get("weapons",[])
	var style=game._fighter_style()
	var properties:Array=rules.properties
	var off_hand:String=gear.equipped_id("Off Hand")
	var melee=not properties.has("ammunition") and id!="net" and id!="dart"
	var two_handed=properties.has("two-handed") or (style=="Great Weapon Fighting" and off_hand=="" and properties.has("versatile"))
	var result:Dictionary=game.WEAPON_STATS.attack_profile(id,ability,game.CORE.proficiency_bonus(1),
		game.WEAPON_STATS.is_proficient(id,game._hero_class,race,subrace,chosen) and (not game.CLASS_CASTING.light_domain(game.player_character) or str(rules.get("category",""))=="simple" or id in chosen or id in game.player_racial_profile.get("weapons",[])),gear.equipped_enhancement(slot),two_handed)
	if slot=="Off Hand" and style!="Two-Weapon Fighting" and ability>0:
		result["damage_bonus"]=int(result.damage_bonus)-ability
	if style=="Archery" and not melee:
		result["attack_bonus"]=int(result.attack_bonus)+2
	if melee and style=="Dueling" and not two_handed and (off_hand=="" or off_hand=="shield"):
		result["damage_bonus"]=int(result.damage_bonus)+2
	if melee and style=="Great Weapon Fighting" and two_handed and off_hand=="":
		result["reroll_low_weapon_dice"]=true
	if bool(game.player_character.get("complete",false)):
		result["halfling_lucky"]=race=="Halfling"
		var small_heavy:bool=str(game.player_racial_profile.get("size","Medium"))=="Small" and (rules.properties as Array).has("heavy")
		var nonproficient_armor:bool=not game.ARMOR.proficient(gear.equipped_id("Body"),gear.equipped_id("Off Hand")=="shield",game._hero_class,game.player_racial_profile.get("armors",[]),str(game.player_character.get("subclass","")))
		result["disadvantage"]=small_heavy or nonproficient_armor
	return result

func _player_attack_range()->float:
	# Called each physics frame during auto-attack; avoid loading inventory saves.
	var rules:Dictionary=game.WEAPON_STATS.data(game.player_weapon_item)
	var properties:Array=rules.get("properties",[])
	if properties.has("ammunition") or game.player_weapon_item=="dart":
		return float(rules.get("range_long",0))*game.FOOT
	return maxf(game.AUTO_ATTACK_RANGE,float(rules.get("reach_ft",5))*game.FOOT)

func _sync_crouch_stance()->void:
	game.player_motion._sync_crouch_stance()

func _reveal_attack_noise()->void:
	# A swing with no target is still an audible action and ends hiding.
	game.player_hidden=false
	if str(game.player_concentration.get("spell",""))=="Invisibility":game.end_concentration()
	_sync_crouch_stance()
	game.player_stealth_total=-1
	if is_instance_valid(game.enemies):game.enemies.register_player_noise("attack")
	game._refresh_condition_icons()

func _attack_once(war_priest:bool=false) -> void:
	if game.player_hp<=0:return
	if war_priest:
		if not game._war_priest_available():return
	elif not game.ACTIONS.available(game.player_actions,game.player_conditions):
		return
	else:
		# A regular swing still consumes an action even without a target.
		_spend_primary_action()
		if game._hero_class=="Cleric" and not game.WEAPON_STATS.data(game.player_weapon_item).is_empty():
			war_priest_followup_left=float(game.player_actions.action)
	game.attack=float(game.player_actions.action)
	game.punch_left=1.0 if game.MODELS[game.model_index]=="female_goblin" else 0.5
	if game.jump_animation_left<=0.0:game.play_imported_animation("attack")
	if not is_instance_valid(game.enemies):
		_reveal_attack_noise()
		return
	var target: CharacterBody3D = game.locked_target if game.enemies.target_is_alive(game.locked_target) else null
	if target == null:
		target = game._nearest_visible_target(_player_attack_range()) if game.auto_attack_enabled else game.enemies.nearest_target(game.player.global_position,_player_attack_range())
	if not is_instance_valid(target):
		_reveal_attack_noise()
		return
	var horizontal_distance: float = game.enemies.flat_distance(game.player.global_position,target.global_position)
	var reach=_player_attack_range()
	if game._line_blocked(game.player,target):
		game._show_combat_notice("Target behind solid cover")
		_reveal_attack_noise()
		return
	if horizontal_distance > reach:
		game._show_combat_notice("Target out of weapon range")
		_reveal_attack_noise()
		return
	var facing= target.global_position-game.player.global_position
	facing.y = 0.0
	if facing.length_squared() > 0.001:
		game.player.rotation.y = atan2(facing.x,facing.z)
	var weapon_rules:Dictionary=game.WEAPON_STATS.data(game.player_weapon_item)
	if not weapon_rules.is_empty() and (weapon_rules.properties as Array).has("two-handed") and game.INVENTORY.new().equipped_id("Off Hand")!="":
		game._show_combat_notice("This weapon requires two free hands")
		_reveal_attack_noise()
		return
	if not weapon_rules.is_empty() and game.player_weapon_item=="net":
		game._show_combat_notice("Net special attack not yet implemented")
		_reveal_attack_noise()
		return
	if not _can_attack_target(target):
		_reveal_attack_noise()
		return
	var strike:Dictionary=_player_attack_profile()
	strike["weapon"]=game.player_weapon_item
	if (weapon_rules.get("properties",[]) as Array).has("ammunition") or game.player_weapon_item=="dart":
		var gear=game.INVENTORY.new()
		var dart=game.player_weapon_item=="dart"
		var ammo="dart" if dart else game.WEAPON_STATS.ammunition_for(game.player_weapon_item)
		if not dart and not (weapon_rules.properties as Array).has("two-handed") and gear.equipped_id("Off Hand")!="":
			game._show_combat_notice("A free hand is needed to load this weapon")
			return
		var origin_shortbow=game._hero_class=="Rogue" and str(game.player_character.get("origin_id",""))=="unknown_sea_elf_archer" and game.player_weapon_item=="shortbow"
		if not origin_shortbow and not gear.remove_item(ammo):
			game._show_combat_notice("Out of ammunition")
			return
		if dart and gear.count_of("dart")==0:
			gear.equipped.erase("Main Hand")
			gear.equipped_variants.erase("Main Hand")
			gear.equipped_enhancements.erase("Main Hand")
			gear._save()
			game._on_equipment_changed("Main Hand","")
		var adjacent=_has_adjacent_ranged_threat()
		strike["melee"]=false
		strike["disadvantage"]=bool(strike.get("disadvantage",false)) or horizontal_distance>float(weapon_rules.range_normal)*game.FOOT or adjacent
	elif not war_priest:
		offhand_followup_weapon=_offhand_weapon()
		offhand_followup_left=float(game.player_actions.action) if offhand_followup_weapon!="" else 0.0
	if war_priest:
		if not game.spend_rest_resource(game.CLASS_CASTING.WAR_PRIEST):return
		game.player_actions=game.ACTIONS.spend(game.player_actions,"bonus")
		war_priest_followup_left=0.0
		game._save_combat_status()
	if game._shifter_martial_eligible() and not war_priest and game.player_weapon_item=="":
		game.monk_bonus_ready=true
	preload("res://combat_sound.gd").swing(game,str(strike.get("attack_type","bludgeoning")),not bool(strike.get("melee",true)))
	_resolve_player_strike(target,strike)

func _has_adjacent_ranged_threat()->bool:
	for mob in game.enemies.mobs:
		var body:CharacterBody3D=mob.body
		if is_instance_valid(body) and game.enemies.target_is_alive(body) and game.enemies.flat_distance(game.player.global_position,body.global_position)<=5.0*game.FOOT and game.CONDITIONS.can_act(mob.get("conditions",[])) and game.enemies.mob_can_see_player(mob):
			return true
	return false

func _can_attack_target(target:CharacterBody3D)->bool:
	for charm in game.CONDITIONS.sources(game.player_conditions,"charmed"):
		if str(charm.get("source",""))=="enemy:%d" % target.get_instance_id():
			game._show_combat_notice("Cannot attack the creature charming you")
			return false
	return true

func _spend_primary_action()->void:
	if game.class_effect_active("Witch Bolt"):game.end_concentration()
	game.player_actions=game.ACTIONS.spend(game.player_actions)

func toggle_divine_smite()->void:
	if game._hero_class!="Paladin" or int(game.player_character.get("level",1))<2:return
	if not divine_smite_armed and game.CLASS_CASTING.remaining(game.rest_state,game.CLASS_CASTING.MANA)<1:
		game._show_combat_notice("Divine Smite: no mana left")
		return
	divine_smite_armed=not divine_smite_armed
	game._show_combat_notice("Divine Smite ready: next melee hit" if divine_smite_armed else "Divine Smite stood down")

func _resolve_player_strike(target:CharacterBody3D,strike:Dictionary)->bool:
	if str(strike.get("saving_throw",""))=="":
		strike["attack_bonus"]=int(strike.get("attack_bonus",0))+game._spell_attack_bonus()
		game._apply_true_strike(target,strike)
	game.class_spell_effects.erase("Sanctuary")
	if not strike.has("saving_throw") and game.class_effect_active("Divine Favor") and strike.has("attack_type"):
		strike["divine_favor"]=true
	strike["conditions"]=game.player_conditions
	if game._hero_class=="Monk" and float(game.origin_actions.monk_effects.get("fire_snake",0.0))>0.0 and str(strike.get("weapon",""))=="" and bool(strike.get("melee",true)) and not strike.has("saving_throw"):
		strike["fire_snake"]=true
	strike["advantage"]=bool(strike.get("advantage",false)) or (game._faerie_fire_marks(target) and game._player_can_see(target)) or not game.enemies.mob_can_see_player(game.enemies.mob_for_target(target))
	strike["disadvantage"]=bool(strike.get("disadvantage",false)) or not game._player_can_see(target) or game.LIGHTING.sunlight_disadvantage(game.player_racial_profile,game._sunlight_at(game.player.global_position),game._sunlight_at(target.global_position))
	preload("res://paladin_oath.gd").modify_strike(game,strike,target)
	preload("res://extra_spells.gd").modify_strike(game,strike,target)
	preload("res://racial_powers.gd").modify_strike(game,strike)
	preload("res://artificer_features.gd").modify_strike(game,strike)
	preload("res://fighter_features.gd").modify_strike(game,strike)
	var rules=game.WEAPON_STATS.data(strike.get("weapon",""))
	if game._hero_class=="Rogue" and rogue_sneak_attack_left<=0.0 and not rules.is_empty():
		var properties:Array=rules.get("properties",[])
		strike["rogue_sneak_attack"]="finesse" in properties or "ammunition" in properties or str(strike.get("weapon",""))=="dart"
		# 2014: Sneak Attack is 1d6 at level 1, then one more die every two levels.
		strike["sneak_dice"]=(int(game.player_character.get("level",1))+1)/2
		# Assassin (level 3): Assassinate.
		strike["assassinate"]=int(game.player_character.get("level",1))>=3 and (str(game.player_character.get("subclass","")).begins_with("Assassin") or str(game.player_character.get("origin_id",""))=="unknown_sea_elf_archer")
	var smiting:bool=divine_smite_armed and not rules.is_empty() and bool(strike.get("melee",true)) and not (rules.get("properties",[]) as Array).has("ammunition") and str(strike.get("weapon",""))!="dart" and game.CLASS_CASTING.remaining(game.rest_state,game.CLASS_CASTING.MANA)>=1
	if smiting:strike["divine_smite"]=true
	if not strike.has("saving_throw") and not strike.has("forced_roll") and game.has_meta("portent_roll"):
		strike["forced_roll"]=preload("res://wizard_school.gd").take_portent_roll(game)
	var corpse_type:String=str(game.enemies.mob_for_target(target).get("stats",{}).get("creature_type",""))
	var result:Dictionary=game.enemies.damage_target(target,strike)
	preload("res://fighter_features.gd").after_strike(game,strike,target,bool(result.get("hit",false)))
	preload("res://racial_powers.gd").after_strike(game,strike,bool(result.get("hit",false)))
	preload("res://extra_spells.gd").after_strike(game,strike,target,bool(result.get("hit",false)))
	if bool(result.get("defeated",false)) and strike.has("spell_level"):
		preload("res://wizard_school.gd").on_spell_kill(game,str(strike.get("spell","")),int(strike.spell_level),target,corpse_type=="undead")
	if smiting and bool(result.get("hit",false)):
		# The smite is declared after the hit lands, so a miss costs nothing.
		game.CLASS_CASTING.spend_mana(game.rest_state,1)
		game._persist_rest_state()
		divine_smite_armed=false
		game._update_combat_hud()
	if bool(result.get("sneak_attack",false)):rogue_sneak_attack_left=game.ACTIONS.ROUND_SECONDS
	_reveal_attack_noise()
	if not bool(result.get("valid",false)):return false
	if not bool(result.get("hit",false)):
		game._show_combat_notice("Miss: %s (AC %d, %s)" % [str(result.kind),
			int(game.enemies.get_target_stats(target).get("ac",0)),str(result.get("roll_text","no attack roll"))])
	elif bool(result.get("defeated",false)):
		game._show_combat_notice("Defeated %s" % str(result.kind))
	else:
		game._show_combat_notice("Hit %s for %d (%d HP left)%s" % [
			str(result.kind),int(result.damage),int(result.remaining_hp),"  Divine Smite!" if bool(result.get("smite",false)) else ""])
	if bool(result.get("sneak_attack",false)):game._show_combat_notice("Sneak Attack: %d total damage" % int(result.damage))
	if bool(result.get("assassinate",false)):game._show_combat_notice("Assassinate!")
	game._refresh_target()
	return bool(result.hit)
