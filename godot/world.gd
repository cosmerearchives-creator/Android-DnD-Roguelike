extends Node3D
# Separate low-cost arena uses the same combat, inventory and character code.
@export var combat_arena_mode:bool=false
@export var testing_branch_room:bool=false
## The hub changes the map/NPCs only. Gameplay ownership stays in world.gd.
@export var hub_mode:bool=false
@export var bounty_area_mode:bool=false
## The Old Sewers: a bounty area with its own level instead of the flat arena.
@export var sewer_mode:bool=false
## Which section a sewer_mode scene is: "sewer" or "forest".
@export var dungeon:String="sewer"
## Separate desktop-first, mobile-playable procedural graphics exploration realm.
@export var procedural_expedition_mode:bool=false
var procedural_expedition:Node3D
var expedition_controller:Node
var quest_controller:Node
var hub_scenery:Node3D
var hub_party_controller:Node
var arena_leather_preview:bool:
	get:return origin_actions.arena_leather_preview
	set(value):origin_actions.arena_leather_preview=value
var arena_preview_item:String:
	get:return origin_actions.arena_preview_item
	set(value):origin_actions.arena_preview_item=value
const FOOT = 0.3048
const SHARED = preload("res://humanoid_shared_animations.gd")
const DEATH = preload("res://humanoid_death_animation.gd")
const LAYERED = preload("res://layered_humanoid_attack.gd")
const COMBAT = preload("res://creature_combat_stats.gd")
const PLATFORM = preload("res://platform_layout.gd")
const INVENTORY = preload("res://inventory_data.gd")
const WEAPONS = preload("res://weapon_catalog.gd")
const WEAPON_STATS = preload("res://weapon_stats.gd")
const DAMAGE_FEEDBACK = preload("res://damage_feedback.gd")
const PHONE_QUALITY = preload("res://phone_quality.gd")
const DRAW_DISTANCE = preload("res://draw_distance_settings.gd")
const DIAG_MODE = preload("res://world_diagnostic_mode.gd")
const APPEARANCE = preload("res://character_appearance.gd")
const RACIAL_RULES = preload("res://racial_rules.gd")
const CORE = preload("res://character_rules.gd")
const CHAR_PROFILE = preload("res://character_profile.gd")
const SHIFTER_MONK=preload("res://predefined_shifter.gd")
const SOURCE_IDLE_RETARGET=preload("res://origin_idle_retarget.gd")
const GNOME_IDLE_REFERENCE_PATH="res://assets/origin_preview_local/unknown_shifter_source.glb"
const GNOME_STAFF=preload("res://gnome_staff_equipment.gd")
const ARMOR = preload("res://armor_rules.gd")
const CONDITIONS = preload("res://condition_rules.gd")
const ACTIONS = preload("res://combat_action_rules.gd")
const CLOCK = preload("res://gameplay_clock.gd")
const REST = preload("res://rest_rules.gd")
const LIGHTING = preload("res://world_illumination.gd")
const STEALTH = preload("res://stealth_rules.gd")
var player: CharacterBody3D
var player_racial_profile:Dictionary={}
var player_character:Dictionary={}
const SECOND_WIND_RESOURCE := "fighter_second_wind"
const CLASS_CASTING=preload("res://class_spellcasting.gd")
const ACTION_CATALOG=preload("res://combat_action_catalog.gd")
const ACTION_PREFERENCES=preload("res://combat_action_preferences.gd")
var origin_actions:Node
var spellbook:Node
var spell_targeting:Node
var spell_effects:Node
var player_status:Node
var player_combat:Node
var player_presentation:Node
var player_controls:Node
var scene_builder:Node
var inventory_equipment:Node
var abilities_controller:Node
var rest_recovery:Node
var clock_lighting:Node
const SCENERY_STREAM=preload("res://world_scenery_stream.gd")
var scenery_stream:Node
var player_motion:Node
var player_camera:Node
var spell_visuals:Node
var targeting_controller:Node
const TARGETING=preload("res://combat_targeting_overlay.gd")
var action_preferences:RefCounted:
	get:return player_controls.action_preferences
	set(value):player_controls.action_preferences=value
var active_combat_action:String:
	get:return player_controls.active_combat_action
	set(value):player_controls.active_combat_action=value
var targeting_overlay:Control
var target_mode:String=""
var target_action:String=""
var tactical_camera_restore:Transform3D
var tactical_camera_projection:int=Camera3D.PROJECTION_PERSPECTIVE
var sacred_flame_cast_count:int=0
var sacred_flame_last_result:Dictionary={}
var player_max_hp:=int(COMBAT.TEST_PLAYER.hp)
var player_temp_hp:=0
var shifter_shift:Dictionary:
	get:return origin_actions.shifter_shift
	set(value):origin_actions.shifter_shift=value
var monk_bonus_ready:bool:
	get:return origin_actions.monk_bonus_ready
	set(value):origin_actions.monk_bonus_ready=value
var shifter_status_icon:Label:
	get:return origin_actions.shifter_status_icon
	set(value):origin_actions.shifter_status_icon=value
var shifter_source_anim:AnimationPlayer:
	get:return origin_actions.shifter_source_anim
	set(value):origin_actions.shifter_source_anim=value
var origin_source_anim:AnimationPlayer:
	get:return origin_actions.origin_source_anim
	set(value):origin_actions.origin_source_anim=value
var player_speed_penalty_ft:int:
	get:return inventory_equipment.player_speed_penalty_ft
	set(value):inventory_equipment.player_speed_penalty_ft=value
var player_cached_ac:int:
	get:return inventory_equipment.player_cached_ac
	set(value):inventory_equipment.player_cached_ac=value
var _hero_class:String="Fighter"
var rest_state:Dictionary:
	get:return rest_recovery.rest_state
	set(value):rest_recovery.rest_state=value
var _rest_popup:PopupPanel:
	get:return rest_recovery._rest_popup
	set(value):rest_recovery._rest_popup=value
var _rest_details:Label:
	get:return rest_recovery._rest_details
	set(value):rest_recovery._rest_details=value
var _rest_hit_dice:Button:
	get:return rest_recovery._rest_hit_dice
	set(value):rest_recovery._rest_hit_dice=value
var _rest_arcane_recovery:Button:
	get:return rest_recovery._rest_arcane_recovery
	set(value):rest_recovery._rest_arcane_recovery=value
var _rest_prepare_section:VBoxContainer:
	get:return rest_recovery._rest_prepare_section
	set(value):rest_recovery._rest_prepare_section=value
var _rest_prepare_draft:Array:
	get:return rest_recovery._rest_prepare_draft
	set(value):rest_recovery._rest_prepare_draft=value
var _rest_preparation_open:bool:
	get:return rest_recovery._rest_preparation_open
	set(value):rest_recovery._rest_preparation_open=value
const SPELL_HOTBAR_SIZE := 4
var _spell_hotbar:Array[String]:
	get:return spellbook._spell_hotbar
	set(value):spellbook._spell_hotbar=value
var _spell_hotbar_keys:Array[int]:
	get:return spellbook._spell_hotbar_keys
	set(value):spellbook._spell_hotbar_keys=value
var _spell_slot_mode:int:
	get:return spellbook._spell_slot_mode
	set(value):spellbook._spell_slot_mode=value
var _manual_level:int:
	get:return spellbook._manual_level
	set(value):spellbook._manual_level=value
var _manual_spell:String:
	get:return spellbook._manual_spell
	set(value):spellbook._manual_spell=value
var _ritual_pending:bool:
	get:return spellbook._ritual_pending
	set(value):spellbook._ritual_pending=value
