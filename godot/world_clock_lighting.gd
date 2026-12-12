extends Node
## Clock lifecycle and world illumination; preserves existing rule helpers.
const CLOCK=preload("res://gameplay_clock.gd")
var game:Node3D
var world_clock = CLOCK.new()
var _light_update_elapsed:=0.0
var _clock_save_elapsed:=0.0
var _last_darkvision_visual:bool=false
var _weather:String="clear"
var _light_sources:Array=[]
var spell_light:OmniLight3D
var spell_light_source:=-1

func _ready()->void:
	game=get_parent()

func _persist_world_clock()->void:
	if not game.combat_arena_mode:world_clock.save_state(game._combat_owner_key())

func advance_wait(seconds:float)->void:
	# Explicit waiting advances world and rule timers, but not movements or source
	# animation playback. Rest-specific recharge belongs to Phase 4.
	var amount:float=maxf(0.0,seconds)
	if amount<=0.0:return
	world_clock.wait_seconds(amount)
	game._advance_combat_status(amount)
	game._shifter_tick(amount)
	var exhaustion:int=game.REST.advance_survival(game.rest_state,world_clock.elapsed,game.CORE.modifier(game.CHAR_PROFILE.score(game.player_character,"CON")),game.rng,false,game.CONDITIONS.exhaustion_level(game.player_conditions))
	if exhaustion>0:game._gain_survival_exhaustion(exhaustion)
	if is_instance_valid(game.enemies):
		for mob in game.enemies.mobs:
			mob["attack_cooldown"]=maxf(0.0,float(mob.get("attack_cooldown",0.0))-amount)
			mob["actions"]=game.ACTIONS.tick(mob.get("actions",{}),amount)
			game.enemies.advance_spell_timers(mob,amount)
			mob["conditions"]=game.CONDITIONS.advance(mob.get("conditions",[]),amount)
			mob["conditions"]=game.CONDITIONS.resolve_repeat_saves(mob.get("conditions",[]),amount,game.enemies._mob_repeat_save.bind(mob))
	_persist_world_clock()
	game._save_combat_status()
	game._persist_rest_state()
	_update_world_lighting()

func _apply_gameplay_speed(rate:int)->void:
	world_clock.set_speed(rate)
	if is_instance_valid(game._pc_pause):game._pc_pause.set_speed(world_clock.speed)
	_persist_world_clock()
	if is_instance_valid(game._speed_selector):game._speed_selector.select(world_clock.speed-1)
	if is_instance_valid(game.hud):
		game.hud.gameplay_speed=world_clock.speed
		game.hud.queue_redraw()
	_update_world_clock_label()

func _simulation_blocked()->bool:
	return game._gameplay_started_once and not _simulation_active()

func _simulation_active()->bool:
	return game._gameplay_active and not ForestLoading.visible and not is_instance_valid(game.inventory_panel) and not is_instance_valid(game.loot_dialog) and not game.menu_panel.visible and not (is_instance_valid(game._pc_pause) and game._pc_pause.visible) and not (is_instance_valid(game._rest_popup) and game._rest_popup.visible) and not game.get_tree().paused

func _update_world_clock_label()->void:
	var parts:PackedStringArray=world_clock.formatted().split(" ")
	if is_instance_valid(game.hud) and parts.size()>=4:
		var clock_value:String=str(parts[2])
		if clock_value.split(":")[0].length()==1:clock_value="0"+clock_value
		var display_value:String=clock_value+" "+str(parts[3])
		if game.hud.clock_text!=display_value:
			game.hud.clock_text=display_value
			game.hud.queue_redraw()
	if is_instance_valid(game._world_time_label):
		game._world_time_label.text="%s   %dx" % [world_clock.formatted(),world_clock.speed]

func _update_world_lighting()->void:
	if game.combat_arena_mode:return
	var hour:float=world_clock.hour()
	if is_instance_valid(game._sun):
		game._sun.light_energy=game.LIGHTING.visual_energy(hour)
	if is_instance_valid(game._world_environment):
		var brightness:float=game.LIGHTING.visual_energy(hour)
		game._world_environment.environment.ambient_light_energy=0.13+0.57*brightness
		game._world_environment.environment.background_color=Color("#07101e").lerp(Color("#a5b8c2"),brightness)
	# Cheap fullscreen grayscale when viewing real darkness with Darkvision.
	# No extra shadow maps or full-resolution postprocess materials on Android.
	var darkvision_active:bool=is_instance_valid(game.player) and game.LIGHTING.racial_range_ft(game.player_racial_profile)>0.0 and _light_at(game.player.global_position)==game.LIGHTING.DARK
	game._world_environment.environment.adjustment_enabled=darkvision_active
	game._world_environment.environment.adjustment_saturation=0.0 if darkvision_active else 1.0
	_last_darkvision_visual=darkvision_active
	if is_instance_valid(game._sunlight_indicator):
		game._sunlight_indicator.visible=not game.pc_mode and is_instance_valid(game.player) and game.LIGHTING.sunlight_disadvantage(game.player_racial_profile,_sunlight_at(game.player.global_position),false)
	_update_world_clock_label()

