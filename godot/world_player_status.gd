extends Node
## Extracted world responsibility: player_status. Existing gameplay behavior preserved.
var game:Node3D
var player_conditions:Array=[]
var player_concentration:Dictionary={}
var player_grappled_enemy:CharacterBody3D
var player_grappled_by:CharacterBody3D
var player_stand_left:=0.0
var player_hidden:=false
var player_stealth_total:int=-1
var _combat_save_elapsed:=0.0
var _status_refresh_elapsed:=0.0
var _saved_player_hp:int=-1
var _hub_mana_regen_fraction:float=0.0

func _ready()->void:
	game=get_parent()

func _combat_owner_key()->String:
	var legacy_key:String=str(game.player_character.get("race",""))+"|"+str(game.player_character.get("subrace",""))+"|"+str(game.player_character.get("rolled",[]))+"|"+str(game.player_character.get("assigned",[]))
	var generation:String=str(game.player_character.get("generation",""))
	var key:String=legacy_key if generation.is_empty() else "generation:"+generation
	return "arena:"+key if game.combat_arena_mode else key

func _load_combat_status() -> void:
	if game.combat_arena_mode:return
	var cfg=ConfigFile.new()
	if cfg.load("user://combat_status.cfg")!=OK:
		return
	if str(cfg.get_value("combat","owner_key",""))!=_combat_owner_key():
		return
	game.auto_warding_flare_armed=bool(cfg.get_value("combat","auto_warding_flare",false))
	var saved_class:String=str(cfg.get_value("combat","class",game._hero_class))
	if game._hero_class=="Artificer" and saved_class==game._hero_class:
		game.tinkered_items.assign(cfg.get_value("combat","tinkered_items",[]))
	game.rogue_sneak_attack_left=maxf(0.0,float(cfg.get_value("combat","rogue_sneak_attack_left",0.0))) if saved_class==game._hero_class else 0.0
	_saved_player_hp=int(cfg.get_value("combat","hp",-1)) if saved_class==game._hero_class else -1
	var stored:Variant=cfg.get_value("combat","conditions",[])
	if stored is Array:
		player_conditions=game.CONDITIONS.advance(stored,0.0)
	var timers:Variant=cfg.get_value("combat","actions",{})
	if timers is Dictionary:
		for field in game.player_actions:
			game.player_actions[field]=maxf(0.0,float(timers.get(field,0.0)))
	player_hidden=bool(cfg.get_value("combat","hidden",false))
	game._sync_crouch_stance()
	player_stealth_total=int(cfg.get_value("combat","stealth_total",-1))
	game.campfire_extinguished=bool(cfg.get_value("combat","campfire_extinguished",false))
	var same_class=saved_class==game._hero_class
	var effects:Variant=cfg.get_value("combat","class_spell_effects",{}) if same_class else {}
	if effects is Dictionary:game.class_spell_effects=effects.duplicate(true)
	if game._is_shifter():
		var shift_saved:Variant=cfg.get_value("combat","shifter_shift",{})
		if shift_saved is Dictionary:
			game.shifter_shift=shift_saved.duplicate(true)
			if not bool(game.shifter_shift.get("active",false)):game.shifter_shift["temp_hp"]=0
			game.shifter_shift["uses"]=mini(int(game.shifter_shift.get("uses",0)),int(game.rest_state.get("resources",{}).get(game.SHIFTER_MONK.SHIFT_RESOURCE,{}).get("remaining",1))) if not game.rest_state.is_empty() else int(game.shifter_shift.get("uses",0))
			game.player_temp_hp=maxi(0,int(game.shifter_shift.get("temp_hp",0)))
	if game.class_effect_active("False Life"):game.player_temp_hp=maxi(0,int(cfg.get_value("combat","temp_hp",0)))
	game.last_action_spell_level=int(cfg.get_value("combat","last_action_spell_level",-1)) if same_class else -1
	game.last_bonus_was_spell=bool(cfg.get_value("combat","last_bonus_was_spell",false)) and same_class
	if same_class:
		game.auto_shield_armed = bool(cfg.get_value("combat", "auto_shield_armed", false))
		game._auto_opportunity_armed = bool(cfg.get_value("combat", "auto_opportunity_armed", true))
		var order: Variant = cfg.get_value("combat", "reaction_priority", [])
		if order is Array and order.size() == 2 and "Shield" in order and "Opportunity Attack" in order:
			game._reaction_priority.assign(order)
		game._spell_slot_mode = clampi(int(cfg.get_value("combat", "spell_slot_mode", 0)), 0, game.CLASS_CASTING.SLOT_SELECTION.size() - 1)
		var spells: Variant = cfg.get_value("combat", "spell_hotbar", [])
		if spells is Array:
			for i in mini(game.SPELL_HOTBAR_SIZE, spells.size()): game._spell_hotbar[i] = str(spells[i])
		var shortcuts: Variant = cfg.get_value("combat", "spell_hotbar_keys", [])
		if shortcuts is Array and shortcuts.size() == game.SPELL_HOTBAR_SIZE:
			var unique= {}
			for value in shortcuts:
				if value is int and value >= KEY_1 and value <= KEY_9: unique[value] = true
			if unique.size() == game.SPELL_HOTBAR_SIZE: game._spell_hotbar_keys.assign(shortcuts)
	var restored_areas: Variant = cfg.get_value("combat", "grease_zones", []) if same_class else []
	if restored_areas is Array:
		for zone in restored_areas:
			if not zone is Dictionary: continue
			var point: Variant = zone.get("point")
			var remaining= float(zone.get("remaining", 0.0))
			var dc= int(zone.get("dc", 0))
			if point is Vector3 and point.is_finite() and remaining > 0.0 and remaining <= 60.0 and dc > 0:
				game.grease_zones.append({"point": point, "remaining": remaining, "dc": dc, "checks": {}})
	var casting:Variant=cfg.get_value("combat","concentration",{}) if same_class else {}
	if casting is Dictionary:
		player_concentration=casting.duplicate(true)
		var restored_spell= str(player_concentration.get("spell", ""))
		if restored_spell in ["True Strike","Bane","Witch Bolt","Detect Magic ritual","Faerie Fire"] or game.CLASS_CASTING.SPELLS.extra(restored_spell) or restored_spell.begins_with("Casting "):
			# These are tied to creatures, places or nodes that no longer exist.
			game._clear_faerie_fire()
			player_concentration.clear()
			player_conditions=game.CONDITIONS.remove_condition(player_conditions,"invisible","Invisibility")

