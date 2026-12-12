extends Node
## Extracted world responsibility: spell_effects. Existing gameplay behavior preserved.
var game:Node3D
var grease_zones:Array[Dictionary]=[]
var campfire_extinguished:=false
var detect_magic_present:=false
var detect_magic_scan_left:=0.0
var true_strike_target:CharacterBody3D
var witch_bolt_target:CharacterBody3D
var class_spell_effects:Dictionary={}
var last_action_spell_level:=-1
var last_bonus_was_spell:=false

func _ready()->void:
	game=get_parent()

func bane_penalty(target:CharacterBody3D)->int:
	if not class_effect_active("Bane") or not is_instance_valid(target):return 0
	if target.get_instance_id() not in game.player_concentration.get("bane_targets",[]):return 0
	return game.rng.randi_range(1,4)

func _nearby_magic(visible_only:bool)->Array[String]:
	var matches:Array[String]=[]
	var radius=30.0*game.FOOT
	for mob in game.enemies.mobs:
		var body:CharacterBody3D=mob.body
		if int(mob.get("weapon_enhancement",0))<=0 or not game.enemies.target_is_alive(body):continue
		if game.player.global_position.distance_to(body.global_position)>radius:continue
		if game._line_blocked(game.player,body):continue
		if not visible_only or game._player_can_see(body):matches.append(str(mob.kind)+" weapon")
	for corpse in game.enemies.corpses:
		var body:Node3D=corpse.body
		if not is_instance_valid(body) or bool(corpse.looted) or int(corpse.enhancement)<=0:continue
		if game.player.global_position.distance_to(body.global_position)>radius:continue
		var trace=PhysicsRayQueryParameters3D.create(game.player.global_position+Vector3.UP,body.global_position+Vector3.UP*0.4)
		trace.exclude=[game.player.get_rid()]
		trace.collision_mask&=~4 # trees/rocks (layer 3) block movement only
		if not game.get_world_3d().direct_space_state.intersect_ray(trace).is_empty():continue
		if visible_only and not game.LIGHTING.visible(game._light_at(body.global_position),body.global_position.distance_to(game.player.global_position)/game.FOOT,game.player_racial_profile,false):continue
		matches.append("weapon on a corpse")
	return matches

func _scan_detect_magic(dt:float)->void:
	if not class_effect_active("Detect Magic"):
		detect_magic_present=false
		detect_magic_scan_left=0.0
		return
	detect_magic_scan_left-=dt
	if detect_magic_scan_left>0.0:return
	detect_magic_scan_left=1.0
	var sensed=not _nearby_magic(false).is_empty()
	if sensed and not detect_magic_present:game._show_combat_notice("You sense magic nearby")
	detect_magic_present=sensed

func _faerie_fire_marks(body:Node3D)->bool:
	return is_instance_valid(body) and body.has_node("FaerieFireLight")

func _inside_faerie_fire(point:Vector3,body:Node3D)->bool:
	var offset=body.global_position-point
	return absf(offset.x)<=10.0*game.FOOT and absf(offset.z)<=10.0*game.FOOT and offset.y>=-0.3 and offset.y<=20.0*game.FOOT

func _cast_faerie_fire(point:Vector3)->void:
	game.start_concentration("Faerie Fire",60.0)
	var dc=game.CLASS_CASTING.save_dc(game._hero_class,game.player_character.get("scores",{}))
	for mob in game.enemies.mobs:
		var body:CharacterBody3D=mob.get("body")
		if is_instance_valid(body) and _inside_faerie_fire(point,body) and not game._illumination_blocked(point,body.global_position,true):
			if not game.enemies._mob_saves_against_spell(mob,"DEX",dc):game._mark_faerie_fire(body)
	if _inside_faerie_fire(point,game.player):
		var mods=game.CONDITIONS.saving_throw_modifiers(game.player_conditions,"DEX",str(game.player_character.get("race","")),str(game.player_character.get("subrace","")),["magic"])
		var roll=game.CORE.roll_d20(game.rng,game.CHAR_PROFILE.saving_throw_bonus(game.player_character,game._hero_class,"DEX")+_spell_save_bonus(),bool(mods.advantage),bool(mods.disadvantage))
		if bool(mods.auto_fail) or int(roll.total)<dc:
			game._mark_faerie_fire(game.player)
			game._reveal_attack_noise()
	game._show_combat_notice("Faerie Fire outlined %d creatures" % game.faerie_fire_lights.size())