var _extended_cast:Dictionary:
	get:return spellbook._extended_cast
	set(value):spellbook._extended_cast=value
var _short_rest_in_progress:bool:
	get:return rest_recovery._short_rest_in_progress
	set(value):rest_recovery._short_rest_in_progress=value
var enemies
var camera: Camera3D
var stick := Vector2.ZERO
var touch_id := -1
var pc_mode := false
var first_person := false
var mouse_looking := false
var camera_yaw := 0.0
var camera_pitch := deg_to_rad(25.0)
const MOUSE_SENSITIVITY := 0.0035
const PC_CAMERA_DISTANCE := 5.0
var pc_camera_distance := PC_CAMERA_DISTANCE
var camera_ortho_size := 15.0
var camera_fov := 72.0
var first_person_meshes:Array[Dictionary]:
	get:return player_camera.first_person_meshes
const REST_DANGER_RADIUS_METERS:=12.0
const TEST_ATTACK_COOLDOWN_SECONDS := ACTIONS.ROUND_SECONDS
const TEST_JUMP_COOLDOWN_SECONDS := 1.0
const JUMP_VELOCITY := 4.8
const SNEAK_SPEED_FACTOR := 0.5
const RUN_STICK_THRESHOLD := 0.92
const WALK_SPEED := 30.0 * FOOT / 6.0
var attack := 0.0
var player_conditions:Array:
	get:return player_status.player_conditions
	set(value):player_status.player_conditions=value
var player_actions:Dictionary=ACTIONS.initial()
var offhand_followup_left:float:
	get:return player_combat.offhand_followup_left
	set(value):player_combat.offhand_followup_left=value
var war_priest_followup_left:float:
	get:return player_combat.war_priest_followup_left
	set(value):player_combat.war_priest_followup_left=value
var rogue_sneak_attack_left:float:
	get:return player_combat.rogue_sneak_attack_left
	set(value):player_combat.rogue_sneak_attack_left=value
var divine_sense_left:float:
	get:return abilities_controller.divine_sense_left
	set(value):abilities_controller.divine_sense_left=value
var divine_sense_markers:Dictionary:
	get:return abilities_controller.divine_sense_markers
	set(value):abilities_controller.divine_sense_markers=value
var tinkered_items:Array[String]:
	get:return abilities_controller.tinkered_items
	set(value):abilities_controller.tinkered_items=value
var faerie_fire_lights:Array[OmniLight3D]:
	get:return spell_visuals.faerie_fire_lights
const HEALING_HANDS:="healing_hands"
const LAY_ON_HANDS:="lay_on_hands"
const DIVINE_SENSE:="divine_sense"
const TINKERING_LIGHT:="Magical Tinkering"
var class_spell_effects:Dictionary:
	get:return spell_effects.class_spell_effects
	set(value):spell_effects.class_spell_effects=value
var auto_shield_armed:=false
var _auto_opportunity_armed := true
var auto_warding_flare_armed:=false
var _reaction_priority: Array[String] = ["Shield", "Opportunity Attack"]
var missile_targets:Array[CharacterBody3D]:
	get:return spell_targeting.missile_targets
	set(value):spell_targeting.missile_targets=value
var _spell_aim_point:Variant:
	get:return spell_targeting._spell_aim_point
	set(value):spell_targeting._spell_aim_point=value
var _spell_aim_outline:MeshInstance3D:
	get:return spell_visuals._spell_aim_outline
var pending_ground_spell:String:
	get:return spell_targeting.pending_ground_spell
	set(value):spell_targeting.pending_ground_spell=value
var water_ground_mode:String:
	get:return spell_targeting.water_ground_mode
	set(value):spell_targeting.water_ground_mode=value
var campfire_extinguished:bool:
	get:return spell_effects.campfire_extinguished
	set(value):spell_effects.campfire_extinguished=value
var grease_zones:Array[Dictionary]:
	get:return spell_effects.grease_zones
	set(value):spell_effects.grease_zones=value
var fog_cloud_visual:MeshInstance3D:
	get:return spell_visuals.fog_cloud_visual
var detect_magic_present:bool:
	get:return spell_effects.detect_magic_present
	set(value):spell_effects.detect_magic_present=value
var detect_magic_scan_left:float:
	get:return spell_effects.detect_magic_scan_left
	set(value):spell_effects.detect_magic_scan_left=value
var spell_light:OmniLight3D:
	get:return clock_lighting.spell_light
	set(value):clock_lighting.spell_light=value
var spell_light_source:int:
	get:return clock_lighting.spell_light_source
	set(value):clock_lighting.spell_light_source=value
var true_strike_target:CharacterBody3D:
	get:return spell_effects.true_strike_target
	set(value):spell_effects.true_strike_target=value
var witch_bolt_target:CharacterBody3D:
	get:return spell_effects.witch_bolt_target
	set(value):spell_effects.witch_bolt_target=value
var bane_targets:Array[CharacterBody3D]:
	get:return spell_targeting.bane_targets
	set(value):spell_targeting.bane_targets=value
var empowered_jump_in_flight:=false
var last_action_spell_level:int:
	get:return spell_effects.last_action_spell_level
	set(value):spell_effects.last_action_spell_level=value
var last_bonus_was_spell:bool:
	get:return spell_effects.last_bonus_was_spell
	set(value):spell_effects.last_bonus_was_spell=value
var offhand_followup_weapon:String:
	get:return player_combat.offhand_followup_weapon
	set(value):player_combat.offhand_followup_weapon=value
var world_clock:
	get:return clock_lighting.world_clock
	set(value):clock_lighting.world_clock=value
var _sun:DirectionalLight3D
var _world_environment:WorldEnvironment
var _light_update_elapsed:float:
	get:return clock_lighting._light_update_elapsed
	set(value):clock_lighting._light_update_elapsed=value
var _clock_save_elapsed:float:
	get:return clock_lighting._clock_save_elapsed
	set(value):clock_lighting._clock_save_elapsed=value
var _hub_mana_regen_fraction:float:
	get:return player_status._hub_mana_regen_fraction
	set(value):player_status._hub_mana_regen_fraction=value
var _visibility_refresh_elapsed:=0.0
var _gameplay_active:=false
var _gameplay_started_once:=false
var _world_time_label:Label
var _sunlight_indicator:Label
var _last_darkvision_visual:bool:
	get:return clock_lighting._last_darkvision_visual
	set(value):clock_lighting._last_darkvision_visual=value
var _speed_selector:OptionButton
var _weather:String:
	get:return clock_lighting._weather
	set(value):clock_lighting._weather=value
var _light_sources:Array:
	get:return clock_lighting._light_sources
	set(value):clock_lighting._light_sources=value
var player_concentration:Dictionary:
	get:return player_status.player_concentration
	set(value):player_status.player_concentration=value
var player_grappled_enemy:CharacterBody3D:
	get:return player_status.player_grappled_enemy
	set(value):player_status.player_grappled_enemy=value
var player_grappled_by:CharacterBody3D:
	get:return player_status.player_grappled_by
	set(value):player_status.player_grappled_by=value
var player_stand_left:float:
	get:return player_status.player_stand_left
	set(value):player_status.player_stand_left=value
var player_hidden:bool:
	get:return player_status.player_hidden
	set(value):player_status.player_hidden=value
var player_stealth_total:int:
	get:return player_status.player_stealth_total
	set(value):player_status.player_stealth_total=value
var _footstep_noise_elapsed:=0.0
var _combat_save_elapsed:float:
	get:return player_status._combat_save_elapsed
	set(value):player_status._combat_save_elapsed=value