func _save_combat_status() -> void:
	if game.combat_arena_mode:return
	var cfg=ConfigFile.new()
	cfg.set_value("combat","owner_key",_combat_owner_key())
	cfg.set_value("combat","conditions",player_conditions)
	cfg.set_value("combat", "spell_hotbar", game._spell_hotbar)
	cfg.set_value("combat", "spell_hotbar_keys", game._spell_hotbar_keys)
	cfg.set_value("combat", "spell_slot_mode", game._spell_slot_mode)
	cfg.set_value("combat", "auto_shield_armed", game.auto_shield_armed)
	cfg.set_value("combat", "auto_opportunity_armed", game._auto_opportunity_armed)
	cfg.set_value("combat", "reaction_priority", game._reaction_priority)
	cfg.set_value("combat", "auto_warding_flare", game.auto_warding_flare_armed)
	cfg.set_value("combat","tinkered_items",game.tinkered_items)
	cfg.set_value("combat","rogue_sneak_attack_left",game.rogue_sneak_attack_left)
	cfg.set_value("combat","actions",game.player_actions)
	cfg.set_value("combat","concentration",player_concentration)
	var stored_areas: Array[Dictionary] = []
	for zone in game.grease_zones:
		stored_areas.append({"point": zone.point, "remaining": zone.remaining, "dc": zone.dc})
	cfg.set_value("combat", "grease_zones", stored_areas)
	cfg.set_value("combat","class_spell_effects",game.class_spell_effects)
	cfg.set_value("combat","campfire_extinguished",game.campfire_extinguished)
	cfg.set_value("combat","temp_hp",game.player_temp_hp)
	if game._is_shifter():cfg.set_value("combat","shifter_shift",game.shifter_shift.duplicate(true))
	cfg.set_value("combat","last_action_spell_level",game.last_action_spell_level)
	cfg.set_value("combat","last_bonus_was_spell",game.last_bonus_was_spell)
	cfg.set_value("combat","hp",game.player_hp)
	cfg.set_value("combat","class",game._hero_class)
	cfg.set_value("combat","hidden",player_hidden)
	cfg.set_value("combat","stealth_total",player_stealth_total)
	cfg.save("user://combat_status.cfg")