func _cast_fog_cloud(point:Vector3, level := 1)->void:
	game.start_concentration("Fog Cloud",3600.0)
	game.player_concentration["point"]=point
	game.player_concentration["radius"] = 20.0 * game.FOOT * level
	game._sync_fog_cloud_visual()
	game._show_combat_notice("Fog Cloud cast")

func fog_obscures(origin:Vector3,destination:Vector3)->bool:
	if str(game.player_concentration.get("spell",""))!="Fog Cloud" or not game.player_concentration.has("point"):return false
	return game.CLASS_CASTING.segment_intersects_sphere(origin,destination,game.player_concentration.point,float(game.player_concentration.get("radius", 20.0 * game.FOOT)))

func _resolve_sleep(point:Vector3,hp_pool:int)->int:
	class_spell_effects.erase("Sanctuary")
	var candidates:Array[Dictionary]=[]
	for mob in game.enemies.mobs:
		var body:CharacterBody3D=mob.body
		var identity:Dictionary=mob.get("racial_profile",{})
		if not game.enemies.target_is_alive(body) or body.global_position.distance_to(point)>20.0*game.FOOT:continue
		if game.CONDITIONS.has_condition(mob.get("conditions",[]),"unconscious"):continue
		if game.CONDITIONS.prevented_by_immunity("unconscious",str(identity.get("race","")),str(identity.get("subrace","")),["magical_sleep"]):continue
		if str(mob.get("stats",{}).get("creature_type",""))=="undead" or bool(mob.get("stats",{}).get("charm_immune",false)):continue
		candidates.append({"body":body,"hp":int(mob.hp)})
	if game.player_hp>0 and game.player.global_position.distance_to(point)<=20.0*game.FOOT and not game.CONDITIONS.has_condition(game.player_conditions,"unconscious") and not game.CONDITIONS.prevented_by_immunity("unconscious",str(game.player_character.get("race","")),str(game.player_character.get("subrace","")),["magical_sleep"]):
		candidates.append({"body":game.player,"hp":game.player_hp})
	candidates.sort_custom(func(a:Dictionary,b:Dictionary)->bool:return int(a.hp)<int(b.hp))
	var affected=0
	for entry in candidates:
		var hp=int(entry.hp)
		if hp>hp_pool:break
		hp_pool-=hp
		if entry.body==game.player:
			game.apply_player_condition("unconscious","Sleep",60.0,"",0,["magical_sleep"])
		else:
			game.enemies.apply_target_condition(entry.body,"unconscious","Sleep",60.0)
		affected+=1
	game._show_combat_notice("Sleep affected %d creatures" % affected)
	return affected

func _spell_area_visible(point: Vector3) -> bool:
	return game.combat_arena_mode or game.bounty_area_mode or game.chunk_keep.has(game._scenery_chunk_at(point))

func _create_grease(point: Vector3, dc: int) -> void:
	grease_zones.append({"point": point, "remaining": 60.0, "dc": dc, "checks": {}})
	_advance_grease(0.0)
	game._show_combat_notice("Grease cast")

func _grease_marker(point: Vector3) -> MeshInstance3D:
	var marker=MeshInstance3D.new()
	var plane=PlaneMesh.new()
	plane.size=Vector2.ONE*10.0*game.FOOT
	marker.mesh=plane
	var material=StandardMaterial3D.new()
	material.albedo_color=Color(0.43,0.34,0.12,0.48)
	material.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
	marker.material_override=material
	marker.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	game.add_child(marker)
	marker.global_position=point+Vector3.UP*0.025
	return marker

