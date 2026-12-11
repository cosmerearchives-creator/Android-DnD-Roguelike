extends Node3D
const LIGHT=preload("res://world_illumination.gd")
const CLOCK=preload("res://gameplay_clock.gd")
const ACTIONS=preload("res://combat_action_rules.gd")
var failures:Array[String]=[]
func _ready()->void:
	process_mode=Node.PROCESS_MODE_ALWAYS
	call_deferred("run")
func check(value:bool,reason:String)->void:
	if not value:failures.append(reason)
func run()->void:
	var world=get_node("Room")
	await get_tree().process_frame
	world.set_process(false)
	world.set_physics_process(false)
	world.enemies.set_physics_process(false)
	world.menu_panel.hide()
	world._gameplay_active=true
	world._gameplay_started_once=true
	ForestLoading.finish()
	check(world.world_clock==world.clock_lighting.world_clock,"clock has one owner")
	world.world_clock.elapsed=0
	world._apply_gameplay_speed(1)
	check(is_equal_approx(world.clock_lighting.tick_clock(2,true),2.0),"normal time tick")
	world._apply_gameplay_speed(3)
	check(is_equal_approx(world.clock_lighting.tick_clock(2,true),6.0) and world.hud.gameplay_speed==3,"scaled clock and HUD speed")
	var elapsed:float=world.world_clock.elapsed
	check(world.clock_lighting.tick_clock(2,false)==0 and world.world_clock.elapsed==elapsed and world.enemies.gameplay_speed==0,"paused time and enemy speed")
	world.menu_panel.show()
	check(not world._simulation_active() and world._simulation_blocked(),"menu blocks simulation")
	world.menu_panel.hide()
	check(world._simulation_active(),"simulation resumes")
	world._persist_world_clock()
	var loaded:=CLOCK.new()
	loaded.load_state(world._combat_owner_key())
	check(loaded.elapsed==elapsed and loaded.speed==3,"owner clock persistence")
	var other:=CLOCK.new()
	other.load_state("different-character")
	check(other.elapsed==0,"clock owner isolation")
	world._apply_gameplay_speed(1)
	world.player_actions=ACTIONS.spend(ACTIONS.initial())
	var position:Vector3=world.player.position
	world.advance_wait(6)
	check(is_equal_approx(world.world_clock.elapsed,elapsed+6) and ACTIONS.available(world.player_actions),"wait advances clock and action timers")
	check(world.player.position==position,"waiting does not move player")
	world.player.position=Vector3(-40,0,-40)
	world._light_sources.clear()
	world.world_clock.elapsed=4*3600
	world._weather="clear"
	check(world._light_at(world.player.position)==LIGHT.BRIGHT and world._sunlight_at(world.player.position),"midday open light and sunlight")
	var chunk:Vector2i=world._scenery_chunk_at(world.player.position)
	world.scenery_stream.chunk_jobs[chunk]=[{"kind":"tree","position":world.player.position,"scale":1.0}]
	check(world._cover_at(world.player.position)=="canopy" and world._light_at(world.player.position)==LIGHT.DIM and not world._sunlight_at(world.player.position),"canopy mechanical shade")
	world.scenery_stream.chunk_jobs.erase(chunk)
	world._weather="cloudy"
	check(not world._sunlight_at(world.player.position),"weather sunlight exclusion")
	world._weather="clear"
	world.world_clock.elapsed=15*3600
	check(world._light_at(world.player.position)==LIGHT.DARK,"night mechanical darkness")
	world.player_racial_profile={"traits":["darkvision"]}
	world._update_world_lighting()
	check(world._last_darkvision_visual and world._world_environment.environment.adjustment_enabled and world._world_environment.environment.adjustment_saturation==0,"darkvision grayscale")
	world.player_racial_profile={"traits":[]}
	world._update_world_lighting()
	check(not world._last_darkvision_visual and not world._world_environment.environment.adjustment_enabled,"normal vision not brightened")
	var origin:=Vector3(-60,40,-60) # high above any hub scenery
	var sample:Vector3=origin+Vector3.RIGHT*5*world.FOOT
	var index:int=world.register_light_source("Torch",origin)
	check(index>=0 and world._light_at(sample)==LIGHT.BRIGHT,"registered source illumination")
	check(world.register_light_source("Not a light",origin)==-1,"unknown source rejected")
	var wall:=StaticBody3D.new()
	var collision:=CollisionShape3D.new()
	var shape:=BoxShape3D.new()
	shape.size=Vector3(0.3,3,1)
	collision.shape=shape
	wall.add_child(collision)
	world.add_child(wall)
	wall.position=origin+Vector3.RIGHT*2*world.FOOT
	await get_tree().physics_frame
	check(world._illumination_blocked(origin,sample) and world._light_at(sample)==LIGHT.DARK,"source blocked by solid geometry")
	wall.queue_free()
	await get_tree().physics_frame
	world.unregister_light_source(index)
	check(world._light_sources[index].is_empty() and world._light_at(sample)==LIGHT.DARK,"unregistered source removed")
	world.class_spell_effects.Light=60.0
	world._sync_spell_light()
	var light:OmniLight3D=world.spell_light
	check(light!=null and light==world.clock_lighting.spell_light and is_equal_approx(light.omni_range,40*world.FOOT),"spell light ownership and range")
	var light_source:int=world.spell_light_source
	world.player.position.x+=1
	world._sync_spell_light()
	check(world.spell_light==light and light.global_position==world.player.global_position+Vector3.UP*1.25,"spell light follows player and is reused")
	world.class_spell_effects.erase("Light")
	world._sync_spell_light()
	check(world.spell_light==null and world.spell_light_source==-1 and world._light_sources[light_source].is_empty(),"spell light unregisters on expiry")
	await get_tree().process_frame
	check(not is_instance_valid(light),"spell light node freed")
	print("CLOCK_LIGHTING_REFACTOR_RESULT failures=",failures)
	get_tree().quit(0 if failures.is_empty() else 1)