func apply_player_condition(id:String,source:String="",duration:float=-1.0,
		save_ability:String="",save_dc:int=0,tags:Array=[],repeat_save:bool=false) -> bool:
	if game.CONDITIONS.prevented_by_immunity(id,str(game.player_character.get("race","")),
			str(game.player_character.get("subrace","")),tags):
		return false
	if id in ["charmed","frightened"] and game._protected_effect_source(source):return false
	if id=="poisoned" and game.CONDITIONS.has_condition(player_conditions,"petrified"):
		return false
	player_conditions=game.CONDITIONS.add_condition(player_conditions,id,source,duration,save_ability,save_dc,repeat_save)
	for row in player_conditions:
		if row is Dictionary and str(row.get("id",""))==id and str(row.get("source",""))==source:
			row["tags"]=tags.duplicate()
	if game.CONDITIONS.ends_concentration(player_conditions) and not player_concentration.is_empty():
		game._clear_faerie_fire()
		player_concentration.clear()
		game._refresh_player_ac()
	if game.CONDITIONS.exhaustion_level(player_conditions)>=6:
		game.player_hp=0
	game.player_hp=mini(game.player_hp,_effective_player_max_hp())
	_save_combat_status()
	game._refresh_condition_icons()
	game._update_combat_hud()
	return true

func clear_player_condition(id:String,source:String="") -> void:
	player_conditions=game.CONDITIONS.remove_condition(player_conditions,id,source)
	_save_combat_status()
	game._refresh_condition_icons()

func _effective_player_max_hp()->int:
	return maxi(1,int(game.player_max_hp/2)) if game.CONDITIONS.exhaustion_level(player_conditions)>=4 else game.player_max_hp

func _player_skill_bonus(skill:String)->int:
	if not bool(game.player_character.get("complete",false)):
		return 0
	return game.CORE.skill_modifier(skill,game.player_character.get("scores",{}),
		game.CHAR_PROFILE.skills_for(game.player_character),1,game.player_character.get("expertise",[]) if game._hero_class=="Rogue" else [])

func _guided_skill_bonus(skill:String)->int:
	var bonus=_player_skill_bonus(skill)
	if skill=="Stealth" and float(game.origin_actions.monk_effects.get("pass_without_trace",0.0))>0.0:bonus+=10
	if game.class_effect_active("Guidance"):
		bonus+=game.rng.randi_range(1,4)
		end_concentration()
	return bonus

func _player_passive_perception()->int:
	if not bool(game.player_character.get("complete",false)):return 10
	var skills:Array=game.CHAR_PROFILE.skills_for(game.player_character)
	return game.CORE.passive_check("Perception",game.player_character.get("scores",{}),
		skills,1,[],false,false)

func _can_hide_now()->bool:
	if not is_instance_valid(game.enemies) or not is_instance_valid(game.player):return false
	var natural:bool=game._cover_at(game.player.global_position)=="canopy"
	var light:int=game._light_at(game.player.global_position)
	var mask:bool=(game.player_racial_profile.get("traits",[]) as Array).has("mask_of_the_wild")
	for mob in game.enemies.mobs:
		if int(mob.get("hp",0))<=0:continue
		if game.enemies.mob_raw_can_see_player(mob):
			var body:CharacterBody3D=mob.get("body",null)
			if is_instance_valid(body):
				var distance_ft:float=game.enemies.flat_distance(body.global_position,game.player.global_position)/game.FOOT
				if float(mob.get("stats",{}).get("blindsight_ft",0.0))>=distance_ft and distance_ft>0.0:return false
			if not game.STEALTH.can_hide(true,light,natural,mask):return false
	return true

func _player_perception_search()->void:
	var disadvantage:bool=game.LIGHTING.perception_disadvantage(
		game._light_at(game.player.global_position),0.0,game.player_racial_profile)
	var check:Dictionary=game.STEALTH.perception(game.rng,_guided_skill_bonus("Perception"),
		preload("res://more_spells.gd").check_advantage(game,"WIS"),disadvantage,str(game.player_character.get("race",""))=="Halfling")
	var found:int=0
	if is_instance_valid(game.enemies):
		for mob in game.enemies.mobs:
			if not bool(mob.get("hidden",false)) or int(mob.get("hp",0))<=0:continue
			var body:CharacterBody3D=mob.get("body",null)
			if not is_instance_valid(body) or _line_blocked(game.player,body):continue
			if not game.LIGHTING.visible(game._light_at(body.global_position),
				game.enemies.flat_distance(game.player.global_position,body.global_position)/game.FOOT,
				game.player_racial_profile):continue
			if game.STEALTH.notice_hidden(int(mob.get("stealth_total",0)),int(check.total)):
				mob["spotted_by_player"]=true
				found+=1
	game._spend_primary_action()
	game._show_combat_notice("Search %d: detected %d hiding creature(s)" % [int(check.total),found])