func _advance_grease(dt:float)->void:
	if grease_zones.is_empty():return
	var bodies:Array[CharacterBody3D]=[game.player]
	for mob in game.enemies.mobs:
		if game.enemies.target_is_alive(mob.body):bodies.append(mob.body)
	for index in range(grease_zones.size()-1,-1,-1):
		var zone=grease_zones[index]
		zone.remaining=float(zone.remaining)-dt
		var marker= zone.get("marker") as MeshInstance3D
		if zone.remaining<=0.0:
			if is_instance_valid(marker): marker.queue_free()
			grease_zones.remove_at(index)
			continue
		if _spell_area_visible(zone.point):
			if not is_instance_valid(marker): zone["marker"] = _grease_marker(zone.point)
		elif is_instance_valid(marker):
			marker.queue_free()
			zone.erase("marker")
		var checks:Dictionary=zone.checks
		for body in bodies:
			var id=body.get_instance_id()
			if not game.CLASS_CASTING.in_grease(body.global_position,zone.point,game.FOOT):
				checks.erase(id)
				continue
			var remaining=float(checks.get(id,0.0))-dt
			if remaining>0.0:
				checks[id]=remaining
				continue
			checks[id]=game.ACTIONS.ROUND_SECONDS
			if body==game.player:
				var mods=game.CONDITIONS.saving_throw_modifiers(game.player_conditions,"DEX",str(game.player_character.get("race","")),str(game.player_character.get("subrace","")),["magic"])
				var roll=game.CORE.roll_d20(game.rng,game.CHAR_PROFILE.saving_throw_bonus(game.player_character,game._hero_class,"DEX")+_spell_save_bonus(),bool(mods.advantage),bool(mods.disadvantage))
				if bool(mods.auto_fail) or int(roll.total)<int(zone.dc):game.apply_player_condition("prone","Grease")
			else:
				var mob:Dictionary=game.enemies.mob_for_target(body)
				if not game.enemies._mob_saves_against_spell(mob,"DEX",int(zone.dc)):game.enemies.apply_target_condition(body,"prone","Grease")

func grease_movement_factor(point:Vector3)->float:
	for zone in grease_zones:
		if game.CLASS_CASTING.in_grease(point,zone.point,game.FOOT):return 0.5
	return 1.0

func _loaded_campfire()->Node3D:
	return game.scenery_root.find_child("TavernCampfire",true,false) as Node3D

func _water_area_half_width(level: int) -> float:
	return (15.0 + 2.5 * maxi(0, level - 1)) * game.FOOT

func _water_area_contains(center:Vector3,point:Vector3,level:=1)->bool:
	var offset=point-center
	var extent= _water_area_half_width(level)
	return absf(offset.x)<=extent and absf(offset.z)<=extent and absf(offset.y)<=extent

func _apply_water_area(point:Vector3, level := 1)->void:
	if game.water_ground_mode=="Rain on area":
		var fire=_loaded_campfire()
		if is_instance_valid(fire) and _water_area_contains(point,fire.global_position,level):
			fire.extinguish()
			campfire_extinguished=true
		game._show_combat_notice("Rain fell in the selected area")
	elif game.water_ground_mode=="Clear fog in area":
		if class_effect_active("Fog Cloud") and game.player_concentration.has("point") and _water_area_contains(point,game.player_concentration.point,level):
			game.end_concentration()
			game._sync_fog_cloud_visual()
		game._show_combat_notice("Water destroyed in the selected area")

func _thaumaturgy_sound(point:Vector3)->void:
	var data=PackedByteArray()
	var sample_count=4800
	data.resize(sample_count*2)
	var local_rng=RandomNumberGenerator.new()
	local_rng.seed=7731
	for i in sample_count:
		var envelope=pow(1.0-float(i)/sample_count,3.0)
		var tone=sin(TAU*57.0*float(i)/16000.0)
		var sample=roundi((tone*0.65+local_rng.randf_range(-0.35,0.35))*envelope*16000.0)
		data.encode_s16(i*2,sample)
	var stream=AudioStreamWAV.new()
	stream.format=AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate=16000
	stream.data=data
	var emitter=AudioStreamPlayer3D.new()
	emitter.stream=stream
	emitter.max_distance=30.0
	game.add_child(emitter)
	emitter.global_position=point
	emitter.finished.connect(emitter.queue_free)
	emitter.play()
	game.enemies.register_spell_noise(point)
	game._show_combat_notice("Thaumaturgy: thunderclap")