var _status_refresh_elapsed:float:
	get:return player_status._status_refresh_elapsed
	set(value):player_status._status_refresh_elapsed=value
var _condition_icons:HBoxContainer:
	get:return player_presentation._condition_icons
	set(value):player_presentation._condition_icons=value
var _abilities_popup:PopupPanel:
	get:return abilities_controller._abilities_popup
	set(value):abilities_controller._abilities_popup=value
var _abilities_list:VBoxContainer:
	get:return abilities_controller._abilities_list
	set(value):abilities_controller._abilities_list=value
var jump_cooldown := 0.0
var jump_animation_left := 0.0
var running := false
var sneaking := false
var manual_crouch:=false
const AUTO_LOCK_RANGE := 12.0
const AUTO_ATTACK_RANGE := 5.0 * FOOT
var auto_attack_enabled := false
var lock_enabled := false
var locked_target: CharacterBody3D
var target_marker: Label3D
var target_lock_circle:MeshInstance3D
var _q_pressed_at_msec:int=0
var _q_hold_released:bool=false
var player_hp := int(COMBAT.TEST_PLAYER.hp)
var _saved_player_hp:int:
	get:return player_status._saved_player_hp
	set(value):player_status._saved_player_hp=value
var combat_notice:String:
	get:return player_presentation.combat_notice
	set(value):player_presentation.combat_notice=value
var combat_notice_left:float:
	get:return player_presentation.combat_notice_left
	set(value):player_presentation.combat_notice_left=value
var yaw := 0.0
var camera_angle := 60.0
var angle_button: Button
var model_index := 0
var player_weapon_item := ""
var damage_feedback:ColorRect
var punch_left := 0.0
# Avoid rebuilding saved weapon grips/clip transforms every physics frame.
# Applied once per locomotion clip or when the equipped weapon changes.
var _last_fitted_clip:String:
	get:return player_presentation._last_fitted_clip
	set(value):player_presentation._last_fitted_clip=value
var _last_fitted_weapon:String:
	get:return player_presentation._last_fitted_weapon
	set(value):player_presentation._last_fitted_weapon=value
const WEARABLE = preload("res://player_equipment_visual.gd")
const EQUIPMENT_ABILITIES=preload("res://equipment_ability_effects.gd")
var _original_player_scores:Dictionary:
	get:return inventory_equipment._original_player_scores
	set(value):inventory_equipment._original_player_scores=value
const MODELS = WEARABLE.MODELS
const MODEL_NAMES = WEARABLE.NAMES
func _testing_branch_appearance()->Dictionary:
	return origin_actions._testing_branch_appearance()

func _origin_visual_id()->String:
	return origin_actions._origin_visual_id()

func _player_asset() -> String:
	return origin_actions._player_asset()

func _is_shifter_monk()->bool:
	return origin_actions._is_shifter_monk()

func _is_predefined_origin()->bool:
	return origin_actions._is_predefined_origin()

func _is_predefined_gnome()->bool:
	return origin_actions._is_predefined_gnome()

func _provision_gnome_staff()->void:
	inventory_equipment._provision_gnome_staff()

func _original_predefined_attack()->String:
	return origin_actions._original_predefined_attack()

func _shifter_martial_eligible()->bool:
	return origin_actions._shifter_martial_eligible()

func _shifter_status_text()->String:
	return origin_actions._shifter_status_text()

func _update_shifter_status()->void:
	origin_actions._update_shifter_status()

func _shift_command(name:String)->void:
	origin_actions._shift_command(name)

func _shifter_tick(delta:float)->void:
	origin_actions._shifter_tick(delta)

func _play_shifter_source_attack()->void:
	origin_actions._play_shifter_source_attack()

func _toggle_arena_leather_preview()->void:
	origin_actions._toggle_arena_leather_preview()

func _toggle_arena_outfit_preview(item_id:String)->void:
	origin_actions._toggle_arena_outfit_preview(item_id)

func _grant_arena_outfits()->void:
	origin_actions._grant_arena_outfits()

func _refresh_equipped_abilities(body_id:String)->void:
	inventory_equipment._refresh_equipped_abilities(body_id)

func _on_equipment_changed(slot: String, item_id: String) -> void:
	return inventory_equipment._on_equipment_changed(slot,item_id)

var status: Label
var hud: Control
var performance_diagnostics:CanvasLayer
var menu_panel: PanelContainer
var _pc_pause:Control:
	get:return player_controls._pc_pause
	set(value):player_controls._pc_pause=value
var inventory_panel:Control:
	get:return inventory_equipment.inventory_panel
	set(value):inventory_equipment.inventory_panel=value
var loot_dialog:Node:
	get:return inventory_equipment.loot_dialog
	set(value):inventory_equipment.loot_dialog=value
var _loot_hud_previous_z:int:
	get:return inventory_equipment._loot_hud_previous_z
	set(value):inventory_equipment._loot_hud_previous_z=value
var _loot_hud_available:bool:
	get:return inventory_equipment._loot_hud_available
	set(value):inventory_equipment._loot_hud_available=value
var terrain_layer: Node3D
var ground_cover_layer: Node3D
var terrain_blend_label: Label
var quest_goblin_kills := 0
var rng := RandomNumberGenerator.new()
# Building hundreds of imported scenes and collision shapes in _ready
# caused a long frame stall. Queue deterministic specifications first,
# then instantiate a few per frame with a bounded main-thread budget.
const SCENERY_FRAME_BUDGET_USEC = SCENERY_STREAM.SCENERY_FRAME_BUDGET_USEC
const SCENERY_MAX_PER_FRAME = SCENERY_STREAM.SCENERY_MAX_PER_FRAME
const SCENERY_CHUNK_METERS = SCENERY_STREAM.SCENERY_CHUNK_METERS
const TERRAIN_CHUNK_RADIUS := 4
const SCENERY_ACTIVE_RADIUS = SCENERY_STREAM.SCENERY_ACTIVE_RADIUS
const SCENERY_UNLOAD_RADIUS = SCENERY_STREAM.SCENERY_UNLOAD_RADIUS
const SCENERY_UPDATE_METERS = SCENERY_STREAM.SCENERY_UPDATE_METERS
const SCENERY_UPDATE_SECONDS = SCENERY_STREAM.SCENERY_UPDATE_SECONDS
var chunk_jobs:Dictionary:
	get:return scenery_stream.chunk_jobs
var chunk_nodes:Dictionary:
	get:return scenery_stream.chunk_nodes
var chunk_pending:Array[Dictionary]:
	get:return scenery_stream.chunk_pending
var chunk_pending_ids:Dictionary:
	get:return scenery_stream.chunk_pending_ids
var chunk_ready:Dictionary:
	get:return scenery_stream.chunk_ready
var chunk_keep:Dictionary:
	get:return scenery_stream.chunk_keep
var chunk_center:Vector2i:
	get:return scenery_stream.chunk_center
var chunk_update_left:float:
	get:return scenery_stream.chunk_update_left
var chunk_last_pos:Vector3:
	get:return scenery_stream.chunk_last_pos
var scenery_root:Node3D:
	get:return scenery_stream.scenery_root
# Preserve source assets and placements; on Android render only nearby forest.
const MOBILE_SCENERY_VISIBLE_M := 27.0
const MOBILE_SCENERY_REFRESH_M := 3.0
const MOBILE_SCENERY_REFRESH_SECONDS := 0.45
var mobile_scenery:Array[Node3D]:
	get:return scenery_stream.mobile_scenery
