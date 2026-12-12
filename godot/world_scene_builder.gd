extends Node
## Extracted world responsibility: scene_builder. Existing gameplay behavior preserved.
var game:Node3D

const PROGRESSION=preload("res://progression_rules.gd")
func _ready()->void:
	game=get_parent()

func mesh_at(parent: Node3D, mesh: Mesh, pos: Vector3, color: Color) -> MeshInstance3D:
	var m= MeshInstance3D.new()
	m.mesh = mesh
	var mat= StandardMaterial3D.new()
	mat.albedo_color = color
	m.material_override = mat
	parent.add_child(m)
	m.position = pos
	return m

func lowest_mesh(node: Node3D, relative: Transform3D) -> float:
	var transform= relative * node.transform
	var low= INF
	if node is MeshInstance3D and node.mesh != null:
		var bounds: AABB = node.get_aabb()
		for i in range(8):
			low = minf(low,(transform * bounds.get_endpoint(i)).y)
	for child in node.get_children():
		if child is Node3D: low = minf(low,lowest_mesh(child,transform))
	return low

func ground_visual(model: Node3D):
	var low= lowest_mesh(model,Transform3D.IDENTITY)
	if is_finite(low): model.position.y -= low

func body(pos: Vector3, asset: String, color: Color, is_goblin := false) -> CharacterBody3D:
	var b= CharacterBody3D.new()
	# Layer 3 (value 4) holds Eclipsed Wilds trees and rocks: walk into them.
	b.collision_mask = 1 | 4
	game.add_child(b)
	b.position = pos
	var c= CollisionShape3D.new()
	var capsule= CapsuleShape3D.new()
	capsule.radius = 0.22 if is_goblin else 0.3
	var playable_goblin= not is_goblin and asset == game.WEARABLE.asset("female_goblin")
	capsule.height = 1.05 if is_goblin else 2.0 if playable_goblin else 1.7
	if not is_goblin:
		var proportions=Vector3.ONE if game.testing_branch_room else game.APPEARANCE.body_scale(game.APPEARANCE.settings())
		capsule.radius *= maxf(proportions.x,proportions.z)
		capsule.height = maxf(capsule.height*proportions.y,capsule.radius*2.0)
	c.shape = capsule
	c.position.y = capsule.height * 0.5
	b.add_child(c)
	if ResourceLoader.exists(asset):
		var model = load(asset).instantiate()
		model.name = "CharacterVisual"
		b.add_child(model)
		if not is_goblin and asset!=game._player_asset():
			model.scale *= Vector3.ONE if game.testing_branch_room else game.APPEARANCE.body_scale(game.APPEARANCE.settings())
			if playable_goblin: model.scale *= 2.0 / 1.7
		ground_visual(model)
		if not is_goblin and asset==game._player_asset():
			# Only the user's actual original model, 28-bone rig and source clips.
			# No unrelated player skeleton or retargeted movement controller.
			game.origin_source_anim=model.find_child("AnimationPlayer",true,false) as AnimationPlayer
			game.shifter_source_anim=game.origin_source_anim if game._is_shifter_monk() else null
			var own_rig=model.find_child("Skeleton3D",true,false) as Skeleton3D
			if own_rig==null or own_rig.get_bone_count()!=(57 if game._is_predefined_gnome() else 52 if game._origin_visual_id()=="unknown_aasimar" else 56 if game._origin_visual_id()=="unknown_tiefling" else 65 if game._origin_visual_id()=="unknown_sea_elf_archer" else 35 if game._origin_visual_id()=="unknown_sea_elf" else 52 if game._origin_visual_id()=="unknown_shifter" else 28) or game.origin_source_anim==null:
				push_error("STOP: Original predefined character 28-bone rig missing")
			else:
				for needed in ["Walking","Running"]:
					if not game.origin_source_anim.has_animation(needed):
						push_error("STOP: Predefined character source animation missing: "+needed)
			if game._is_predefined_gnome():
				var reference:Node3D=(load(game.GNOME_IDLE_REFERENCE_PATH) as PackedScene).instantiate() as Node3D
				var mapping:Dictionary=game.SOURCE_IDLE_RETARGET.install(model,reference)
				reference.free()
				if not bool(mapping.get("ok",false)) or not game.origin_source_anim.has_animation("origin_retarget/Idle_03"):
					push_error("STOP: Original Gnome idle source retarget incompatible: "+str(mapping))
			elif game._origin_visual_id()=="unknown_sea_elf":
				if not preload("res://origin_signature_equipment.gd").install_artificer_attack(model):
					push_error("STOP: original Artificer cannon attack retarget incompatible")
			elif game._origin_visual_id()==game.SHIFTER_MONK.ID and game.origin_source_anim.has_animation("Idle_03"):
				# Keep original idle track untouched, force a separate runtime loop.
				var source_idle:Animation=game.origin_source_anim.get_animation("Idle_03").duplicate(true)
				source_idle.loop_mode=Animation.LOOP_LINEAR
				var library=AnimationLibrary.new()
				library.add_animation("Idle_03",source_idle)
				game.origin_source_anim.add_animation_library("runtime_idle",library)
			if game._is_predefined_gnome() and not game.GNOME_STAFF.attach(model,game.player_weapon_item==game.GNOME_STAFF.ID):
				push_error("STOP: User-provided Gnome staff rig attachment incompatible")
			elif not game._is_predefined_gnome():
				var equipped:Dictionary={}
				var gear=game.INVENTORY.new()
				for slot in ["Main Hand","Off Hand"]:equipped[slot]=gear.equipped_id(slot)
				if not preload("res://origin_signature_equipment.gd").sync(model,game._origin_visual_id(),equipped):
					push_error("STOP: original signature weapon could not attach")
		elif not is_goblin:
			game.APPEARANCE.apply(model,game._testing_branch_appearance()) if game.testing_branch_room else game.APPEARANCE.apply(model)
			game.WEARABLE.apply_item(model,game.INVENTORY.new().equipped_id("Body"))
			var animator:AnimationPlayer=game.SHARED.attach(model,true,playable_goblin or game.MODELS[game.model_index] in ["human_adventurer","female_leather_trial"])
			if animator!=null:
				if not game.WEAPONS.attach_animations(model,animator):
					push_error("STOP: supplied weapon animation rig/track map rejected")
				var movement_clip:String=game.SHARED.gameplay_walk_clip(game.MODELS[game.model_index])
				var weapon_attack:String=game.WEAPONS.attack_clip(game.player_weapon_item)
				var attack_clip:String=weapon_attack if animator.has_animation(weapon_attack) else "Attack_MeleeOneHanded_01_Standard" if game.MODELS[game.model_index]=="female_goblin" else "Attack_MeleeTwoHanded_01_OverheadSmash"
				if game.LAYERED.attach(model,animator,movement_clip,attack_clip)==null:
					push_error("Compatible supplied character rig rejected for layered animation")
				if not game.WEAPONS.attach_visual(model,game.player_weapon_item,game.INVENTORY.new().equipped_variant("Main Hand"),"Auto",game.INVENTORY.new().equipped_enhancement("Main Hand")):
					push_error("Supplied equipped weapon visual could not attach")
			else:
				push_error("Missing compatible supplied character animation library")
	else:
		var mesh= CapsuleMesh.new()
		mesh.radius = 0.3
		mesh.height = 1.7
		mesh_at(b,mesh,Vector3(0,0.85,0),color)
	return b