func protected_from_creature(mob:Dictionary)->bool:
	return class_effect_active("Protection from Evil and Good") and str(mob.get("stats",{}).get("creature_type","")).to_lower() in game.CLASS_CASTING.PROTECTED_CREATURE_TYPES

func _protected_effect_source(source:String)->bool:
	if not class_effect_active("Protection from Evil and Good") or not source.begins_with("enemy:") or not is_instance_valid(game.enemies):return false
	var id=source.trim_prefix("enemy:").to_int()
	for mob in game.enemies.mobs:
		var body:CharacterBody3D=mob.body
		if is_instance_valid(body) and body.get_instance_id()==id:return protected_from_creature(mob)
	return false

func _cast_class_spell(spell:String,damage_type:String="",area_direction:=Vector2.ZERO,past_cast_time:=false,action_already_spent:=false)->void:
	if spell=="Chromatic Orb" and damage_type not in game.CLASS_CASTING.ORB_DAMAGE_TYPES:return
	if spell=="Command" and damage_type not in game.CLASS_CASTING.COMMANDS:return
	if spell in ["Shield","Magic Missile","Acid Splash","Bane","Create or Destroy Water","Thaumaturgy"] or game.CLASS_CASTING.is_ground_spell(spell):return
	var reason=game._cast_blocker(spell, false, action_already_spent)
	if not reason.is_empty():
		game._show_combat_notice(spell+" — "+reason)
		return
	var detail=game.CLASS_CASTING.SPELLS.detail(spell)
	var seconds= float(detail.get("casting_seconds", 0.0))
	if seconds > game.ACTIONS.ROUND_SECONDS and not past_cast_time:
		game._confirm_extended_cast(spell, damage_type, area_direction, seconds)
		return
	var target:CharacterBody3D=null
	if str(detail.get("target",""))=="enemy":target=game._selected_enemy(float(detail.range)*game.FOOT)
	if str(detail.get("target",""))=="enemy":
		if not is_instance_valid(target) or not game.enemies.target_is_alive(target):
			game._show_combat_notice("No visible target in range")
			return
		if not game._player_can_see(target):
			game._show_combat_notice("Target is not visible")
			return
		# Sacred Flame ignores cover for its Dexterity saving throw (2014 PHB).
		# Physical line-blocking remains for ordinary ranged attacks.
		if spell!="Sacred Flame" and game._line_blocked(game.player,target):
			game._show_combat_notice("Target behind cover")
			return
	if target!=null and not game._can_attack_target(target):return
	var cantrip= bool(detail.get("cantrip", false))
	var level= 0 if cantrip else game._spend_casting_slot(spell)
	if not cantrip and level == 0: return
	var cost=game.CLASS_CASTING.action_cost(spell)
	if not action_already_spent:
		if cost=="action":game._spend_primary_action()
		else:game.player_actions=game.ACTIONS.spend(game.player_actions,cost)
	if cost=="action":last_action_spell_level=level
	if cost=="bonus":last_bonus_was_spell=true
	preload("res://combat_sound.gd").cast_spell(game,spell,damage_type if spell=="Chromatic Orb" else str((detail.get("damage",[0,0,""]) as Array)[2]) if detail.has("damage") else "")
	if spell!="Sacred Flame" and not bool(detail.get("area",false)):
		game._play_cantrip_visual(spell,target,damage_type)
	if target!=null and spell=="Command":
		var dc=game.CLASS_CASTING.save_dc(game._hero_class,game.player_character.get("scores",{}))
		var obeyed:bool=game.enemies.command_target(target,damage_type,dc)
		class_spell_effects.erase("Sanctuary")
		game._reveal_attack_noise()
		game._show_combat_notice("Command: "+damage_type if obeyed else "Command had no effect")
	elif target!=null and spell=="True Strike":
		game.start_concentration("True Strike",2.0*game.ACTIONS.ROUND_SECONDS)
		true_strike_target=target
		game._show_combat_notice("True Strike ready in six seconds")
	elif target!=null:
		var strike=game.CLASS_CASTING.strike_profile(game._hero_class,game.player_character.get("scores",{}),spell,level,int(game.player_character.get("level",1)))
		strike["spell"]=spell
		strike["spell_level"]=level
		if spell=="Chromatic Orb":strike["attack_type"]=damage_type
		if spell=="Shocking Grasp":
			strike["advantage"]=bool(game.enemies.mob_for_target(target).get("stats",{}).get("metal_armor",false))
		if detail.get("attack",false) and not strike.melee:
			strike["disadvantage"]=game._has_adjacent_ranged_threat()
		var hit:bool=false
		if spell=="Sacred Flame":
			# The saved-for-zero-damage case is still a successful cast.
			# Resolve the 2014 DEX save once, then display the SAME result.
			var before_hp:int=int(game.enemies.get_target_stats(target).get("hp",0))
			strike["conditions"]=game.player_conditions
			strike["disadvantage"]=false
			var result:Dictionary=game.enemies.damage_target(target,strike)
			game._reveal_attack_noise()
			if bool(result.get("valid",false)):
				var saved:bool=bool(result.get("saved",false))
				var dealt:int=int(result.get("damage",0))
				var defeated:bool=bool(result.get("defeated",false))
				game.sacred_flame_cast_count+=1
				game.sacred_flame_last_result={"saved":saved,"damage":dealt,"defeated":defeated,"hp_before":before_hp,"target":target}
				game._play_sacred_flame_visual(target,saved,dealt,game.sacred_flame_cast_count)
				game._play_sacred_flame_cast_animation()
				game._show_combat_notice("Sacred Flame: DEX save - no damage" if saved else "Sacred Flame: %d radiant damage%s" % [dealt," (defeated)" if defeated else ""])
				hit=not saved
				game._refresh_target()
		else:
			hit=game._resolve_player_strike(target,strike)
		if spell=="Witch Bolt" and hit and game.enemies.target_is_alive(target):
			game.start_concentration("Witch Bolt",60.0)
			witch_bolt_target=target
	elif bool(detail.get("area",false)):
		_cast_self_area(spell, area_direction, level)
	elif detail.has("heal"):
		var healing:int=maxi(1,game.COMBAT.damage_roll(game.rng, {"damage_dice":level,"damage_sides":int(detail.heal[1])})+game.CLASS_CASTING.casting_modifier(game._hero_class,game.player_character.get("scores",{})))
		var previous=game.player_hp
		game.player_hp=mini(game._effective_player_max_hp(),game.player_hp+healing)
		game._show_combat_notice("%s restored %d HP" % [spell,game.player_hp-previous])
	else:
		var duration=float(detail.get("duration",0.0))
		if bool(detail.get("concentration",false)):
			game.start_concentration(spell,duration)
		else:
			class_spell_effects[spell]=duration
		if spell=="Expeditious Retreat":game.player_actions["dash"]=game.ACTIONS.ROUND_SECONDS
		if spell=="Light":game._sync_spell_light()
		if spell=="False Life":
			game.player_temp_hp=maxi(game.player_temp_hp,game.rng.randi_range(1,4)+4+5*maxi(0,level-1))
		game._refresh_player_ac()
		game._show_combat_notice(spell+" cast")
		if spell=="Detect Magic":_scan_detect_magic(0.0)
	game._save_combat_status()
	game._update_combat_hud()
	game._abilities_popup.hide()