func _player_size()->String:
	return str(game.player_racial_profile.get("size","Medium"))

func start_concentration(spell:String,duration:float=-1.0)->void:
	game._clear_faerie_fire()
	player_concentration={"spell":spell,"remaining":duration}
	_save_combat_status()
	game._refresh_condition_icons()

func end_concentration()->void:
	game._clear_faerie_fire()
	player_concentration.clear()
	game._refresh_player_ac()
	_save_combat_status()
	game._refresh_condition_icons()

func _player_repeat_save(row:Dictionary)->bool:
	var ability:String=str(row.get("save_ability",""))
	if ability=="":return false
	var mods:Dictionary=game.CONDITIONS.saving_throw_modifiers(player_conditions,ability,
		str(game.player_character.get("race","")),str(game.player_character.get("subrace","")),
		row.get("tags",[]))
	if bool(mods.auto_fail):return false
	var roll:Dictionary=game.CORE.roll_d20(game.rng,
		game.CHAR_PROFILE.saving_throw_bonus(game.player_character,game._hero_class,ability)+game._spell_save_bonus(),
		bool(mods.advantage) or (str(row.get("id","")) in ["charmed","frightened"] and game._protected_effect_source(str(row.get("source","")))),bool(mods.disadvantage),str(game.player_character.get("race",""))=="Halfling")
	return int(roll.total)>=int(row.get("save_dc",0))

func _advance_combat_status(dt:float)->void:
	player_conditions=game.CONDITIONS.advance(player_conditions,dt)
	player_conditions=game.CONDITIONS.resolve_repeat_saves(player_conditions,dt,_player_repeat_save)
	preload("res://fighter_features.gd").tick(game,dt)
	var old_shield=game.class_effect_active("Shield")
	var spell_armor_before=game.class_effect_active("Shield of Faith") or game.class_effect_active("Mage Armor")
	game.player_actions=game.ACTIONS.tick(game.player_actions,dt)
	if game._is_shifter_monk() and float(game.player_actions.get("action",0.0))<=0.0:game.monk_bonus_ready=false
	game._advance_grease(dt)
	if float(game.player_actions.get("action",0.0))<=0.0:game.last_action_spell_level=-1
	if float(game.player_actions.get("bonus",0.0))<=0.0:game.last_bonus_was_spell=false
	for spell in game.class_spell_effects.keys():
		var left=float(game.class_spell_effects[spell])-dt
		if left<=0.0:
			game.class_spell_effects.erase(spell)
			if spell=="False Life":game.player_temp_hp=0
		else:game.class_spell_effects[spell]=left
	game.offhand_followup_left=maxf(0.0,game.offhand_followup_left-dt)
	game.war_priest_followup_left=maxf(0.0,game.war_priest_followup_left-dt)
	game.rogue_sneak_attack_left=maxf(0.0,game.rogue_sneak_attack_left-dt)
	game._update_divine_sense(dt)
	game.attack=float(game.player_actions.get("action",0.0))
	if game.CONDITIONS.ends_concentration(player_conditions) and not player_concentration.is_empty():
		game._clear_faerie_fire()
		player_concentration.clear()
	if not player_concentration.is_empty():
		var duration:float=float(player_concentration.get("remaining",-1.0))
		if duration>=0.0:
			duration-=dt
			if duration<=0.0:
				game._clear_faerie_fire()
				player_concentration.clear()
			else:
				player_concentration["remaining"]=duration
	if game.class_effect_active("Witch Bolt") and not game._witch_bolt_connected():end_concentration()
	game._sync_fog_cloud_visual()
	game._sync_spell_light()
	game._scan_detect_magic(dt)
	if old_shield!=game.class_effect_active("Shield") or spell_armor_before != (game.class_effect_active("Shield of Faith") or game.class_effect_active("Mage Armor")):
		game._refresh_player_ac()
	if player_stand_left>0.0:
		player_stand_left=maxf(0.0,player_stand_left-dt)
		if player_stand_left==0.0:
			player_conditions=game.CONDITIONS.remove_condition(player_conditions,"prone")
	_combat_save_elapsed+=dt
	_status_refresh_elapsed+=dt
	if _combat_save_elapsed>=5.0:
		_combat_save_elapsed=0.0
		_save_combat_status()
	if _status_refresh_elapsed>=1.0:
		_status_refresh_elapsed=0.0
		game._refresh_condition_icons()