var phone_settings:Dictionary = {}
var draw_distance_m:float=40.0
var mobile_scenery_limit_m := MOBILE_SCENERY_VISIBLE_M
var _mobile_scenery_last_pos := Vector3.INF
var _mobile_scenery_refresh_left := 0.0
var scenery_jobs:Array[Dictionary]:
	get:return scenery_stream.scenery_jobs
# On phones the remaining campfire landmark is loaded only when approached.
# They remain in scenery_jobs as authored placements, never downscaled.
var mobile_landmark_jobs:Array[Dictionary]:
	get:return scenery_stream.mobile_landmark_jobs
var mobile_landmark_nodes:Dictionary:
	get:return scenery_stream.mobile_landmark_nodes
var scenery_next := 0
var scenery_scene_cache:Dictionary:
	get:return scenery_stream.scenery_scene_cache
var scenery_placed:int:
	get:return scenery_stream.scenery_placed
var scenery_finished := false
# Keep the loading overlay present until all initial Android enemy models have
# finished their staggered spawn. Distant chunks still stream on approach.
var _mobile_startup_enemies_scheduled := false
var _mobile_startup_warmup_frames := 0
# Android starts only the player and nearby scenery first. Load forest-floor
# model groups next, then begin enemy GLB requests behind the loading overlay.
# Keep the exact source models, textures, skeletons and full enemy population.
const STARTUP_DIAGNOSTICS := "user://world_startup_diagnostics.cfg"
const BOOT_DIAGNOSTICS = preload("res://world_startup_diagnostics.gd")
var _last_startup_stage := ""
var diagnostic_mode := DIAG_MODE.NORMAL
var _gameplay_sample_previous := -1
var _gameplay_checkpoint_second := -1
var _gameplay_started_at_usec := 0
func _startup_note(stage:String)->void:
	if stage == _last_startup_stage: return
	_last_startup_stage = stage
	BOOT_DIAGNOSTICS.mark(stage)
func mesh_at(parent: Node3D, mesh: Mesh, pos: Vector3, color: Color) -> MeshInstance3D:
	return scene_builder.mesh_at(parent,mesh,pos,color)
func lowest_mesh(node: Node3D, relative: Transform3D) -> float:
	return scene_builder.lowest_mesh(node,relative)
func ground_visual(model: Node3D):
	return scene_builder.ground_visual(model)
func body(pos: Vector3, asset: String, color: Color, is_goblin := false) -> CharacterBody3D:
	return scene_builder.body(pos,asset,color,is_goblin)
func _build_arena_floor(ground:StaticBody3D)->void:
	scene_builder._build_arena_floor(ground)

func _ready():
	scene_builder=preload("res://world_scene_builder.gd").new()
	scene_builder.name="World_scene_builder"
	add_child(scene_builder)
	player_controls=preload("res://world_player_controls.gd").new()
	player_controls.name="World_player_controls"
	add_child(player_controls)
	player_presentation=preload("res://world_player_presentation.gd").new()
	player_presentation.name="World_player_presentation"
	add_child(player_presentation)
	player_combat=preload("res://world_player_combat.gd").new()
	player_combat.name="World_player_combat"
	add_child(player_combat)
	player_status=preload("res://world_player_status.gd").new()
	player_status.name="World_player_status"
	add_child(player_status)
	spell_effects=preload("res://world_spell_effects.gd").new()
	spell_effects.name="World_spell_effects"
	add_child(spell_effects)
	spell_targeting=preload("res://world_spell_targeting.gd").new()
	spell_targeting.name="World_spell_targeting"
	add_child(spell_targeting)
	spellbook=preload("res://world_spellbook.gd").new()
	spellbook.name="World_spellbook"
	add_child(spellbook)
	origin_actions=preload("res://world_origin_actions.gd").new()
	origin_actions.name="World_origin_actions"
	add_child(origin_actions)
	abilities_controller=preload("res://world_abilities_controller.gd").new()
	abilities_controller.name="WorldAbilitiesController"
	add_child(abilities_controller)
	inventory_equipment=preload("res://world_inventory_equipment.gd").new()
	inventory_equipment.name="WorldInventoryEquipment"
	add_child(inventory_equipment)
	rest_recovery=preload("res://world_rest_recovery.gd").new()
	rest_recovery.name="WorldRestRecovery"
	add_child(rest_recovery)
	clock_lighting=preload("res://world_clock_lighting.gd").new()
	clock_lighting.name="WorldClockLighting"
	add_child(clock_lighting)
	scenery_stream=SCENERY_STREAM.new()
	scenery_stream.name="WorldSceneryStream"
	add_child(scenery_stream)
	player_motion=preload("res://world_player_motion.gd").new()
	player_motion.name="WorldPlayerMotion"
	add_child(player_motion)
	player_camera=preload("res://world_player_camera.gd").new()
	player_camera.name="WorldPlayerCamera"
	add_child(player_camera)
	spell_visuals=preload("res://world_spell_visuals.gd").new()
	spell_visuals.name="WorldSpellVisuals"
	add_child(spell_visuals)
	targeting_controller=preload("res://world_targeting_controller.gd").new()
	targeting_controller.name="WorldTargeting"
	add_child(targeting_controller)
	_build_scene()
	quest_controller=preload("res://bounty_quest_controller.gd").new()
	quest_controller.name="BountyQuestController"
	add_child(quest_controller)
	quest_controller.setup()
	if procedural_expedition_mode:
		expedition_controller=preload("res://procedural_expedition_controller.gd").new()
		expedition_controller.name="ExpeditionReturnController"
		add_child(expedition_controller)
	if hub_mode:
		hub_party_controller=preload("res://hub_party_controller.gd").new()
		hub_party_controller.name="HubPartyController"
		add_child(hub_party_controller)
		hub_party_controller.setup()

func _build_scene():
	return scene_builder._build_scene()
func _place_scenery(job: Dictionary,owner:Node3D=null) -> Node3D:
	return scenery_stream._place_scenery(job,owner)

func _sync_mobile_landmarks()->void:
	scenery_stream._sync_mobile_landmarks()

static func _scenery_chunk_at(pos:Vector3)->Vector2i:
	return SCENERY_STREAM._scenery_chunk_at(pos)

func _refresh_streamed_scenery(pos:Vector3,force:bool=false)->void:
	scenery_stream._refresh_streamed_scenery(pos,force)

func _process_chunk_queue()->void:
	scenery_stream._process_chunk_queue()

func _refresh_mobile_scenery(dt:float)->void:
	scenery_stream._refresh_mobile_scenery(dt)