func _cast_self_area(spell: String, forward := Vector2.ZERO, level := 1) -> void:
	class_spell_effects.erase("Sanctuary")
	if forward == Vector2.ZERO:
		var locked= game._selected_enemy(15.0 * game.FOOT)
		if is_instance_valid(locked): forward = game._spell_direction(locked.global_position)
		if forward == Vector2.ZERO:
			var facing= game.player.global_transform.basis.z
			forward = Vector2(facing.x, facing.z).normalized()
	game._play_spell_area_visual(spell,game.player.global_position+Vector3(forward.x,0,forward.y)*15.0*game.FOOT if spell=="Burning Hands" else game.player.global_position)
	var targets:Array[CharacterBody3D]=[]
	for mob in game.enemies.mobs:
		var target:CharacterBody3D=mob.body
		if not game.enemies.target_is_alive(target):continue
		var offset=target.global_position-game.player.global_position
		if absf(offset.y)>15.0*game.FOOT:continue
		if not game.CLASS_CASTING.in_self_area(spell,Vector2(offset.x,offset.z),forward,game.FOOT):continue
		if game._line_blocked(game.player,target) or not game._can_attack_target(target):continue
		# Evocation, Sculpt Spells: creatures you have charmed are spared from your evocation spells.
		if preload("res://wizard_school.gd").school(game)=="School of Evocation" and int(game.player_character.get("level",1))>=2 and game.CONDITIONS.has_condition(mob.get("conditions",[]),"charmed"):continue
		targets.append(target)
	var strike=game.CLASS_CASTING.strike_profile(game._hero_class,game.player_character.get("scores",{}),spell,level,int(game.player_character.get("level",1)))
	strike["shared_damage"]=game.COMBAT.damage_roll(game.rng,strike)
	strike["half_damage_on_save"]=true
	var total=0
	for target in targets:
		var result:Dictionary=game.enemies.damage_target(target,strike)
		total+=int(result.damage)
		if spell=="Thunderwave" and not bool(result.get("saved",true)) and game.enemies.target_is_alive(target):
			var away=target.global_position-game.player.global_position
			away.y=0.0
			if away.length_squared()>0.001:target.move_and_collide(away.normalized()*(10.0*game.FOOT))
	game._reveal_attack_noise()
	game._show_combat_notice("%s: %d targets, %d damage" % [spell,targets.size(),total])