func _build_arena_floor(ground:StaticBody3D)->void:
	var image=Image.create(64,64,false,Image.FORMAT_RGB8)
	for y in 64:
		for x in 64:
			var n:int=(x*17+y*31+(x*y)%13)%17
			image.set_pixel(x,y,Color8(69+n,83+n,66+n))
	var material=StandardMaterial3D.new()
	material.albedo_texture=ImageTexture.create_from_image(image)
	material.roughness=1.0
	material.texture_repeat=true
	var plane=PlaneMesh.new()
	plane.size=Vector2(40,40)
	plane.material=material
	var floor_mesh=MeshInstance3D.new()
	floor_mesh.name="ArenaGroundOnly"
	floor_mesh.mesh=plane
	floor_mesh.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	ground.add_child(floor_mesh)
	floor_mesh.position.y=0.503
	for side in [-1,1]:
		for axis in [0,1]:
			var barrier=StaticBody3D.new()
			barrier.name="ArenaBoundary_%d_%d" % [axis,side]
			game.add_child(barrier)
			var collider=CollisionShape3D.new()
			var wall=BoxShape3D.new()
			wall.size=Vector3(0.8,3.0,39.5) if axis==0 else Vector3(39.5,3.0,0.8)
			collider.shape=wall
			barrier.add_child(collider)
			barrier.position=Vector3(side*19.8,1.25,0) if axis==0 else Vector3(0,1.25,side*19.8)