func _process(_delta: float) -> void:
	if procedural_expedition_mode:
		# The landing mesh and all eight neighboring collision/scenery
		# sectors must be ready before ForestLoading reveals the character.
		if not is_instance_valid(procedural_expedition) or not procedural_expedition.spawn_preload_ready:
			_gameplay_active=false
			if ForestLoading.visible:
				ForestLoading.report(0.89+0.095*float(procedural_expedition.spawn_preload_built)/9.0
					if is_instance_valid(procedural_expedition) else 0.89,
					"Preparing Eclipsed Wilds landing area...")
			return
		if not _gameplay_started_once:
			_startup_note("Eclipsed Wilds landing ready")
			_gameplay_active=true
			_gameplay_started_once=true
			_gameplay_started_at_usec=Time.get_ticks_usec()
			if ForestLoading.visible:ForestLoading.finish()
			_sync_pc_mouse_mode()
			# Test encounter: the two ogres stand where they can be seen, outside notice range.
			if is_instance_valid(enemies):preload("res://sewer_enemies.gd").spawn_wilds_ogres(enemies)
		set_process(false)
		return
	if combat_arena_mode or bounty_area_mode:
		if not is_instance_valid(enemies) or not is_instance_valid(player):return
		if not is_instance_valid(enemies.player):
			if not pc_mode:enemies.setup(player)
			return
		if not enemies.initial_population or enemies.initial_remaining>0:return
		if _mobile_startup_warmup_frames<3:
			_mobile_startup_warmup_frames+=1
			return
		_startup_note("arena ready")
		_gameplay_active=true
		_gameplay_started_once=true
		_gameplay_started_at_usec=Time.get_ticks_usec()
		if ForestLoading.visible:ForestLoading.finish()
		_sync_pc_mouse_mode()
		set_process(false)
		return
	if scenery_finished:
		if not pc_mode and not hub_mode and not procedural_expedition_mode and is_instance_valid(enemies) and not is_instance_valid(enemies.player):
			if not DIAG_MODE.skip_enemies(diagnostic_mode):
				_startup_note("enemies scheduling")
				enemies.setup(player)
				_mobile_startup_enemies_scheduled = true
			else:
				_startup_note("enemies skipped for diagnostic run")
		# Enemy source GLB decoding and staggered instantiation used to run after
		# the loading overlay was hidden. On Android keep them behind the same
		# loading screen, with the spawner's bounded work per physics frame.
		if not pc_mode and _mobile_startup_enemies_scheduled and is_instance_valid(enemies):
			if enemies.initial_remaining > 0 or not enemies.initial_population:
				_startup_note("initial enemies %d/%d" % [enemies.STARTING_POPULATION-enemies.initial_remaining,enemies.STARTING_POPULATION])
				if ForestLoading.visible:
					var done:float=float(enemies.STARTING_POPULATION-enemies.initial_remaining)/float(enemies.STARTING_POPULATION)
					ForestLoading.report(0.90+0.09*done,"Preparing nearby enemies... %d / %d" % [enemies.STARTING_POPULATION-enemies.initial_remaining,enemies.STARTING_POPULATION])
				return
			# Allow a few display frames for skinned meshes and scenery to reach
			# the renderer before dismissing the overlay. No new assets are loaded.
			if _mobile_startup_warmup_frames < 3:
				_mobile_startup_warmup_frames += 1
				if ForestLoading.visible:ForestLoading.report(0.99,"Finalizing forest rendering...")
				return
		_startup_note("ready")
		_gameplay_active=true
		_gameplay_started_once=true
		_gameplay_started_at_usec = Time.get_ticks_usec()
		if ForestLoading.visible:
			ForestLoading.finish()
			_sync_pc_mouse_mode()
		set_process(false)
		return
	var deadline: int = Time.get_ticks_usec() + SCENERY_FRAME_BUDGET_USEC
	var placed_this_frame := 0
	_process_chunk_queue()
	# Finish initial local chunks, not the entire 220m world.
	scenery_next=scenery_placed
	placed_this_frame=SCENERY_MAX_PER_FRAME if chunk_pending.size()>0 else 0
	if ForestLoading.visible:
		ForestLoading.report(0.5 + 0.5 * float(scenery_next) / float(maxi(1, scenery_jobs.size())),
			"Growing forest scenery... %d / %d" % [scenery_next, scenery_jobs.size()])
	if chunk_pending.is_empty():
		scenery_finished = true
		# Keep deterministic job specifications for later chunk reloads.
		scenery_scene_cache.clear()
		if not pc_mode:
			_startup_note("ground tiles ready")
		else:
			_startup_note("ready")
			_gameplay_active=true
			_gameplay_started_once=true
			if ForestLoading.visible:
				ForestLoading.finish()
				_sync_pc_mouse_mode()
			set_process(false)

func _sync_pc_mouse_mode() -> void:
	player_controls._sync_pc_mouse_mode()

func _leave_world() -> void:
	_persist_world_clock()
	_persist_rest_state()
	BOOT_DIAGNOSTICS.mark_clean_return()
	get_tree().paused = false
	if pc_mode:
		mouse_looking = false
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	get_tree().change_scene_to_file("res://front_menu.tscn")

func _notification(what: int) -> void:
	if what in [NOTIFICATION_APPLICATION_FOCUS_OUT,NOTIFICATION_APPLICATION_PAUSED,NOTIFICATION_WM_WINDOW_FOCUS_OUT]:
		_gameplay_active=false
		_q_pressed_at_msec=0
		if is_instance_valid(targeting_overlay):_cancel_combat_targeting()
		if _gameplay_started_once:
			_persist_world_clock()
			_persist_rest_state()
	elif what in [NOTIFICATION_APPLICATION_FOCUS_IN,NOTIFICATION_APPLICATION_RESUMED,NOTIFICATION_WM_WINDOW_FOCUS_IN]:
		_gameplay_active=true
	if not pc_mode: return
	if what == NOTIFICATION_WM_WINDOW_FOCUS_OUT:
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	elif what == NOTIFICATION_WM_WINDOW_FOCUS_IN and is_inside_tree():
		_sync_pc_mouse_mode()

func _inventory_closed() -> void:
	return inventory_equipment._inventory_closed()

func _persist_rest_state()->void:
	rest_recovery._persist_rest_state()

func _persist_world_clock()->void:
	clock_lighting._persist_world_clock()

func _combat_owner_key()->String:
	return player_status._combat_owner_key()

func _load_combat_status() -> void:
	player_status._load_combat_status()

func _save_combat_status() -> void:
	player_status._save_combat_status()

func apply_player_condition(id:String,source:String="",duration:float=-1.0,
		save_ability:String="",save_dc:int=0,tags:Array=[],repeat_save:bool=false) -> bool:
	return player_status.apply_player_condition(id,source,duration,save_ability,save_dc,tags,repeat_save)

func clear_player_condition(id:String,source:String="") -> void:
	player_status.clear_player_condition(id,source)

func _effective_player_max_hp()->int:
	return player_status._effective_player_max_hp()

func _player_skill_bonus(skill:String)->int:
	return player_status._player_skill_bonus(skill)

func _guided_skill_bonus(skill:String)->int:
	return player_status._guided_skill_bonus(skill)

func _player_passive_perception()->int:
	return player_status._player_passive_perception()

func _can_hide_now()->bool:
	return player_status._can_hide_now()

func _player_perception_search()->void:
	player_status._player_perception_search()

func _player_size()->String:
	return player_status._player_size()

func _selected_enemy(max_distance:float=2.2)->CharacterBody3D:
	return player_combat._selected_enemy(max_distance)

func start_concentration(spell:String,duration:float=-1.0)->void:
	player_status.start_concentration(spell,duration)

func end_concentration()->void:
	player_status.end_concentration()

func _refresh_condition_icons()->void:
	player_presentation._refresh_condition_icons()

func _is_player_fighter()->bool:
	return abilities_controller._is_player_fighter()

func _fighter_style()->String:
	return abilities_controller._fighter_style()

func _second_wind_uses()->int:
	return abilities_controller._second_wind_uses()

func _war_priest_available()->bool:
	return abilities_controller._war_priest_available()

func _nearby_sleeper()->CharacterBody3D:
	return abilities_controller._nearby_sleeper()

func _general_ability_available(name:String)->bool:
	return abilities_controller._general_ability_available(name)

func _open_racial_abilities()->void:
	abilities_controller._open_racial_abilities()

func _open_general_abilities()->void:
	abilities_controller._open_general_abilities()

func _open_class_spells()->void:
	spellbook._open_class_spells()

func _show_reaction_settings() -> void:
	spellbook._show_reaction_settings()

func _show_spell_hotbar(available: Array) -> void:
	spellbook._show_spell_hotbar(available)