func try_shield_reaction(roll:Dictionary)->bool:
	if not game.auto_shield_armed or class_effect_active("Shield") or not bool(roll.get("hit",false)):return false
	if game.CLASS_CASTING.preferred_reaction(game._reaction_priority, ["Shield"]) != "Shield": return false
	if int(roll.get("natural",0))==20 or int(roll.get("total",0))>=game._current_player_ac()+5:return false
	if not game._cast_blocker("Shield").is_empty():return false
	if game._spend_casting_slot("Shield") == 0: return false
	game.player_actions=game.ACTIONS.spend(game.player_actions,"reaction")
	class_spell_effects["Shield"]=game.ACTIONS.ROUND_SECONDS
	game._play_cantrip_visual("Shield")
	game._refresh_player_ac()
	game._save_combat_status()
	return true

func class_effect_active(spell:String)->bool:
	return float(class_spell_effects.get(spell,0.0))>0.0 or str(game.player_concentration.get("spell",""))==spell

func _spell_attack_bonus()->int:
	return game.rng.randi_range(1,4) if class_effect_active("Bless") else 0

func _spell_save_bonus()->int:
	if class_effect_active("Bless"):return game.rng.randi_range(1,4)
	if class_effect_active("Resistance"):
		# Capture the bonus before ending the one-use concentration spell.
		var bonus=game.rng.randi_range(1,4)
		game.end_concentration()
		return bonus
	return 0

func _apply_true_strike(target:CharacterBody3D,strike:Dictionary)->void:
	if not class_effect_active("True Strike") or not is_instance_valid(true_strike_target) or target!=true_strike_target:return
	var left=float(game.player_concentration.get("remaining",0.0))
	if left<=0.0 or left>game.ACTIONS.ROUND_SECONDS:return
	strike["advantage"]=true
	true_strike_target=null
	game.end_concentration()

func _witch_bolt_connected()->bool:
	return class_effect_active("Witch Bolt") and game.enemies.target_is_alive(witch_bolt_target) and game.player.global_position.distance_to(witch_bolt_target.global_position)<=30.0*game.FOOT and not game._line_blocked(game.player,witch_bolt_target)

func _sustain_witch_bolt()->void:
	if not _witch_bolt_connected() or not game.ACTIONS.available(game.player_actions,game.player_conditions):return
	game.player_actions=game.ACTIONS.spend(game.player_actions)
	last_action_spell_level=-1
	var strike:Dictionary={"automatic_hit":true,"shared_damage":game.rng.randi_range(1,12),"attack_type":"lightning","melee":false}
	game._play_cantrip_visual("Witch Bolt",witch_bolt_target)
	var result:Dictionary=game.enemies.damage_target(witch_bolt_target,strike)
	if bool(result.get("defeated",false)):game.end_concentration()
	game._reveal_attack_noise()
	game._show_combat_notice("Witch Bolt dealt %d lightning damage" % int(result.damage))
	game._save_combat_status()