func _nearest_visible_target(max_distance:float)->CharacterBody3D:
	if not is_instance_valid(game.enemies) or not is_instance_valid(game.player):return null
	var nearest:CharacterBody3D
	var shortest:float=max_distance
	for mob in game.enemies.mobs:
		var target:CharacterBody3D=mob.get("body",null)
		if not is_instance_valid(target) or not game.enemies.target_is_alive(target):continue
		var distance:float=game.enemies.flat_distance(game.player.global_position,target.global_position)
		if distance<shortest and _player_can_see(target):
			shortest=distance
			nearest=target
	return nearest

func _refresh_enemy_visibility()->void:
	# v291: Do not hide creature bodies based on illumination, cover, hidden
	# state, magical darkness or the player's line of sight. These remain
	# independent combat/perception rules rather than rendering filters.
	if not is_instance_valid(game.enemies):return
	for mob in game.enemies.mobs:
		var target:CharacterBody3D=mob.get("body",null)
		if is_instance_valid(target):target.visible=true

func _line_blocked(observer:CharacterBody3D,target:CharacterBody3D)->bool:
	if not is_instance_valid(observer) or not is_instance_valid(target):return true
	var origin:Vector3=observer.global_position+Vector3.UP*1.2
	var destination:Vector3=target.global_position+Vector3.UP*1.2
	var query=PhysicsRayQueryParameters3D.create(origin,destination)
	query.collision_mask&=~4 # trees/rocks (layer 3) block movement only
	query.exclude=[observer.get_rid(),target.get_rid()]
	return not game.get_world_3d().direct_space_state.intersect_ray(query).is_empty()

func _player_can_see(target:CharacterBody3D)->bool:
	if not is_instance_valid(target) or not is_instance_valid(game.player):return false
	var distance_ft:float=game.enemies.flat_distance(game.player.global_position,target.global_position)/game.FOOT
	var blocked:bool=_line_blocked(game.player,target) or game.fog_obscures(game.player.global_position+Vector3.UP,target.global_position+Vector3.UP) \
		or preload("res://more_spells.gd").darkness_blocks(game,game.player.global_position+Vector3.UP,target.global_position+Vector3.UP)
	var mob:Dictionary=game.enemies.mob_for_target(target)
	if not game._faerie_fire_marks(target) and game.CONDITIONS.has_condition(mob.get("conditions",[]),"invisible"):return false
	var target_light:int=maxi(game.LIGHTING.DIM,game._light_at(target.global_position)) if game._faerie_fire_marks(target) else game._light_at(target.global_position)
	if not game.LIGHTING.visible(target_light,distance_ft,game.player_racial_profile,blocked):return false
	if bool(mob.get("hidden",false)) and not bool(mob.get("spotted_by_player",false)):
		var natural:bool=game._cover_at(target.global_position)=="canopy"
		var traits:Array=mob.get("racial_profile",{}).get("traits",[])
		if not game.STEALTH.can_hide(true,target_light,natural,traits.has("mask_of_the_wild")):
			mob["spotted_by_player"]=true
		elif not game.STEALTH.notice_hidden(int(mob.get("stealth_total",0)),_player_passive_perception()):
			return false
	return true

func _regenerate_hub_mana(delta:float)->void:
	if not game.hub_mode or delta<=0.0:return
	var resources:Dictionary=game.rest_state.get("resources",{}).duplicate(true)
	if not resources.has(game.CLASS_CASTING.MANA):return
	var pool:Dictionary=resources[game.CLASS_CASTING.MANA].duplicate(true)
	var maximum:int=int(pool.get("max",0))
	var remaining:int=int(pool.get("remaining",0))
	if maximum<=remaining:
		_hub_mana_regen_fraction=0.0
		return
	# Hub-only recovery: 100 mana per real second, clamped to the character's
	# actual pool maximum. Combat/world regeneration remains unchanged.
	_hub_mana_regen_fraction+=delta*100.0
	var gained:int=floori(_hub_mana_regen_fraction)
	if gained<=0:return
	var updated:int=mini(maximum,remaining+gained)
	pool["remaining"]=updated
	resources[game.CLASS_CASTING.MANA]=pool
	game.rest_state["resources"]=resources
	_hub_mana_regen_fraction=0.0 if updated>=maximum else _hub_mana_regen_fraction-float(gained)

func leave_hiding()->void:
	player_hidden=false
	player_stealth_total=-1
	game._sync_crouch_stance()
	game._refresh_condition_icons()
	_save_combat_status()
	game._update_combat_hud()
	game._show_combat_notice("No longer hiding")