func _assign_spell_hotbar(index: int, spell: String) -> void:
	spellbook._assign_spell_hotbar(index,spell)

func _activate_hotbar(index: int) -> void:
	spellbook._activate_hotbar(index)

func _spell_slot_level(spell: String) -> int:
	return spellbook._spell_slot_level(spell)

func _spend_casting_slot(spell: String) -> int:
	return spellbook._spend_casting_slot(spell)

func _select_book_spell(spell: String) -> void:
	spellbook._select_book_spell(spell)

func _dispatch_book_spell(spell: String) -> void:
	spellbook._dispatch_book_spell(spell)

func _cast_blocker(spell:String,ritual:bool=false,action_already_spent:=false)->String:
	return spellbook._cast_blocker(spell,ritual,action_already_spent)

func _spell_component_blocker(spell: String, gear: RefCounted) -> String:
	return spellbook._spell_component_blocker(spell,gear)

func _magic_missile_targets(range_ft:float=120.0)->Array[CharacterBody3D]:
	return spell_targeting._magic_missile_targets(range_ft)

func _acid_target_eligible(target:CharacterBody3D)->bool:
	return spell_targeting._acid_target_eligible(target)

func _begin_acid_splash()->void:
	spell_targeting._begin_acid_splash()

func _cast_acid_splash(first:CharacterBody3D,second:CharacterBody3D)->void:
	spell_targeting._cast_acid_splash(first,second)

func _begin_bane()->void:
	spell_targeting._begin_bane()

func _assign_bane(target:CharacterBody3D)->void:
	spell_targeting._assign_bane(target)

func _cast_bane()->void:
	spell_targeting._cast_bane()

func bane_penalty(target:CharacterBody3D)->int:
	return spell_effects.bane_penalty(target)

func _begin_magic_missile()->void:
	spell_targeting._begin_magic_missile()

func _show_magic_missile_targets(bane:bool=false)->void:
	spell_targeting._show_magic_missile_targets(bane)

func _assign_magic_missile(target:CharacterBody3D)->void:
	spell_targeting._assign_magic_missile(target)

func _spell_combat_active() -> bool:
	return spellbook._spell_combat_active()

func _confirm_spell_ritual(spell: String) -> void:
	spellbook._confirm_spell_ritual(spell)

func _cast_detect_magic_ritual() -> void:
	spellbook._cast_detect_magic_ritual()

func _nearby_magic(visible_only:bool)->Array[String]:
	return spell_effects._nearby_magic(visible_only)

func _scan_detect_magic(dt:float)->void:
	spell_effects._scan_detect_magic(dt)

func _begin_ground_spell(spell:String)->void:
	spell_targeting._begin_ground_spell(spell)

func _cancel_ground_spell()->void:
	spell_targeting._cancel_ground_spell()

func _spell_point_is_valid(spell: String, point: Vector3) -> bool:
	return spell_targeting._spell_point_is_valid(spell,point)

func _spell_ground_point(screen_position: Vector2) -> Variant:
	return spell_targeting._spell_ground_point(screen_position)

func _spell_direction(point: Vector3) -> Vector2:
	return spell_targeting._spell_direction(point)

func _preview_spell_point(point: Vector3) -> void:
	spell_visuals._preview_spell_point(point)

func _spell_preview_ring(surface: ImmediateMesh, point: Vector3, color: Color) -> void:
	spell_visuals._spell_preview_ring(surface,point,color)

func _move_spell_preview(screen_position: Vector2) -> void:
	spell_visuals._move_spell_preview(screen_position)

func _aim_ground_spell(screen_position: Vector2, forced_point:Variant=null) -> void:
	spell_targeting._aim_ground_spell(screen_position,forced_point)

func _faerie_fire_marks(body:Node3D)->bool:
	return spell_effects._faerie_fire_marks(body)

func _clear_faerie_fire()->void:
	spell_visuals._clear_faerie_fire()

func _mark_faerie_fire(body:Node3D)->void:
	spell_visuals._mark_faerie_fire(body)

func _inside_faerie_fire(point:Vector3,body:Node3D)->bool:
	return spell_effects._inside_faerie_fire(point,body)

func _cast_faerie_fire(point:Vector3)->void:
	spell_effects._cast_faerie_fire(point)

func _cast_fog_cloud(point:Vector3, level := 1)->void:
	spell_effects._cast_fog_cloud(point,level)

func fog_obscures(origin:Vector3,destination:Vector3)->bool:
	return spell_effects.fog_obscures(origin,destination)

func _sync_fog_cloud_visual()->void:
	spell_visuals._sync_fog_cloud_visual()

func _resolve_sleep(point:Vector3,hp_pool:int)->int:
	return spell_effects._resolve_sleep(point,hp_pool)

func _spell_area_visible(point: Vector3) -> bool:
	return spell_effects._spell_area_visible(point)

func _create_grease(point: Vector3, dc: int) -> void:
	spell_effects._create_grease(point,dc)

func _grease_marker(point: Vector3) -> MeshInstance3D:
	return spell_effects._grease_marker(point)

func _advance_grease(dt:float)->void:
	spell_effects._advance_grease(dt)

func grease_movement_factor(point:Vector3)->float:
	return spell_effects.grease_movement_factor(point)

func _spell_choice_menu(options:Array,handler:Callable)->void:
	spell_targeting._spell_choice_menu(options,handler)

func _loaded_campfire()->Node3D:
	return spell_effects._loaded_campfire()

func _open_water_spell()->void:
	spell_targeting._open_water_spell()

func _choose_water_spell(mode:String)->void:
	spell_targeting._choose_water_spell(mode)

func _water_area_half_width(level: int) -> float:
	return spell_effects._water_area_half_width(level)

func _water_area_contains(center:Vector3,point:Vector3,level:=1)->bool:
	return spell_effects._water_area_contains(center,point,level)

func _apply_water_area(point:Vector3, level := 1)->void:
	spell_effects._apply_water_area(point,level)

func _open_thaumaturgy()->void:
	spell_targeting._open_thaumaturgy()

func _cast_thaumaturgy_choice(mode:String)->void:
	spell_targeting._cast_thaumaturgy_choice(mode)

func _thaumaturgy_sound(point:Vector3)->void:
	spell_effects._thaumaturgy_sound(point)

func _open_command()->void:
	spell_targeting._open_command()

func _target_command(word: String) -> void:
	spell_targeting._target_command(word)

func _show_command_targets(word: String, selected: Array[CharacterBody3D]) -> void:
	spell_targeting._show_command_targets(word,selected)

func _command_target_near(selected: Array[CharacterBody3D], target: CharacterBody3D) -> bool:
	return spell_targeting._command_target_near(selected,target)

func _cast_command_targets(word: String, selected: Array[CharacterBody3D]) -> void:
	spell_targeting._cast_command_targets(word,selected)

func _open_chromatic_orb()->void:
	spell_targeting._open_chromatic_orb()

func protected_from_creature(mob:Dictionary)->bool:
	return spell_effects.protected_from_creature(mob)

func _protected_effect_source(source:String)->bool:
	return spell_effects._protected_effect_source(source)

func _confirm_extended_cast(spell: String, detail: String, aim: Vector2, seconds: float) -> void:
	spellbook._confirm_extended_cast(spell,detail,aim,seconds)

func _begin_extended_cast(spell: String, detail: String, aim: Vector2, seconds: float, in_combat: bool) -> void:
	spellbook._begin_extended_cast(spell,detail,aim,seconds,in_combat)

func _advance_extended_cast(dt: float) -> void:
	spellbook._advance_extended_cast(dt)