func _cover_at(position:Vector3)->String:
	# Read deterministic source placements, rather than inspecting/rendering
	# thousands of source meshes or enabling GPU shadowmaps on Android.
	var coord:Vector2i=game._scenery_chunk_at(position)
	for dx in [-1,0,1]:
		for dz in [-1,0,1]:
			var key:Vector2i=coord+Vector2i(dx,dz)
			for job in game.chunk_jobs.get(key,[]):
				if str(job.get("kind",""))!="tree":continue
				var location:Vector3=job.get("position",Vector3.ZERO)
				var radius:float=1.75*float(job.get("scale",1.0))
				if Vector2(position.x-location.x,position.z-location.z).length_squared()<=radius*radius:
					return "canopy"
	return "open"

func register_light_source(kind:String,position:Vector3,direction:Vector3=Vector3.FORWARD)->int:
	var source:Dictionary=game.LIGHTING.source(kind,position,direction)
	if source.is_empty():return -1
	_light_sources.append(source)
	return _light_sources.size()-1

func unregister_light_source(index:int)->void:
	if index>=0 and index<_light_sources.size():_light_sources[index]={}

func _sync_spell_light()->void:
	var kind="Light" if game.class_effect_active("Light") or game.class_effect_active("Continual Flame") else ""
	if kind=="" and game._hero_class=="Artificer" and not game.tinkered_items.is_empty() and game._tinkering_item_key(game.INVENTORY.new()) in game.tinkered_items:
		kind=game.TINKERING_LIGHT
	if kind=="":
		if is_instance_valid(spell_light):
			spell_light.queue_free()
			spell_light=null
			unregister_light_source(spell_light_source)
			spell_light_source=-1
		return
	if not is_instance_valid(game.player):return
	var position=game.player.global_position+Vector3.UP*1.25
	if not is_instance_valid(spell_light):
		spell_light=OmniLight3D.new()
		spell_light.shadow_enabled=false
		game.add_child(spell_light)
		spell_light_source=register_light_source(kind,position)
	spell_light.omni_range=(40.0 if kind=="Light" else 10.0)*game.FOOT
	spell_light.light_energy=1.15 if kind=="Light" else 0.65
	spell_light.global_position=position
	if spell_light_source>=0:_light_sources[spell_light_source]=game.LIGHTING.source(kind,position)

func _illumination_blocked(origin:Vector3,target:Vector3,exclude_player:bool=false)->bool:
	var ray=PhysicsRayQueryParameters3D.create(origin+Vector3.UP*0.4,target+Vector3.UP*0.4)
	ray.collision_mask&=~4 # trees/rocks (layer 3) block movement only
	if exclude_player and is_instance_valid(game.player):ray.exclude=[game.player.get_rid()]
	return not game.get_world_3d().direct_space_state.intersect_ray(ray).is_empty()

func _light_at(position:Vector3)->int:
	if preload("res://more_spells.gd").darkened(game,position):return game.LIGHTING.MAGICAL_DARK
	var reachable:Array=[]
	for source in _light_sources:
		if not source is Dictionary or (source as Dictionary).is_empty():continue
		var origin:Vector3=source.get("position",Vector3.ZERO)
		var length_ft:float=Vector2(origin.x-position.x,origin.z-position.z).length()/game.FOOT
		if length_ft>float(source.get("bright_ft",0.0))+float(source.get("dim_ft",0.0)):continue
		if not _illumination_blocked(origin,position,str(source.get("kind","")) in ["Light",game.TINKERING_LIGHT]):reachable.append(source)
	return game.LIGHTING.local_light(game.LIGHTING.ambient(world_clock.hour()),_cover_at(position),reachable,position)

func _sunlight_at(position:Vector3)->bool:
	return game.LIGHTING.direct_sun(world_clock.hour(),_cover_at(position),_weather)

func tick_clock(dt:float,active:bool)->float:
	var time_delta:float=world_clock.advance(dt,active)
	if is_instance_valid(game.enemies):game.enemies.gameplay_speed=world_clock.speed if active else 0
	if time_delta>0.0:
		var exhaustion:int=game.REST.advance_survival(game.rest_state,world_clock.elapsed,game.CORE.modifier(game.CHAR_PROFILE.score(game.player_character,"CON")),game.rng,false,game.CONDITIONS.exhaustion_level(game.player_conditions))
		if exhaustion>0:game._gain_survival_exhaustion(exhaustion)
		_clock_save_elapsed+=dt
		_light_update_elapsed+=dt
		if _light_update_elapsed>=0.25:
			_light_update_elapsed=0.0
			_update_world_clock_label()
			_update_world_lighting()
		if _clock_save_elapsed>=5.0:
			_clock_save_elapsed=0.0
			_persist_world_clock()
			game._persist_rest_state()
	return time_delta