func _build_scene():
	game.INVENTORY.test_room_mode=game.testing_branch_room
	if game.testing_branch_room:game.INVENTORY.reset_test_room_items()
	game._startup_note("world scene created")
	ForestLoading.play_world_music()
	game.PLATFORM.configure_window()
	game.pc_mode = game.PLATFORM.is_pc()
	game.draw_distance_m=float(game.DRAW_DISTANCE.current_m())
	if game.PHONE_QUALITY.is_phone():
		game.diagnostic_mode=game.DIAG_MODE.current()
		game.phone_settings=game.PHONE_QUALITY.values()
		game.mobile_scenery_limit_m=game.draw_distance_m
		game.PHONE_QUALITY.apply_viewport(game.get_viewport())
		# Only real phones get a frame-rate cap; headless startup tests keep their pace.
		if OS.has_feature("android"):Engine.max_fps=int(game.phone_settings.target_fps)
	var preferences= game.get_node_or_null("/root/DesktopFullscreen")
	if preferences != null:
		game.camera_angle = preferences.camera_angle
		game.camera_ortho_size = preferences.camera_size
		game.pc_camera_distance = preferences.camera_distance
		game.camera_fov = preferences.camera_fov
		# Camera preference is shared by PC and Android; new mobile mode reuses
		# the existing eye-height and skinned head-occlusion camera implementation.
		game.first_person = preferences.camera_first_person
	if game.testing_branch_room and game.pc_mode:
		# The small testing arena owns its camera framing; never overwrite
		# the player's forest camera settings or save these values globally.
		game.first_person=false
		game.pc_camera_distance=3.6
		game.camera_pitch=deg_to_rad(8.0)
		game.camera_yaw=0.0
	if ForestLoading.visible:
		ForestLoading.report(0.5, "Initializing character, lighting and world...")
	game.rng.seed = 812
	var ground= StaticBody3D.new()
	game.add_child(ground)
	var shape= CollisionShape3D.new()
	var box= BoxShape3D.new()
	box.size = Vector3(40,1,40) if (game.combat_arena_mode or game.bounty_area_mode) else Vector3(609.6,1,609.6) if game.hub_mode else Vector3(220,1,220)
	if game.procedural_expedition_mode or game.sewer_mode:
		# Terrain chunks (or the sewer) supply their own floor collision instead
		# of a flat arena floor underneath.
		shape.disabled=true
	shape.shape = box
	ground.add_child(shape)
	ground.position.y = -0.5
	# PREVIEW ARENA: no terrain shader, trees, vegetation, chunk queue or
	# imported scenery assets. Full original hero and enemy models remain.
	if game.sewer_mode and game.dungeon in ["forest","graveyard"]:
		var outdoor:Node3D=(preload("res://graveyard_level.gd") if game.dungeon=="graveyard" else preload("res://forest_level.gd")).new()
		outdoor.name="GraveyardLevel" if game.dungeon=="graveyard" else "ForestLevel"
		game.add_child(outdoor)
		game.scenery_finished=true
	elif game.sewer_mode:
		var sewer:Node3D=preload("res://sewer_level.gd").new()
		sewer.name="SewerLevel"
		sewer.set("floor_number",preload("res://expedition_progress.gd").current_floor())
		game.add_child(sewer)
		game.scenery_finished=true
	elif game.combat_arena_mode or game.bounty_area_mode:
		_build_arena_floor(ground)
		game.scenery_finished=true
	elif game.hub_mode:
		# Reuse the blacksmith structures, terrain tiles, fences, and NPC assets
		# without the prototype hub's own camera/player/controls/HUD.
		game.hub_scenery=preload("res://hub_v1.tscn").instantiate() as Node3D
		game.hub_scenery.set("scenery_only",true)
		# Enable the same path in isolated headless regression tests without
		# changing desktop gameplay or the Android application identity.
		game.hub_scenery.set("mobile_streaming_enabled",OS.has_feature("android") or OS.get_environment("FOH_TEST_MOBILE_HUB_STREAMING")=="1")
		if bool(game.hub_scenery.get("mobile_streaming_enabled")):
			game.hub_scenery.call("configure_stream_distance",game.draw_distance_m)
		game.hub_scenery.name="HubSceneryOnly"
		game.add_child(game.hub_scenery)
		game.scenery_finished=true
	elif game.procedural_expedition_mode:
		# Large landscape is generated in bounded chunks after player/camera
		# setup, not preallocated as the legacy 220 m forest.
		game.scenery_finished=true
	else:
		game.terrain_layer = preload("res://terrain_layer.gd").new()
		game.add_child(game.terrain_layer)
		# Tile rendering is owned by GroundTileStream, created after the player.
		game.scenery_stream.prepare_forest()
	if game.hub_mode and not game.testing_branch_room:preload("res://hub_party_roster.gd").initialize()
	var profile= ConfigFile.new()
	if not game.testing_branch_room:profile.load("user://hero.cfg")
	if not game.testing_branch_room:
		game.INVENTORY.set_active_character(str(profile.get_value("hero","origin_id","unknown_gnome")),
			str(profile.get_value("hero","class","Wizard")),str(profile.get_value("hero","race","Gnome")),
			str(profile.get_value("hero","subrace","")))
	game.player_racial_profile=game.RACIAL_RULES.profile("Human","") if game.testing_branch_room else game.RACIAL_RULES.profile(str(profile.get_value("hero","race","")),str(profile.get_value("hero","subrace","")))
	game.player_character={
		"race":"Human","subrace":"","scores":{"STR":10,"DEX":12,"CON":14,"INT":10,"WIS":16,"CHA":10},
		"class":"Cleric","level":1,"complete":true,"cantrips":["Sacred Flame"],
		"prepared_spells":[],"spellbook":[],"starting_equipment":{},
		"background":"Acolyte","class_skills":["Medicine","Persuasion"],
		"choices":{},"rolled":[],"assigned":[],"generation":"local-testing-branch"
	} if game.testing_branch_room else game.CHAR_PROFILE.read(profile)
	game._original_player_scores=game.player_character.get("scores",{}).duplicate(true)
	game._hero_class="Cleric" if game.testing_branch_room else str(profile.get_value("hero","class","Fighter"))
	if game.testing_branch_room:game._spell_hotbar[0]="Sacred Flame"
	game.action_preferences=game.ACTION_PREFERENCES.new("testing_branch_cleric" if game.testing_branch_room else game._combat_owner_key())
	if game.testing_branch_room and game.action_preferences.bindings.is_empty():
		game.action_preferences.assign(1,"Weapon Attack")
		game.action_preferences.assign(2,"Sacred Flame")
	var starting_action:String="Weapon Attack" if game.testing_branch_room else "Weapon Attack" if game.INVENTORY.new().equipped_id("Main Hand")!="" else "Unarmed Strike"
	game.active_combat_action=str(game.action_preferences.active)
	if game.active_combat_action=="":game.active_combat_action=starting_action
	if not game.combat_arena_mode:game.world_clock.load_state(game._combat_owner_key())
	PROGRESSION.apply(game)
	game.rest_state=game.REST.new_state(game._hero_class,1) if game.combat_arena_mode else game.REST.load_state(game._combat_owner_key(),game._hero_class,1,game.REST.SAVE_PATH,game.world_clock.elapsed)
	if not game.combat_arena_mode and not game.testing_branch_room:
		PROGRESSION.fit_rest_state(game.rest_state,game._hero_class,int(game.player_character.get("level",1)))
	game._load_combat_status()
	if not game.combat_arena_mode and not game.testing_branch_room:
		preload("res://wizard_school.gd").register(game.rest_state,int(game.player_character.get("level",1)),str(game.player_character.get("subclass","")))
	if not game.combat_arena_mode and not game.testing_branch_room:
		preload("res://fighter_features.gd").register(game.rest_state,game._hero_class,int(game.player_character.get("level",1)),str(game.player_character.get("subclass","")))
		preload("res://paladin_oath.gd").register(game.rest_state,game._hero_class,int(game.player_character.get("level",1)))
		preload("res://artificer_features.gd").register(game.rest_state,game._hero_class,int(game.player_character.get("level",1)),str(game.player_character.get("subclass","")))
	if game._is_shifter_monk():
		game.REST.register_resource(game.rest_state,game.SHIFTER_MONK.SHIFT_RESOURCE,1,"short")
		if game.shifter_shift.is_empty():game.shifter_shift=game.SHIFTER_MONK.new_shift_state()
		game.shifter_shift["uses"]=int(game.rest_state.get("resources",{}).get(game.SHIFTER_MONK.SHIFT_RESOURCE,{}).get("remaining",1))
	if game.testing_branch_room:game.CLASS_CASTING.register_resources(game._hero_class,game.player_character.get("scores",{}),game.rest_state,game.player_character)
	if game._is_player_fighter():game.REST.register_resource(game.rest_state,game.SECOND_WIND_RESOURCE,1,"short")
	if str(game.player_character.get("race",""))=="Aasimar":
		game.REST.register_resource(game.rest_state,game.HEALING_HANDS,1,"long")
	if game._hero_class=="Paladin":
		game.REST.register_resource(game.rest_state,game.LAY_ON_HANDS,5*int(game.player_character.get("level",1)),"long")
		game.REST.register_resource(game.rest_state,game.DIVINE_SENSE,maxi(1,1+game.CORE.modifier(game.CHAR_PROFILE.score(game.player_character,"CHA"))),"long")
	# Register spell resources only AFTER current Body gear has applied its
	# equipment-derived scores. Otherwise an already-equipped Wisdom robe can
	# lose a saved War Priest use to a brief lower-base-stat clamp on load.
	if bool(game.player_character.get("complete",false)):
		# Existing class placeholder defaults to Fighter; honor a previously saved class.
		game.player_max_hp=game.CHAR_PROFILE.level_one_max_hp(game.player_character,game._hero_class)
		game.player_hp=game.player_max_hp
		if not game.testing_branch_room:
			var saved_gear=game.INVENTORY.new()
			var old_strength:int=int(saved_gear.strength)
			var start_gear:Dictionary=game.player_character.get("starting_equipment",{})
			if not start_gear.is_empty() or game._is_predefined_origin():
				saved_gear.initialize_character(start_gear,str(profile.get_value("hero","generation","")),game._hero_class,
					str(game.player_character.get("background","Soldier")),game.CHAR_PROFILE.score(game.player_character,"STR"))
			saved_gear.strength=game.CHAR_PROFILE.score(game.player_character,"STR")
			if saved_gear.strength!=old_strength:saved_gear._save()
			if game._is_predefined_gnome():game._provision_gnome_staff()
			game._refresh_equipped_abilities(saved_gear.equipped_id("Body"))
	if not game.testing_branch_room:
		game._refresh_player_armor_speed()
		game._refresh_player_ac()
	else:
		game.player_cached_ac=11
	if game._is_shifter_monk():
		game.player_max_hp=game.CHAR_PROFILE.level_one_max_hp(game.player_character,game._hero_class)
		game._refresh_player_armor_speed()
		game._refresh_player_ac()
	if game._saved_player_hp>=0:game.player_hp=mini(game._saved_player_hp,game.player_max_hp)
	game.player_hp=mini(game.player_hp,game._effective_player_max_hp())
	if not game.combat_arena_mode and not game.testing_branch_room:
		var level:int=int(game.player_character.get("level",1))
		var was:int=PROGRESSION.applied_level(game._combat_owner_key())
		if was!=level:
			if game._saved_player_hp>0:
				game.player_hp=mini(PROGRESSION.carry_hp(game,game._saved_player_hp,was),game._effective_player_max_hp())
				game._saved_player_hp=game.player_hp
				game._save_combat_status()
			game._persist_rest_state()
			PROGRESSION.set_applied_level(game._combat_owner_key(),level)
	if game.CONDITIONS.exhaustion_level(game.player_conditions)>=6:game.player_hp=0
	game.model_index = 0 if game.testing_branch_room else clampi(int(profile.get_value("hero","model",0)),0,game.MODELS.size()-1)
	game.player_weapon_item=game.INVENTORY.new().equipped_id("Main Hand")
	var hero_asset= game._player_asset()
	if not ResourceLoader.exists(hero_asset): push_error("Human model is missing")
	game.player = body(Vector3.ZERO,hero_asset,Color.BEIGE)
	if game.procedural_expedition_mode:
		game.player.position=Vector3(0.0,0.65,9.5)
	if game.hub_mode and (OS.has_feature("android") or OS.get_environment("FOH_TEST_MOBILE_HUB_STREAMING")=="1") and is_instance_valid(game.hub_scenery):
		game.hub_scenery.set("stream_target",game.player)
	game._startup_note("player model initialized")
	var quest_save=ConfigFile.new()
	if not game.combat_arena_mode and quest_save.load("user://quest_progress.cfg")==OK:
		game.quest_goblin_kills=clampi(int(quest_save.get_value("goblins","defeated",0)),0,10)
	game.enemies = preload("res://enemy_spawner.gd").new()
	game.enemies.arena_mode=game.combat_arena_mode or game.bounty_area_mode
	game.enemies.single_enemy_test=game.testing_branch_room
	game.add_child(game.enemies)
	game.enemies.cleared_goblins=game.quest_goblin_kills
	if game.PHONE_QUALITY.is_phone():game.enemies.configure_phone_quality(game.phone_settings)
	if game.bounty_area_mode:
		game.enemies.encounter_only=true
		game.enemies.player=game.player
		game.enemies.initial_population=true
	elif game.procedural_expedition_mode:
		# This first realm is a graphics benchmark, not a new combat balance.
		# Original player abilities work; mobs/quests remain in their scenes.
		game.enemies.set_process(false)
		game.enemies.set_physics_process(false)
	elif game.hub_mode:
		# No forest mob spawning in the safe hub; retain object for all existing
		# combat/HUD/targeting APIs, and do not rewrite those systems.
		game.enemies.set_process(false)
		game.enemies.set_physics_process(false)
		game.enemies.register_training_targets(game.hub_scenery.get_node("TrainingDummies"),game.player)
	elif game.pc_mode:game.enemies.setup(game.player)
	elif game.DIAG_MODE.skip_enemies(game.diagnostic_mode):
		game.enemies.set_physics_process(false)
	# Mobile enemy source scenes begin loading after the scenery/terrain gate;
	# otherwise 3 heavy model imports compete with startup GPU allocations.
	game.enemies.on_player_hit = game._on_enemy_attack
	game.enemies.on_player_condition=game.apply_player_condition
	game.enemies.on_player_grapple=game._on_enemy_grappled
	game.enemies.on_player_grapple_ended=game._on_enemy_grapple_ended
	game.enemies.on_player_opportunity=game._player_reaction_attack
	game.enemies.player_athletics_bonus=game._player_skill_bonus("Athletics")
	game.enemies.player_acrobatics_bonus=game._player_skill_bonus("Acrobatics")
	game.enemies.player_size=game._player_size()
	game.enemies.player_ac=game._current_player_ac()
	game.enemies.player_resistances=game.CORE.resistances(str(game.player_character.get("race","")),str(game.player_character.get("subrace","")))
	game.enemies.world_lighting=game
	game.enemies.xp_earned.connect(func(amount:int):PROGRESSION.award(game,amount))
	game.enemies.on_kill=func(count: int):
		if game.combat_arena_mode or game.bounty_area_mode:return
		game.quest_goblin_kills=mini(count,10)
		var quest_writer=ConfigFile.new()
		quest_writer.set_value("goblins","defeated",game.quest_goblin_kills)
		quest_writer.save("user://quest_progress.cfg")
		if is_instance_valid(game.inventory_panel):
			game.inventory_panel.set_goblin_kills(count)
	var sun= DirectionalLight3D.new()
	game._sun=sun
	game.add_child(sun)
	sun.rotation_degrees = Vector3(-55,-35,0)
	# Compatibility renderer shadow maps are expensive on midrange Android GPUs.
	sun.shadow_enabled = game.pc_mode and not game.combat_arena_mode
	var env= WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color("#a5b8c2")
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color.WHITE
	env.environment.ambient_light_energy = 0.7
	game._world_environment=env
	game.add_child(env)
	game._update_world_clock_label()
	game.camera = Camera3D.new()
	game.add_child(game.camera)
	game.camera.current = true
	game.camera.projection = Camera3D.PROJECTION_PERSPECTIVE if game.pc_mode or game.first_person else Camera3D.PROJECTION_ORTHOGONAL
	game.camera.fov = game.camera_fov
	game.camera.size = game.camera_ortho_size
	game.camera.rotation = Vector3(-deg_to_rad(game.camera_angle), game.yaw, 0)
	# Distance is a per-device preference, independent of render scale.
	# Keep the 8m margin to preload geometry before the camera sees it.
	game.camera.far=game.DRAW_DISTANCE.camera_far(game.draw_distance_m)
	if game.procedural_expedition_mode:
		# Full PC-quality sight range on Android as requested; distant land
		# uses a shared low-cost relief mesh while detailed chunks stream.
		game.camera.far=620.0
		game.procedural_expedition=preload("res://procedural_expedition_world.gd").new()
		game.procedural_expedition.game=game
		game.add_child(game.procedural_expedition)
	if game.first_person: game.set_first_person(true)
	var ui= CanvasLayer.new()
	game.add_child(ui)
	game.hud = preload("res://hud.gd").new()
	game._sync_crouch_stance()
	game.hud.pc_mode = game.pc_mode
	game.hud.mobile_first_person=game.first_person
	game.hud.testing_branch_room=game.testing_branch_room
	game.hud.set_primary_action(game.active_combat_action,game.player_weapon_item if game.active_combat_action=="Weapon Attack" else "")
	ui.add_child(game.hud)
	game.damage_feedback=game.DAMAGE_FEEDBACK.new()
	ui.add_child(game.damage_feedback)
	game.damage_feedback.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	game.hud.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	game.shifter_status_icon=Label.new()
	game.shifter_status_icon.name="ShiftingStatusIcon"
	game.shifter_status_icon.position=Vector2(20,125)
	game.shifter_status_icon.add_theme_font_size_override("font_size",18)
	game.shifter_status_icon.add_theme_color_override("font_color",Color("#e6bb77"))
	ui.add_child(game.shifter_status_icon)
	game._update_shifter_status()
	game.hud.movement.connect(func(value): game.stick = value)
	game.hud.command.connect(game.hud_action)
	game.hud.gameplay_speed=game.world_clock.speed
	game._condition_icons=HBoxContainer.new()
	game._condition_icons.name="ConditionStatusIcons"
	game._condition_icons.visible=not game.pc_mode
	game._condition_icons.position=Vector2(24,70)
	ui.add_child(game._condition_icons)
	game._world_time_label=Label.new()
	game._world_time_label.name="WorldTime"
	game._world_time_label.visible=false
	game._world_time_label.position=Vector2(30,80)
	game._world_time_label.add_theme_font_size_override("font_size",17)
	ui.add_child(game._world_time_label)
	game._sunlight_indicator=Label.new()
	game._sunlight_indicator.name="SunlightSensitivity"
	game._sunlight_indicator.position=Vector2(30,101)
	game._sunlight_indicator.add_theme_font_size_override("font_size",15)
	game._sunlight_indicator.text="SUNLIGHT SENSITIVITY"
	game._sunlight_indicator.visible=false
	ui.add_child(game._sunlight_indicator)
	game._update_world_clock_label()
	game.abilities_controller.build_menu(ui)
	game._refresh_condition_icons()
	var tiles=preload("res://ground_tile_stream.gd").new()
	tiles.name="GroundTileStream"
	tiles.game=game
	tiles.hub=game.hub_mode or game.combat_arena_mode or game.bounty_area_mode
	tiles.floor_y=-0.014 if game.hub_mode else 0.004
	tiles.world_half=304.8 if game.hub_mode else 19.0 if (game.combat_arena_mode or game.bounty_area_mode) else 110.0
	if is_instance_valid(game.terrain_layer):tiles.material=game.terrain_layer.material
	if game.hub_mode:game.hub_scenery.get_node("GeneratedGrassGround").hide()
	if game.combat_arena_mode or game.bounty_area_mode:
		var arena_floor=game.find_child("ArenaGroundOnly",true,false) as Node3D
		if arena_floor:arena_floor.hide()
	if not game.procedural_expedition_mode and not game.sewer_mode:
		game.add_child(tiles)
		tiles.refresh(game.player.global_position)
	game.targeting_controller.create_indicators()
	game._update_combat_hud()
	# Retain the complete legacy/Android menu and its existing controls;
	# desktop users see only the approved PC pause overlay.
	game.menu_panel = PanelContainer.new()
	game.menu_panel.position = Vector2(48,110) if game.pc_mode else Vector2(170,120)
	game.menu_panel.custom_minimum_size = Vector2(380,0)
	ui.add_child(game.menu_panel)
	var menu= VBoxContainer.new()
	game.menu_panel.add_child(menu)
	var releases: VBoxContainer = preload("res://pc_release_updates.gd").new() if game.pc_mode else preload("res://release_updates.gd").new()
	menu.add_child(releases)
	game.angle_button = Button.new()
	game.angle_button.text = "Mouse: Look Around" if game.pc_mode else "Camera: 60┬░"
	game.angle_button.disabled = game.pc_mode
	menu.add_child(game.angle_button)
	game.angle_button.pressed.connect(game.toggle_angle)
	var time_row=HBoxContainer.new()
	menu.add_child(time_row)
	var rest_button=Button.new()
	rest_button.text="Rest"
	rest_button.name="OpenRest"
	rest_button.pressed.connect(game._open_rest_menu)
	menu.add_child(rest_button)
	var wait_row=HBoxContainer.new()
	menu.add_child(wait_row)
	var wait_time=OptionButton.new()
	wait_time.name="WaitDuration"
	for pair in [[60,"Wait 1 minute"],[600,"Wait 10 minutes"],[3600,"Wait 1 hour"]]:
		wait_time.add_item(str(pair[1]),int(pair[0]))
	wait_row.add_child(wait_time)
	var wait_button=Button.new()
	wait_button.name="WaitButton"
	wait_button.text="Wait"
	wait_button.pressed.connect(func():
		if is_instance_valid(game.enemies) and not game.enemies.nearest_target(game.player.global_position,12.0)==null:
			game._show_combat_notice("Cannot wait with nearby enemies")
			return
		game.advance_wait(float(wait_time.get_selected_id()))
		game._show_combat_notice(game.world_clock.formatted()))
	wait_row.add_child(wait_button)
	var time_heading=Label.new()
	time_heading.text="Gameplay Speed"
	time_row.add_child(time_heading)
	game._speed_selector=OptionButton.new()
	game._speed_selector.name="GameplaySpeed"
	for rate in [1,2,3]:game._speed_selector.add_item("%dx" % rate,rate)
	game._speed_selector.select(game.world_clock.speed-1)
	game._speed_selector.item_selected.connect(func(index:int):
		game._apply_gameplay_speed(game._speed_selector.get_item_id(index))
		game._update_world_clock_label())
	time_row.add_child(game._speed_selector)
	if not game.combat_arena_mode and not game.hub_mode and not game.bounty_area_mode and not game.procedural_expedition_mode:
		# Live, saved edge-only terrain blending: 0-30 inches per neighboring edge.
		var blending_row= HBoxContainer.new()
		menu.add_child(blending_row)
		game.terrain_blend_label = Label.new()
		game.terrain_blend_label.text = "Terrain edges: %d in" % roundi(game.terrain_layer.blend_inches)
		game.terrain_blend_label.custom_minimum_size.x = 170
		blending_row.add_child(game.terrain_blend_label)
		var blending_slider= HSlider.new()
		blending_slider.name = "TerrainBlendSlider"
		blending_slider.min_value = 0.0
		blending_slider.max_value = 30.0
		blending_slider.step = 1.0
		blending_slider.custom_minimum_size.x = 175
		blending_slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		blending_slider.value = game.terrain_layer.blend_inches
		blending_slider.value_changed.connect(func(value: float):
			game.terrain_layer.set_blend_inches(value)
			game.terrain_blend_label.text = "Terrain edges: %d in" % roundi(value))
		blending_row.add_child(blending_slider)
	if game.procedural_expedition_mode:
		var graphics:=preload("res://expedition_terrain_settings.gd")
		var fps_pref:=preload("res://fps_counter_settings.gd")
		var terrain_label:=Label.new()
		terrain_label.text="Terrain Loading Distance"
		menu.add_child(terrain_label)
		var terrain_selector:=OptionButton.new()
		terrain_selector.name="PauseTerrainLoadingDistance"
		terrain_selector.custom_minimum_size.y=48
		for count in graphics.CHOICES:
			terrain_selector.add_item("%d chunks" % count,int(count))
		terrain_selector.select(graphics.CHOICES.find(graphics.current_chunks()))
		terrain_selector.item_selected.connect(func(index:int)->void:
			var count:int=terrain_selector.get_item_id(index)
			if game.procedural_expedition.set_terrain_chunks(count):
				game.expedition_controller.refresh_diagnostics())
		menu.add_child(terrain_selector)
		var show_fps:=CheckButton.new()
		show_fps.name="PauseShowFPS"
		show_fps.text="Show FPS Counter"
		show_fps.button_pressed=fps_pref.enabled()
		show_fps.toggled.connect(func(value:bool)->void:
			if fps_pref.save_enabled(value):game.expedition_controller.sync_fps_visibility())
		menu.add_child(show_fps)
	if game.hub_mode or game.procedural_expedition_mode:
		if game.hub_mode:
			var hub_fps:=CheckButton.new()
			hub_fps.name="PauseShowFPS"
			hub_fps.text="Show FPS Counter"
			hub_fps.button_pressed=preload("res://fps_counter_settings.gd").enabled()
			hub_fps.toggled.connect(func(value:bool)->void:
				preload("res://fps_counter_settings.gd").save_enabled(value))
			menu.add_child(hub_fps)
		var diagnostic_button:=Button.new()
		diagnostic_button.name="OpenLiteDiagnostics"
		diagnostic_button.text="Performance Diagnostics"
		diagnostic_button.pressed.connect(func()->void:
			if is_instance_valid(game.performance_diagnostics):
				game.performance_diagnostics.open_panel())
		menu.add_child(diagnostic_button)
	for title in ["Run","Turn","Main Menu","Close"]:
		var button= Button.new()
		button.text = title
		menu.add_child(button)
		button.pressed.connect(func():
			if title == "Close": game.hud_action("Menu")
			elif title == "Main Menu": game._leave_world()
			else: game.action(title))
	if game.combat_arena_mode and not game.testing_branch_room:
		var preview_btn=Button.new()
		preview_btn.name="ArenaLeatherPreview"
		preview_btn.text="Leather Preview (visual only)"
		preview_btn.tooltip_text="Show placeholder leather geometry without changing AC or inventory"
		preview_btn.pressed.connect(game._toggle_arena_leather_preview)
		menu.add_child(preview_btn)
		for outfit in [
			{"id":"chain_shirt","label":"Preview: Chain Shirt (medium)"},
			{"id":"chain_mail","label":"Preview: Chain Mail (heavy)"},
			{"id":"robe_of_wisdom","label":"Preview: Robe of Wisdom"}]:
			var visual_preview=Button.new()
			visual_preview.name="ArenaPreview_"+str(outfit["id"])
			visual_preview.text=str(outfit["label"])
			visual_preview.tooltip_text="Visual fitting only; spellcasting and AC are unchanged until actually equipped"
			visual_preview.pressed.connect(game._toggle_arena_outfit_preview.bind(str(outfit["id"])))
			menu.add_child(visual_preview)
		var grant=Button.new()
		grant.name="ArenaGrantOutfits"
		grant.text="Add armor and robe samples to inventory"
		grant.tooltip_text="Adds one missing Leather, Chain Shirt, Chain Mail and Robe of Wisdom. Equipping affects real inventory and combat stats."
		grant.pressed.connect(game._grant_arena_outfits)
		menu.add_child(grant)
	if game.testing_branch_room:
		var retry=Button.new()
		retry.name="RestartTestingFight"
		retry.text="Restart Fight (full HP and mana)"
		retry.tooltip_text="Restart the isolated arena, restore the cleric and spawn one new enemy. Your normal save is not changed."
		retry.pressed.connect(func():
			game.get_tree().paused=false
			Input.mouse_mode=Input.MOUSE_MODE_VISIBLE
			game.get_tree().reload_current_scene())
		menu.add_child(retry)
	game.menu_panel.hide()
	if game.pc_mode:
		game._pc_pause=preload("res://pc_pause_menu.gd").new()
		game._pc_pause.set("current_speed",game.world_clock.speed)
		ui.add_child(game._pc_pause)
		game._pc_pause.attach_expedition(game)
		game._pc_pause.resume_requested.connect(func():game._set_pause_visible(false))
		game._pc_pause.speed_requested.connect(func(rate:int):game._apply_gameplay_speed(rate))
		game._pc_pause.settings_requested.connect(func():game._pc_pause.open_settings())
		game._pc_pause.advanced_requested.connect(game._open_pc_advanced_options)
		game._pc_pause.main_menu_requested.connect(game._leave_world)
		# Hub is now the real world controller with scenery-only hub geometry.
		game._pc_pause.set("hub_enabled",false)
	# Experimental performance diagnostic overlay lives in both hub and Eclipsed Wilds.
	# It must be last in the UI stack but it never changes game state until a test toggle is pressed.
	if game.hub_mode or game.procedural_expedition_mode:
		game.performance_diagnostics=preload("res://lite_performance_diagnostics.gd").new()
		game.performance_diagnostics.game=game
		game.add_child(game.performance_diagnostics)
	game._build_rest_menu(ui)
	game._sync_pc_mouse_mode()
	game._startup_note("scenery placing")