func _finish_extended_cast(wait: float, action_already_spent: bool) -> void:
	spellbook._finish_extended_cast(wait,action_already_spent)

func _cancel_extended_cast() -> void:
	spellbook._cancel_extended_cast()

func _cast_class_spell(spell:String,damage_type:String="",area_direction:=Vector2.ZERO,past_cast_time:=false,action_already_spent:=false)->void:
	spell_effects._cast_class_spell(spell,damage_type,area_direction,past_cast_time,action_already_spent)

func _cast_self_area(spell: String, forward := Vector2.ZERO, level := 1) -> void:
	spell_effects._cast_self_area(spell,forward,level)

func try_warding_flare(target:CharacterBody3D,already_disadvantaged:bool,blind_immune:bool)->bool:
	return abilities_controller.try_warding_flare(target,already_disadvantaged,blind_immune)

func try_shield_reaction(roll:Dictionary)->bool:
	return spell_effects.try_shield_reaction(roll)

func class_effect_active(spell:String)->bool:
	return spell_effects.class_effect_active(spell)

func _heal_with_lay_on_hands(requested:int)->void:
	abilities_controller._heal_with_lay_on_hands(requested)

func _use_divine_sense()->void:
	abilities_controller._use_divine_sense()

func _update_divine_sense(dt:float)->void:
	abilities_controller._update_divine_sense(dt)

func _tinkering_item_key(gear:RefCounted)->String:
	return abilities_controller._tinkering_item_key(gear)

func _toggle_tinkering_light()->void:
	abilities_controller._toggle_tinkering_light()

func _use_general_ability(name:String)->void:
	abilities_controller._use_general_ability(name)

func advance_wait(seconds:float)->void:
	clock_lighting.advance_wait(seconds)

func _gain_survival_exhaustion(levels:int)->void:
	rest_recovery._gain_survival_exhaustion(levels)

func _build_rest_menu(layer:CanvasLayer)->void:
	rest_recovery._build_rest_menu(layer)

func _rest_safe()->bool:
	return rest_recovery._rest_safe()

func _refresh_rest_menu(message:String="")->void:
	rest_recovery._refresh_rest_menu(message)

func _open_rest_menu()->void:
	rest_recovery._open_rest_menu()

func _begin_rest(kind:String)->void:
	rest_recovery._begin_rest(kind)

func _show_rest_preparation()->void:
	rest_recovery._show_rest_preparation()

func _toggle_rest_preparation(_chosen:bool,_spell:String,_limit:int)->void:
	rest_recovery._toggle_rest_preparation(_chosen,_spell,_limit)

func _save_rest_preparation()->void:
	rest_recovery._save_rest_preparation()

func _use_arcane_recovery()->void:
	rest_recovery._use_arcane_recovery()

func _spend_rest_hit_die()->void:
	rest_recovery._spend_rest_hit_die()

func _consume_rest_supply(kind:String)->void:
	rest_recovery._consume_rest_supply(kind)

func register_rest_resource(id:String,maximum:int,recharge_type:String)->void:
	rest_recovery.register_rest_resource(id,maximum,recharge_type)

func spend_rest_resource(id:String)->bool:
	return rest_recovery.spend_rest_resource(id)

func _spell_attack_bonus()->int:
	return spell_effects._spell_attack_bonus()

func _spell_save_bonus()->int:
	return spell_effects._spell_save_bonus()

func _player_repeat_save(row:Dictionary)->bool:
	return player_status._player_repeat_save(row)

func _advance_combat_status(dt:float)->void:
	player_status._advance_combat_status(dt)

func _exit_tree() -> void:
	if hub_mode and is_instance_valid(hub_party_controller):hub_party_controller.save_current()
	INVENTORY.test_room_mode=false
	_persist_world_clock()
	_save_combat_status()
	BOOT_DIAGNOSTICS.mark_clean_return()
	if get_tree() != null: get_tree().paused = false

func toggle_inventory(tab: String = "") -> void:
	return inventory_equipment.toggle_inventory(tab)

func _open_pc_corpse_loot(corpse:Node3D,item:Dictionary)->void:
	inventory_equipment._open_pc_corpse_loot(corpse,item)

func _search_nearest_corpse() -> void:
	return inventory_equipment._search_nearest_corpse()

func _open_pc_advanced_options()->void:
	player_controls._open_pc_advanced_options()

func _set_pause_visible(open:bool)->void:
	player_controls._set_pause_visible(open)

func _unhandled_key(event: InputEvent) -> void:
	player_controls._unhandled_key(event)

func _unhandled_input(event: InputEvent) -> void:
	player_controls.handle_unhandled_input(event)

func _camera_character_height()->float:
	return player_camera._camera_character_height()

func _camera_eye_height()->float:
	return player_camera._camera_eye_height()

func _camera_third_person_focus_height()->float:
	return player_camera._camera_third_person_focus_height()

func _save_camera_preferences() -> void:
	player_camera._save_camera_preferences()

func set_first_person(enabled: bool) -> void:
	player_camera.set_first_person(enabled)

func _first_person_body_mesh(original: ArrayMesh) -> ArrayMesh:
	return player_camera._first_person_body_mesh(original)

func _action_definitions()->Array[Dictionary]:
	return player_controls._action_definitions()

func _action_record(id:String)->Dictionary:
	return player_controls._action_record(id)

func _update_active_attack_display()->void:
	player_presentation._update_active_attack_display()

func _select_combat_action(id:String)->void:
	player_controls._select_combat_action(id)

func _cast_sacred_flame_at(target:CharacterBody3D)->void:
	player_combat._cast_sacred_flame_at(target)

func _play_sacred_flame_cast_animation()->void:
	player_combat._play_sacred_flame_cast_animation()

func _play_sacred_flame_visual(target:CharacterBody3D,saved:bool,damage:int=0,cast_number:int=0)->void:
	spell_visuals._play_sacred_flame_visual(target,saved,damage,cast_number)

func _play_cantrip_visual(spell:String,target:CharacterBody3D=null,damage_type:String="")->void:
	spell_visuals._play_cantrip_visual(spell,target,damage_type)

func _execute_active_action()->void:
	player_controls._execute_active_action()

func _execute_action_direct(id:String)->void:
	player_controls._execute_action_direct(id)

func _begin_combat_targeting(id:String,mode:String,record:Dictionary)->void:
	targeting_controller._begin_combat_targeting(id,mode,record)

func _finish_combat_targeting()->void:
	targeting_controller._finish_combat_targeting()

func _cancel_combat_targeting()->void:
	targeting_controller._cancel_combat_targeting()

func _confirm_combat_targeting(enemy:CharacterBody3D,point:Vector3)->void:
	targeting_controller._confirm_combat_targeting(enemy,point)

func hud_action(name: String):
	return player_controls.hud_action(name)

func play_imported_animation(state: String) -> void:
	player_presentation.play_imported_animation(state)
func toggle_angle():
	return player_controls.toggle_angle()
func action(title: String):
	return player_controls.action(title)

func _player_reaction_attack(target:CharacterBody3D)->void:
	player_combat._player_reaction_attack(target)

func _on_enemy_grappled(attacker:CharacterBody3D)->void:
	player_combat._on_enemy_grappled(attacker)

func _on_enemy_grapple_ended(attacker:CharacterBody3D)->void:
	player_combat._on_enemy_grapple_ended(attacker)

func _on_enemy_attack(kind: String, hit: bool, damage: int, attack_name: String, attacker_position:Vector3=Vector3.INF) -> void:
	player_combat._on_enemy_attack(kind,hit,damage,attack_name,attacker_position)

func _show_combat_notice(message: String) -> void:
	player_presentation._show_combat_notice(message)

func _unlock_target()->void:
	targeting_controller._unlock_target()

func _lock_candidates()->Array[CharacterBody3D]:
	return targeting_controller._lock_candidates()

func _cycle_locked_target()->void:
	targeting_controller._cycle_locked_target()

func _refresh_target() -> void:
	targeting_controller._refresh_target()

func _offhand_weapon()->String:
	return player_combat._offhand_weapon()

func _offhand_attack()->void:
	player_combat._offhand_attack()

func _player_attack_profile(slot:String="Main Hand")->Dictionary:
	return player_combat._player_attack_profile(slot)

func _player_attack_range()->float:
	return player_combat._player_attack_range()

func _sync_crouch_stance()->void:
	player_combat._sync_crouch_stance()

func _reveal_attack_noise()->void:
	player_combat._reveal_attack_noise()

func _attack_once(war_priest:bool=false) -> void:
	player_combat._attack_once(war_priest)

func _has_adjacent_ranged_threat()->bool:
	return player_combat._has_adjacent_ranged_threat()
func _can_attack_target(target:CharacterBody3D)->bool:
	return player_combat._can_attack_target(target)

func _apply_true_strike(target:CharacterBody3D,strike:Dictionary)->void:
	spell_effects._apply_true_strike(target,strike)

func _spend_primary_action()->void:
	player_combat._spend_primary_action()

func _witch_bolt_connected()->bool:
	return spell_effects._witch_bolt_connected()

func _sustain_witch_bolt()->void:
	spell_effects._sustain_witch_bolt()

func _resolve_player_strike(target:CharacterBody3D,strike:Dictionary)->bool:
	return player_combat._resolve_player_strike(target,strike)

func _apply_gameplay_speed(rate:int)->void:
	clock_lighting._apply_gameplay_speed(rate)

func _simulation_blocked()->bool:
	return clock_lighting._simulation_blocked()

func _simulation_active()->bool:
	return clock_lighting._simulation_active()

func _nearest_visible_target(max_distance:float)->CharacterBody3D:
	return player_status._nearest_visible_target(max_distance)

func _refresh_enemy_visibility()->void:
	player_status._refresh_enemy_visibility()

func _update_world_clock_label()->void:
	clock_lighting._update_world_clock_label()

func _update_world_lighting()->void:
	clock_lighting._update_world_lighting()

func _cover_at(position:Vector3)->String:
	return clock_lighting._cover_at(position)

func register_light_source(kind:String,position:Vector3,direction:Vector3=Vector3.FORWARD)->int:
	return clock_lighting.register_light_source(kind,position,direction)

func unregister_light_source(index:int)->void:
	clock_lighting.unregister_light_source(index)

func _sync_spell_light()->void:
	clock_lighting._sync_spell_light()

func _illumination_blocked(origin:Vector3,target:Vector3,exclude_player:bool=false)->bool:
	return clock_lighting._illumination_blocked(origin,target,exclude_player)

func _light_at(position:Vector3)->int:
	return clock_lighting._light_at(position)

func _sunlight_at(position:Vector3)->bool:
	return clock_lighting._sunlight_at(position)

func _line_blocked(observer:CharacterBody3D,target:CharacterBody3D)->bool:
	return player_status._line_blocked(observer,target)

func _player_can_see(target:CharacterBody3D)->bool:
	return player_status._player_can_see(target)

func _regenerate_hub_mana(delta:float)->void:
	player_status._regenerate_hub_mana(delta)

func _update_combat_hud() -> void:
	player_presentation._update_combat_hud()

func _physics_process(dt):
	var active:bool=_simulation_active()
	_regenerate_hub_mana(dt if active else 0.0)
	var time_delta:float=clock_lighting.tick_clock(dt,active)
	if _gameplay_started_at_usec > 0 and (OS.has_feature("android") or OS.get_environment("FOH_TEST_MOBILE_STARTUP") == "1"):
		var elapsed := int((Time.get_ticks_usec() - _gameplay_started_at_usec) / 1000000)
		if elapsed != _gameplay_sample_previous and (elapsed <= 12 or elapsed % 5 == 0):
			_gameplay_sample_previous=elapsed
			var visible_count:=0
			for object in mobile_scenery:
				if is_instance_valid(object) and object.visible:visible_count+=1
			BOOT_DIAGNOSTICS.record_runtime(elapsed,enemies.mobs.size(),enemies.initial_remaining,visible_count,0,diagnostic_mode)
		var checkpoint := 1 if elapsed >= 1 else 0
		for threshold in [3,10,30,60,120]:
			if elapsed >= threshold: checkpoint = threshold
		if checkpoint > _gameplay_checkpoint_second:
			_gameplay_checkpoint_second = checkpoint
			if checkpoint > 0: BOOT_DIAGNOSTICS.mark("gameplay %ds" % checkpoint,checkpoint)
	targeting_controller.tick_hold()
	_advance_combat_status(time_delta)
	_shifter_tick(time_delta)
	_advance_extended_cast(time_delta)
	var movement:Dictionary=player_motion.move_player(dt,time_delta)
	_refresh_mobile_scenery(dt)
	if chunk_pending.size()>0 and scenery_finished:_process_chunk_queue()
	if is_instance_valid(enemies):
		enemies.player_conditions=player_conditions
		enemies.player_dodging=float(player_actions.get("dodge",0.0))>0.0
		if is_instance_valid(player_grappled_enemy) and not enemies.target_is_alive(player_grappled_enemy):
			player_grappled_enemy=null
		if is_instance_valid(player_grappled_by) and not enemies.target_is_alive(player_grappled_by):
			clear_player_condition("grappled","enemy:%d" % player_grappled_by.get_instance_id())
			player_grappled_by=null
		var available:=is_instance_valid(enemies.nearest_corpse(player.global_position))
		if available!=_loot_hud_available:
			_loot_hud_available=available
			hud.loot_available=available
			hud.queue_redraw()
	_refresh_target()
	_visibility_refresh_elapsed+=dt
	if _visibility_refresh_elapsed>=0.30:
		_visibility_refresh_elapsed=0.0
		_refresh_enemy_visibility()
	player_motion.animate_player(dt,movement.direction,movement.is_running)
	player_camera.update_camera()
	jump_cooldown = maxf(0.0, jump_cooldown-time_delta)
	combat_notice_left = maxf(0.0,combat_notice_left-dt)
	if combat_notice_left == 0.0 and not combat_notice.is_empty():
		combat_notice = ""
	if auto_attack_enabled and attack <= 0.0 and player_hp > 0 and not is_instance_valid(inventory_panel) and not menu_panel.visible:
		var target: CharacterBody3D = locked_target if enemies.target_is_alive(locked_target) else enemies.nearest_target(player.global_position,_player_attack_range())
		if is_instance_valid(target) and _player_can_see(target) and enemies.flat_distance(player.global_position,target.global_position) <= _player_attack_range():
			_attack_once()
	_update_combat_hud()


func _refresh_player_armor_speed()->void:
	inventory_equipment._refresh_player_armor_speed()

func _current_player_ac()->int:
	return inventory_equipment._current_player_ac()

func _refresh_player_ac()->void:
	inventory_equipment._refresh_player_ac()

func _character_sheet_summary()->Dictionary:
	return inventory_equipment._character_sheet_summary()

func _step_up_portal(motion:Vector3)->void:
	player_motion._step_up_portal(motion)

func _play_spell_area_visual(spell:String,point:Vector3)->void:
	spell_visuals._play_spell_area_visual(spell,point)
