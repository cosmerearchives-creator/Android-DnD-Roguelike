extends Node3D
# Separate low-cost arena uses the same combat, inventory and character code.
@export var combat_arena_mode:bool=false
@export var testing_branch_room:bool=false
## The hub changes the map/NPCs only. Gameplay ownership stays in world.gd.
@export var hub_mode:bool=false
var hub_scenery:Node3D
var arena_leather_preview:bool=false
var arena_preview_item:String=""
const FOOT = 0.3048
const GOBLINS = preload("res://goblin_variants.gd")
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
const DIAG_MODE = preload("res://world_diagnostic_mode.gd")
const APPEARANCE = preload("res://character_appearance.gd")
const RACIAL_RULES = preload("res://racial_rules.gd")
const CORE = preload("res://character_rules.gd")
const CHAR_PROFILE = preload("res://character_profile.gd")
const SHIFTER_MONK=preload("res://predefined_shifter.gd")
const SOURCE_IDLE_RETARGET=preload("res://origin_idle_retarget.gd")
const GNOME_IDLE_REFERENCE=preload("res://assets/origin_preview_local/unknown_shifter_source.glb")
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
const TARGETING=preload("res://combat_targeting_overlay.gd")
const SACRED_FLAME_VFX=preload("res://sacred_flame_visual.gd")
var action_preferences:RefCounted
var active_combat_action:String=""
var targeting_overlay:Control
var target_mode:String=""
var target_action:String=""
var tactical_camera_restore:Transform3D
var tactical_camera_projection:int=Camera3D.PROJECTION_PERSPECTIVE
var sacred_flame_cast_count:int=0
var sacred_flame_last_result:Dictionary={}
var player_max_hp:=int(COMBAT.TEST_PLAYER.hp)
var player_temp_hp:=0
var shifter_shift:Dictionary={}
var monk_bonus_ready:=false
var shifter_status_icon:Label
var shifter_source_anim:AnimationPlayer
var origin_source_anim:AnimationPlayer
var player_speed_penalty_ft:=0
var player_cached_ac:=int(COMBAT.TEST_PLAYER.ac)
var _hero_class:String="Fighter"
var rest_state:Dictionary={}
var _rest_popup:PopupPanel
var _rest_details:Label
var _rest_hit_dice:Button
var _rest_arcane_recovery:Button
var _rest_prepare_section:VBoxContainer
var _rest_prepare_draft:Array=[]
var _rest_preparation_open:=false
const SPELL_HOTBAR_SIZE := 4
var _spell_hotbar: Array[String] = ["", "", "", ""]
var _spell_hotbar_keys: Array[int] = [KEY_1, KEY_2, KEY_3, KEY_4]
var _spell_slot_mode := 0
var _manual_level := 0
var _manual_spell := ""
var _ritual_pending := false
var _extended_cast: Dictionary = {}
var _short_rest_in_progress:=false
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
var first_person_meshes: Array[Dictionary] = []
const REST_DANGER_RADIUS_METERS:=12.0
const TEST_ATTACK_COOLDOWN_SECONDS := ACTIONS.ROUND_SECONDS
const TEST_JUMP_COOLDOWN_SECONDS := 1.0
const JUMP_VELOCITY := 4.8
const SNEAK_SPEED_FACTOR := 0.5
const RUN_STICK_THRESHOLD := 0.92
const WALK_SPEED := 30.0 * FOOT / 6.0
var attack := 0.0
var player_conditions:Array=[]
var player_actions:Dictionary=ACTIONS.initial()
var offhand_followup_left:=0.0
var war_priest_followup_left:=0.0
var class_spell_effects:Dictionary={}
var auto_shield_armed:=false
var _auto_opportunity_armed := true
var _reaction_priority: Array[String] = ["Shield", "Opportunity Attack"]
var missile_targets:Array[CharacterBody3D]=[]
var _spell_aim_point: Variant = null
var _spell_aim_outline: MeshInstance3D
var pending_ground_spell:=""
var water_ground_mode:=""
var campfire_extinguished:=false
var grease_zones:Array[Dictionary]=[]
var fog_cloud_visual:MeshInstance3D
var detect_magic_present:=false
var detect_magic_scan_left:=0.0
var spell_light:OmniLight3D
var spell_light_source:=-1
var true_strike_target:CharacterBody3D
var witch_bolt_target:CharacterBody3D
var bane_targets:Array[CharacterBody3D]=[]
var empowered_jump_in_flight:=false
var last_action_spell_level:=-1
var last_bonus_was_spell:=false
var offhand_followup_weapon:=""
var world_clock = CLOCK.new()
var _sun:DirectionalLight3D
var _world_environment:WorldEnvironment
var _light_update_elapsed:=0.0
var _clock_save_elapsed:=0.0
var _visibility_refresh_elapsed:=0.0
var _gameplay_active:=false
var _gameplay_started_once:=false
var _world_time_label:Label
var _sunlight_indicator:Label
var _last_darkvision_visual:bool=false
var _speed_selector:OptionButton
var _weather:String="clear"
var _light_sources:Array=[]
var player_concentration:Dictionary={}
var player_grappled_enemy:CharacterBody3D
var player_grappled_by:CharacterBody3D
var player_stand_left:=0.0
var player_hidden:=false
var player_stealth_total:int=-1
var _footstep_noise_elapsed:=0.0
var _combat_save_elapsed:=0.0
var _status_refresh_elapsed:=0.0
var _condition_icons:HBoxContainer
var _abilities_popup:PopupPanel
var _abilities_list:VBoxContainer
var jump_cooldown := 0.0
var jump_animation_left := 0.0
var running := false
var sneaking := false
const AUTO_LOCK_RANGE := 12.0
const AUTO_ATTACK_RANGE := 5.0 * FOOT
var auto_attack_enabled := false
var lock_enabled := false
var locked_target: CharacterBody3D
var target_marker: Label3D
var player_hp := int(COMBAT.TEST_PLAYER.hp)
var _saved_player_hp:int=-1
var combat_notice := ""
var combat_notice_left := 0.0
var yaw := 0.0
var camera_angle := 60.0
var angle_button: Button
var model_index := 0
var player_weapon_item := ""
var damage_feedback:ColorRect
var punch_left := 0.0
# Avoid rebuilding saved weapon grips/clip transforms every physics frame.
# Applied once per locomotion clip or when the equipped weapon changes.
var _last_fitted_clip := ""
var _last_fitted_weapon := ""
const WEARABLE = preload("res://player_equipment_visual.gd")
const EQUIPMENT_ABILITIES=preload("res://equipment_ability_effects.gd")
var _original_player_scores:Dictionary={}
const MODELS = WEARABLE.MODELS
const MODEL_NAMES = WEARABLE.NAMES
func _testing_branch_appearance()->Dictionary:
	var preset:Dictionary=APPEARANCE.settings()
	preset["race"]="Human"
	preset["subrace"]=""
	preset["gender"]="Female"
	preset["head"]=0
	preset["ears"]=0
	preset["hair"]=0
	preset["beard"]=0
	preset["height_scale"]=1.0
	preset["frame_scale"]=1.0
	preset["weight_scale"]=1.0
	return preset

func _player_asset() -> String:
	if _is_predefined_origin():
		return SHIFTER_MONK.MODEL if _is_shifter_monk() else "res://assets/origin_preview_local/unknown_gnome_source.glb"
	if _is_shifter_monk():return SHIFTER_MONK.MODEL
	if testing_branch_room:return WEARABLE.asset(MODELS[0])
	if model_index==0:
		var profile:=ConfigFile.new()
		if profile.load("user://hero.cfg")==OK and str(profile.get_value("hero","gender_display","Female"))=="Male":
			return WEARABLE.asset("male_no_race")
	return WEARABLE.asset(MODELS[model_index])

func _is_shifter_monk()->bool:
	return _hero_class=="Monk" and str(player_character.get("origin_id",""))==SHIFTER_MONK.ID

func _is_predefined_origin()->bool:
	return str(player_character.get("origin_id","")) in ["unknown_gnome","unknown_shifter"]

func _is_predefined_gnome()->bool:
	return str(player_character.get("origin_id",""))=="unknown_gnome" and _hero_class=="Wizard"

func _provision_gnome_staff()->void:
	# One-time upgrade of pre-existing local Gnome saves, without resetting or
	# changing any player-chosen inventory. New Gnomes already start equipped.
	if not _is_predefined_gnome():return
	var generation:String=str(player_character.get("generation",""))
	if generation.is_empty():return
	var marker:=ConfigFile.new()
	var stamp:="user://gnome_mindcrystal_grant.cfg"
	if marker.load(stamp)==OK and str(marker.get_value("gnome","generation",""))==generation:return
	var gear=INVENTORY.new()
	if gear.count_of(GNOME_STAFF.ID)==0 and not gear.add_item(GNOME_STAFF.ID):
		push_error("Could not grant original Mindcrystal Staff to existing Gnome save")
		return
	if gear.equipped_id("Main Hand")=="" and not gear.set_slot("Main Hand",GNOME_STAFF.ID):
		push_error("Mindcrystal Staff is owned but not equipable")
		return
	marker.set_value("gnome","generation",generation)
	if marker.save(stamp)!=OK:push_error("Mindcrystal Staff grant marker could not be saved")

func _original_predefined_attack()->String:
	return "Punch_Combo" if _is_shifter_monk() else "Attack"

func _shifter_martial_eligible()->bool:
	if not _is_shifter_monk():return false
	var inv=INVENTORY.new()
	var wd:Dictionary=WEAPON_STATS.data(inv.equipped_id("Main Hand"))
	return SHIFTER_MONK.qualify_martial_arts(inv.equipped_id("Main Hand"),inv.equipped_id("Off Hand"),inv.equipped_id("Body"),wd.get("properties",[]),str(wd.get("category","")))

func _shifter_status_text()->String:
	return "SHIFT %ds | THP %d" % [ceili(float(shifter_shift.get("seconds",0))),int(shifter_shift.get("temp_hp",0))] if bool(shifter_shift.get("active",false)) else ""

func _update_shifter_status()->void:
	if is_instance_valid(shifter_status_icon):
		shifter_status_icon.text="◆ "+_shifter_status_text()
		shifter_status_icon.visible=bool(shifter_shift.get("active",false))

func _shift_command(name:String)->void:
	if not _is_shifter_monk() or not is_instance_valid(player) or player_hp<=0:return
	if name=="End Shifting":
		if bool(shifter_shift.get("active",false)):
			SHIFTER_MONK.stop_shifting(shifter_shift)
			player_temp_hp=0
			_show_combat_notice("Shifting ended")
	elif name=="Shifting":
		if not ACTIONS.available(player_actions,player_conditions,"bonus") or int(shifter_shift.get("uses",0))<=0 or int(rest_state.get("resources",{}).get(SHIFTER_MONK.SHIFT_RESOURCE,{}).get("remaining",0))<=0:
			_show_combat_notice("Shifting unavailable until rest")
			return
		if SHIFTER_MONK.begin_shifting(shifter_shift,player_actions,player_character.get("scores",{}),1):
			if not REST.spend_resource(rest_state,SHIFTER_MONK.SHIFT_RESOURCE):
				SHIFTER_MONK.stop_shifting(shifter_shift)
				return
			_persist_rest_state()
			player_temp_hp=int(shifter_shift.get("temp_hp",0))
			_show_combat_notice("Shifting active: %d temporary HP" % player_temp_hp)
	elif name in ["Martial Arts Bonus Strike","Longtooth Bite"]:
		if not _shifter_martial_eligible() or not monk_bonus_ready or not ACTIONS.available(player_actions,player_conditions,"bonus"):
			_show_combat_notice("Martial Arts bonus action unavailable")
			return
		var shifted:=bool(shifter_shift.get("active",false))
		if (name=="Longtooth Bite")!=shifted:
			_show_combat_notice("Wrong bonus attack for Shifting state")
			return
		monk_bonus_ready=false
		player_actions=ACTIONS.spend(player_actions,"bonus")
		var target:CharacterBody3D=_selected_enemy()
		if is_instance_valid(target):
			var profile:Dictionary=SHIFTER_MONK.attack(player_character.get("scores",{}),1,shifted)
			_play_shifter_source_attack()
			_resolve_player_strike(target,profile)
		else:
			_show_combat_notice("No target in melee range")
	_save_combat_status()
	_update_shifter_status()
	_update_combat_hud()

func _shifter_tick(delta:float)->void:
	if not _is_shifter_monk():return
	var was_active:=bool(shifter_shift.get("active",false))
	if was_active:
		SHIFTER_MONK.tick_shifting(shifter_shift,delta)
		if not bool(shifter_shift.get("active",false)):
			player_temp_hp=0
			_show_combat_notice("Shifting expired")
		else:player_temp_hp=int(shifter_shift.get("temp_hp",0))
	_update_shifter_status()

func _play_shifter_source_attack()->void:
	if not _is_shifter_monk():return
	if not is_instance_valid(shifter_source_anim):return
	# Source model, source rig and source clip are all from one user-supplied GLB.
	if shifter_source_anim.has_animation("Punch_Combo"):
		shifter_source_anim.play("Punch_Combo")

func _toggle_arena_leather_preview()->void:
	_toggle_arena_outfit_preview("leather_armor")

func _toggle_arena_outfit_preview(item_id:String)->void:
	if not combat_arena_mode or not is_instance_valid(player):return
	arena_preview_item="" if arena_preview_item==item_id else item_id
	arena_leather_preview=arena_preview_item=="leather_armor"
	var visual:Node3D=player.get_node_or_null("CharacterVisual") as Node3D
	if visual!=null:
		var original:String=INVENTORY.new().equipped_id("Body")
		WEARABLE.apply_item(visual,original if arena_preview_item.is_empty() else arena_preview_item)
	_show_combat_notice("Outfit preview: "+(arena_preview_item if not arena_preview_item.is_empty() else "disabled")+" (visual only, no stats)")

func _grant_arena_outfits()->void:
	if not combat_arena_mode or not is_instance_valid(player):return
	var inventory=INVENTORY.new()
	var given:int=0
	for item_id in ["leather_armor","chain_shirt","chain_mail","robe_of_wisdom"]:
		if inventory.count_of(item_id)==0 and inventory.add_item(item_id):given+=1
	_show_combat_notice("Outfit test items in inventory: %d added. Equip to activate stats." % given)

func _refresh_equipped_abilities(body_id:String)->void:
	if not bool(player_character.get("complete",false)):return
	if _original_player_scores.is_empty():
		_original_player_scores=player_character.get("scores",{}).duplicate(true)
	player_character["scores"]=EQUIPMENT_ABILITIES.adjusted_scores(_original_player_scores,body_id)
	# War Priest uses the same WIS modifier. Adjust the maximum without
	# refilling spent uses or permanently modifying hero.cfg.
	if CLASS_CASTING.is_caster(_hero_class) and not rest_state.is_empty():
		var old_max:int=int(rest_state.get("resources",{}).get(CLASS_CASTING.WAR_PRIEST,{}).get("max",0))
		CLASS_CASTING.register_resources(_hero_class,player_character.get("scores",{}),rest_state)
		var next_max:int=int(rest_state.get("resources",{}).get(CLASS_CASTING.WAR_PRIEST,{}).get("max",0))
		if next_max!=old_max:_persist_rest_state()

func _on_equipment_changed(slot: String, item_id: String) -> void:
	if not is_instance_valid(player):return
	if slot in ["Main Hand","Off Hand"]:offhand_followup_left=0.0
	if slot=="Main Hand" and class_effect_active("Light"):
		class_spell_effects.erase("Light")
		_sync_spell_light()
		_save_combat_status()
	if slot=="Body":
		if not ARMOR.data(item_id).is_empty():class_spell_effects.erase("Mage Armor")
		_refresh_equipped_abilities(item_id)
		_refresh_player_armor_speed()
	if slot in ["Body","Off Hand"]:_refresh_player_ac()
	if slot in ["Body","Off Hand"] and is_instance_valid(inventory_panel):
		inventory_panel.set_character_summary(_character_sheet_summary())
	if is_instance_valid(enemies):enemies.player_ac=_current_player_ac()
	var visual:=player.get_node_or_null("CharacterVisual") as Node3D
	if visual==null:return
	if _is_predefined_origin():
		# Both originals retain their own 28-bone rigs and source animations.
		# Never attach the unrelated legacy 66/82-bone weapon/armor rig.
		if slot=="Main Hand":player_weapon_item=item_id
		if _is_predefined_gnome() and slot=="Main Hand":
			if not GNOME_STAFF.attach(visual,item_id==GNOME_STAFF.ID):
				push_error("Original Gnome staff attachment failed")
		_update_active_attack_display()
		return
	if slot=="Body":
		WEARABLE.apply_item(visual,arena_preview_item if combat_arena_mode and not arena_preview_item.is_empty() else item_id)
	elif slot=="Main Hand":
		player_weapon_item=item_id
		_last_fitted_clip = ""
		_last_fitted_weapon = ""
		if not WEAPONS.attach_visual(visual,item_id,INVENTORY.new().equipped_variant("Main Hand"),"Auto",INVENTORY.new().equipped_enhancement("Main Hand")):
			push_error("Equipped weapon visual missing or incompatible")
		# Refresh the chosen attack icon after changing equipped weapons.
		_update_active_attack_display()
		# Preserve the AnimationTree source and immediately select the appropriate
		# original authored clip for the newly equipped weapon.
		var animator:=visual.get_node_or_null("SharedHumanoidAnimations") as AnimationPlayer
		var layer:=visual.get_node_or_null(LAYERED.NODE_NAME) as AnimationTree
		if is_instance_valid(animator) and is_instance_valid(layer):
			var selected_clip:=WEAPONS.idle_clip(item_id)
			if not animator.has_animation(selected_clip):selected_clip="Idle"
			LAYERED.locomote(layer,selected_clip)

var status: Label
var hud: Control
var menu_panel: PanelContainer
var _pc_pause:Control
var inventory_panel: Control
var loot_dialog:Node
var _loot_hud_previous_z:int=0
var _loot_hud_available := false
var terrain_layer: Node3D
var ground_cover_layer: Node3D
var terrain_blend_label: Label
var quest_goblin_kills := 0
var rng := RandomNumberGenerator.new()
# Building hundreds of imported scenes and collision shapes in _ready
# caused a long frame stall. Queue deterministic specifications first,
# then instantiate a few per frame with a bounded main-thread budget.
const SCENERY_FRAME_BUDGET_USEC := 2500
const SCENERY_MAX_PER_FRAME := 8
const SCENERY_CHUNK_METERS := 24.0
const TERRAIN_CHUNK_RADIUS := 4
var terrain_chunk_mesh:MultiMeshInstance3D
var terrain_render_center:=Vector2i(9999,9999)
const SCENERY_ACTIVE_RADIUS := 1
const SCENERY_UNLOAD_RADIUS := 2
const SCENERY_UPDATE_METERS := 4.0
const SCENERY_UPDATE_SECONDS := 0.22
var chunk_jobs:Dictionary = {}
var chunk_nodes:Dictionary = {}
var chunk_pending:Array[Dictionary] = []
var chunk_pending_ids:Dictionary = {}
var chunk_ready:Dictionary = {}
var chunk_keep:Dictionary = {}
var chunk_center:=Vector2i(9999,9999)
var chunk_update_left:=0.0
var chunk_last_pos:=Vector3.INF
var scenery_root:Node3D
# Preserve source assets and placements; on Android render only nearby forest.
const MOBILE_SCENERY_VISIBLE_M := 27.0
const MOBILE_SCENERY_REFRESH_M := 3.0
const MOBILE_SCENERY_REFRESH_SECONDS := 0.45
var mobile_scenery: Array[Node3D] = []
var phone_settings:Dictionary = {}
var mobile_scenery_limit_m := MOBILE_SCENERY_VISIBLE_M
var _mobile_scenery_last_pos := Vector3.INF
var _mobile_scenery_refresh_left := 0.0
var scenery_jobs: Array[Dictionary] = []
# On phones the remaining campfire landmark is loaded only when approached.
# They remain in scenery_jobs as authored placements, never downscaled.
var mobile_landmark_jobs:Array[Dictionary]=[]
var mobile_landmark_nodes:Dictionary={}
var scenery_next := 0
var scenery_scene_cache: Dictionary = {}
var scenery_placed := 0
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
	var m := MeshInstance3D.new()
	m.mesh = mesh
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	m.material_override = mat
	parent.add_child(m)
	m.position = pos
	return m
func lowest_mesh(node: Node3D, relative: Transform3D) -> float:
	var transform := relative * node.transform
	var low := INF
	if node is MeshInstance3D and node.mesh != null:
		var bounds: AABB = node.get_aabb()
		for i in range(8):
			low = minf(low,(transform * bounds.get_endpoint(i)).y)
	for child in node.get_children():
		if child is Node3D: low = minf(low,lowest_mesh(child,transform))
	return low
func ground_visual(model: Node3D):
	var low := lowest_mesh(model,Transform3D.IDENTITY)
	if is_finite(low): model.position.y -= low
func body(pos: Vector3, asset: String, color: Color, is_goblin := false) -> CharacterBody3D:
	var b := CharacterBody3D.new()
	add_child(b)
	b.position = pos
	var c := CollisionShape3D.new()
	var capsule := CapsuleShape3D.new()
	capsule.radius = 0.22 if is_goblin else 0.3
	var playable_goblin := not is_goblin and asset == WEARABLE.asset("female_goblin")
	capsule.height = 1.05 if is_goblin else 2.0 if playable_goblin else 1.7
	if not is_goblin:
		var proportions:=Vector3.ONE if testing_branch_room else APPEARANCE.body_scale(APPEARANCE.settings())
		capsule.radius *= maxf(proportions.x,proportions.z)
		capsule.height = maxf(capsule.height*proportions.y,capsule.radius*2.0)
	c.shape = capsule
	c.position.y = capsule.height * 0.5
	b.add_child(c)
	if ResourceLoader.exists(asset):
		var model = load(asset).instantiate()
		model.name = "CharacterVisual"
		b.add_child(model)
		if not is_goblin and not _is_predefined_origin():
			model.scale *= Vector3.ONE if testing_branch_room else APPEARANCE.body_scale(APPEARANCE.settings())
			if playable_goblin: model.scale *= 2.0 / 1.7
		ground_visual(model)
		if not is_goblin and _is_predefined_origin():
			# Only the user's actual original model, 28-bone rig and source clips.
			# No unrelated player skeleton or retargeted movement controller.
			origin_source_anim=model.find_child("AnimationPlayer",true,false) as AnimationPlayer
			shifter_source_anim=origin_source_anim if _is_shifter_monk() else null
			var own_rig=model.find_child("Skeleton3D",true,false) as Skeleton3D
			if own_rig==null or own_rig.get_bone_count()!=28 or origin_source_anim==null:
				push_error("STOP: Original predefined character 28-bone rig missing")
			else:
				for needed in ["Walking","Running",_original_predefined_attack()]:
					if not origin_source_anim.has_animation(needed):
						push_error("STOP: Predefined character source animation missing: "+needed)
			if _is_predefined_gnome():
				var reference:=GNOME_IDLE_REFERENCE.instantiate() as Node3D
				var mapping:Dictionary=SOURCE_IDLE_RETARGET.install(model,reference)
				reference.free()
				if not bool(mapping.get("ok",false)) or not origin_source_anim.has_animation("origin_retarget/Idle_03"):
					push_error("STOP: Original Gnome idle source retarget incompatible: "+str(mapping))
			elif _is_shifter_monk() and origin_source_anim.has_animation("Idle_03"):
				# Keep original idle track untouched, force a separate runtime loop.
				var source_idle:Animation=origin_source_anim.get_animation("Idle_03").duplicate(true)
				source_idle.loop_mode=Animation.LOOP_LINEAR
				var library:=AnimationLibrary.new()
				library.add_animation("Idle_03",source_idle)
				origin_source_anim.add_animation_library("runtime_idle",library)
			if _is_predefined_gnome() and not GNOME_STAFF.attach(model,player_weapon_item==GNOME_STAFF.ID):
				push_error("STOP: User-provided Gnome staff rig attachment incompatible")
		elif not is_goblin:
			APPEARANCE.apply(model,_testing_branch_appearance()) if testing_branch_room else APPEARANCE.apply(model)
			WEARABLE.apply_item(model,INVENTORY.new().equipped_id("Body"))
			var animator:AnimationPlayer=SHARED.attach(model,true,playable_goblin or MODELS[model_index] in ["human_adventurer","female_leather_trial"])
			if animator!=null:
				if not WEAPONS.attach_animations(model,animator):
					push_error("STOP: supplied weapon animation rig/track map rejected")
				var movement_clip:String=SHARED.gameplay_walk_clip(MODELS[model_index])
				var weapon_attack:String=WEAPONS.attack_clip(player_weapon_item)
				var attack_clip:String=weapon_attack if animator.has_animation(weapon_attack) else "Attack_MeleeOneHanded_01_Standard" if MODELS[model_index]=="female_goblin" else "Attack_MeleeTwoHanded_01_OverheadSmash"
				if LAYERED.attach(model,animator,movement_clip,attack_clip)==null:
					push_error("Compatible supplied character rig rejected for layered animation")
				if not WEAPONS.attach_visual(model,player_weapon_item,INVENTORY.new().equipped_variant("Main Hand"),"Auto",INVENTORY.new().equipped_enhancement("Main Hand")):
					push_error("Supplied equipped weapon visual could not attach")
			else:
				push_error("Missing compatible supplied character animation library")
	else:
		var mesh := CapsuleMesh.new()
		mesh.radius = 0.3
		mesh.height = 1.7
		mesh_at(b,mesh,Vector3(0,0.85,0),color)
	return b
func _build_arena_floor(ground:StaticBody3D)->void:
	var image:=Image.create(64,64,false,Image.FORMAT_RGB8)
	for y in 64:
		for x in 64:
			var n:int=(x*17+y*31+(x*y)%13)%17
			image.set_pixel(x,y,Color8(69+n,83+n,66+n))
	var material:=StandardMaterial3D.new()
	material.albedo_texture=ImageTexture.create_from_image(image)
	material.roughness=1.0
	material.texture_repeat=true
	var plane:=PlaneMesh.new()
	plane.size=Vector2(40,40)
	plane.material=material
	var floor_mesh:=MeshInstance3D.new()
	floor_mesh.name="ArenaGroundOnly"
	floor_mesh.mesh=plane
	floor_mesh.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	ground.add_child(floor_mesh)
	floor_mesh.position.y=0.503
	for side in [-1,1]:
		for axis in [0,1]:
			var barrier:=StaticBody3D.new()
			barrier.name="ArenaBoundary_%d_%d" % [axis,side]
			add_child(barrier)
			var collider:=CollisionShape3D.new()
			var wall:=BoxShape3D.new()
			wall.size=Vector3(0.8,3.0,39.5) if axis==0 else Vector3(39.5,3.0,0.8)
			collider.shape=wall
			barrier.add_child(collider)
			barrier.position=Vector3(side*19.8,1.25,0) if axis==0 else Vector3(0,1.25,side*19.8)

func _ready():
	INVENTORY.test_room_mode=testing_branch_room
	if testing_branch_room:INVENTORY.reset_test_room_items()
	_startup_note("world scene created")
	ForestLoading.play_world_music()
	PLATFORM.configure_window()
	pc_mode = PLATFORM.is_pc()
	if PHONE_QUALITY.is_phone():
		diagnostic_mode=DIAG_MODE.current()
		phone_settings=PHONE_QUALITY.values()
		mobile_scenery_limit_m=float(phone_settings.scenery_m)
		PHONE_QUALITY.apply_viewport(get_viewport())
		# Only real phones get a frame-rate cap; headless startup tests keep their pace.
		if OS.has_feature("android"):Engine.max_fps=int(phone_settings.target_fps)
	var preferences := get_node_or_null("/root/DesktopFullscreen")
	if preferences != null:
		camera_angle = preferences.camera_angle
		camera_ortho_size = preferences.camera_size
		pc_camera_distance = preferences.camera_distance
		camera_fov = preferences.camera_fov
		first_person = preferences.camera_first_person if pc_mode else false
	if testing_branch_room and pc_mode:
		# The small testing arena owns its camera framing; never overwrite
		# the player's forest camera settings or save these values globally.
		first_person=false
		pc_camera_distance=3.6
		camera_pitch=deg_to_rad(8.0)
		camera_yaw=0.0
	if ForestLoading.visible:
		ForestLoading.report(0.5, "Initializing character, lighting and world...")
	rng.seed = 812
	var ground := StaticBody3D.new()
	add_child(ground)
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(40,1,40) if combat_arena_mode else Vector3(609.6,1,609.6) if hub_mode else Vector3(220,1,220)
	shape.shape = box
	ground.add_child(shape)
	ground.position.y = -0.5
	# PREVIEW ARENA: no terrain shader, trees, vegetation, chunk queue or
	# imported scenery assets. Full original hero and enemy models remain.
	if combat_arena_mode:
		_build_arena_floor(ground)
		scenery_finished=true
	elif hub_mode:
		# Reuse the blacksmith structures, terrain tiles, fences, and NPC assets
		# without the prototype hub's own camera/player/controls/HUD.
		hub_scenery=preload("res://hub_v1.tscn").instantiate() as Node3D
		hub_scenery.set("scenery_only",true)
		hub_scenery.name="HubSceneryOnly"
		add_child(hub_scenery)
		scenery_finished=true
	else:
		terrain_layer = preload("res://terrain_layer.gd").new()
		add_child(terrain_layer)
		# A single tiny source plane rendered as a streamed MultiMesh. Only local
		# ground chunks have GPU geometry; the 220m collision plane stays cheap.
		var floor_tile:=PlaneMesh.new()
		floor_tile.size=Vector2(SCENERY_CHUNK_METERS,SCENERY_CHUNK_METERS)
		floor_tile.material=terrain_layer.material
		var ground_tiles:=MultiMesh.new()
		ground_tiles.transform_format=MultiMesh.TRANSFORM_3D
		ground_tiles.mesh=floor_tile
		ground_tiles.instance_count=(TERRAIN_CHUNK_RADIUS*2+1)*(TERRAIN_CHUNK_RADIUS*2+1)
		terrain_chunk_mesh=MultiMeshInstance3D.new()
		terrain_chunk_mesh.name="StreamedGroundTiles"
		terrain_chunk_mesh.multimesh=ground_tiles
		ground.add_child(terrain_chunk_mesh)
		# Legacy 40-variant, four-source ground-cover layer removed from runtime.
		# Generic six-biome shader and the existing 220m collision ground remain.
		scenery_root=Node3D.new()
		scenery_root.name="StreamedSceneryChunks"
		add_child(scenery_root)
		# No imported ground-cover geometry, textures, or per-variant batches.
		_startup_note("six seamless ground materials prepared")
		# Generate the same positions, scales, rotations and proportions as before
		# without creating/rendering/colliding 400+ objects in a single frame.
		for i in range(260):
			var p := Vector3(rng.randf_range(-95,95),0,rng.randf_range(-95,95))
			if p.length() < 8: continue
			var scale_factor := rng.randf_range(1.6,3.6)
			if rng.randf() < 0.08: scale_factor *= 1.7
			var path := "res://assets/pine.glb" if rng.randf() < 0.55 else "res://assets/broadleaf.glb"
			scenery_jobs.append({"kind":"tree","position":p,"scale":scale_factor,
				"path":path,"rotation":rng.randf_range(0,TAU)})
		for i in range(160):
			var p := Vector3(rng.randf_range(-95,95),0,rng.randf_range(-95,95))
			if p.length() < 3: continue
			scenery_jobs.append({"kind":"rock","position":p,
				"scale":rng.randf_range(0.5,2.0),"rotation":rng.randf_range(0,TAU)})
		# Preserve all original deterministic world positions but instantiate
		# only local chunk instances, even on desktop.
		scenery_jobs.insert(0, {"kind":"campfire","position":Vector3(19,0,11.4)})
		_light_sources.append({"position":Vector3(19,1,11.4),"bright_ft":10.0,"dim_ft":10.0})
		if not pc_mode and DIAG_MODE.skip_scenery(diagnostic_mode):
			scenery_jobs.clear()
		for job in scenery_jobs:
			if not pc_mode and str(job.kind) in ["campfire"]:
				# Keep the remaining campfire source out of the phone's startup
				# model and texture allocations until the player approaches.
				mobile_landmark_jobs.append(job)
				continue
			var chunk:Vector2i=_scenery_chunk_at(job.position)
			if not chunk_jobs.has(chunk):chunk_jobs[chunk]=[]
			(chunk_jobs[chunk] as Array).append(job)
		# Legacy diagnostics retain the complete authored placement list.
		# Startup no longer waits for distant chunks to be built.
		_refresh_streamed_scenery(Vector3.ZERO,true)
	var profile := ConfigFile.new()
	if not testing_branch_room:profile.load("user://hero.cfg")
	player_racial_profile=RACIAL_RULES.profile("Human","") if testing_branch_room else RACIAL_RULES.profile(str(profile.get_value("hero","race","")),str(profile.get_value("hero","subrace","")))
	player_character={
		"race":"Human","subrace":"","scores":{"STR":10,"DEX":12,"CON":14,"INT":10,"WIS":16,"CHA":10},
		"class":"Cleric","level":1,"complete":true,"cantrips":["Sacred Flame"],
		"prepared_spells":[],"spellbook":[],"starting_equipment":{},
		"background":"Acolyte","class_skills":["Medicine","Persuasion"],
		"choices":{},"rolled":[],"assigned":[],"generation":"local-testing-branch"
	} if testing_branch_room else CHAR_PROFILE.read(profile)
	_original_player_scores=player_character.get("scores",{}).duplicate(true)
	_hero_class="Cleric" if testing_branch_room else str(profile.get_value("hero","class","Fighter"))
	if testing_branch_room:_spell_hotbar[0]="Sacred Flame"
	action_preferences=ACTION_PREFERENCES.new("testing_branch_cleric" if testing_branch_room else _combat_owner_key())
	if testing_branch_room and action_preferences.bindings.is_empty():
		action_preferences.assign(1,"Weapon Attack")
		action_preferences.assign(2,"Sacred Flame")
	var starting_action:String="Weapon Attack" if testing_branch_room else "Weapon Attack" if INVENTORY.new().equipped_id("Main Hand")!="" else "Unarmed Strike"
	active_combat_action=str(action_preferences.active)
	if active_combat_action=="":active_combat_action=starting_action
	if not combat_arena_mode:world_clock.load_state(_combat_owner_key())
	rest_state=REST.new_state(_hero_class,1) if combat_arena_mode else REST.load_state(_combat_owner_key(),_hero_class,1,REST.SAVE_PATH,world_clock.elapsed)
	_load_combat_status()
	if _is_shifter_monk():
		REST.register_resource(rest_state,SHIFTER_MONK.SHIFT_RESOURCE,1,"short")
		if shifter_shift.is_empty():shifter_shift=SHIFTER_MONK.new_shift_state()
		shifter_shift["uses"]=int(rest_state.get("resources",{}).get(SHIFTER_MONK.SHIFT_RESOURCE,{}).get("remaining",1))
	if testing_branch_room:CLASS_CASTING.register_resources(_hero_class,player_character.get("scores",{}),rest_state)
	if _is_player_fighter():REST.register_resource(rest_state,SECOND_WIND_RESOURCE,1,"short")
	# Register spell resources only AFTER current Body gear has applied its
	# equipment-derived scores. Otherwise an already-equipped Wisdom robe can
	# lose a saved War Priest use to a brief lower-base-stat clamp on load.
	if bool(player_character.get("complete",false)):
		# Existing class placeholder defaults to Fighter; honor a previously saved class.
		player_max_hp=CHAR_PROFILE.level_one_max_hp(player_character,_hero_class)
		player_hp=player_max_hp
		if not testing_branch_room:
			var saved_gear=INVENTORY.new()
			var old_strength:int=int(saved_gear.strength)
			var start_gear:Dictionary=player_character.get("starting_equipment",{})
			if not start_gear.is_empty() or _is_predefined_origin():
				saved_gear.initialize_character(start_gear,str(profile.get_value("hero","generation","")),_hero_class,
					str(player_character.get("background","Soldier")),CHAR_PROFILE.score(player_character,"STR"))
			saved_gear.strength=CHAR_PROFILE.score(player_character,"STR")
			if saved_gear.strength!=old_strength:saved_gear._save()
			if _is_predefined_gnome():_provision_gnome_staff()
			_refresh_equipped_abilities(saved_gear.equipped_id("Body"))
	if not testing_branch_room:
		_refresh_player_armor_speed()
		_refresh_player_ac()
	else:
		player_cached_ac=11
	if _is_shifter_monk():
		player_max_hp=CHAR_PROFILE.level_one_max_hp(player_character,_hero_class)
		_refresh_player_armor_speed()
		_refresh_player_ac()
	if _saved_player_hp>=0:player_hp=mini(_saved_player_hp,player_max_hp)
	player_hp=mini(player_hp,_effective_player_max_hp())
	if CONDITIONS.exhaustion_level(player_conditions)>=6:player_hp=0
	model_index = 0 if testing_branch_room else clampi(int(profile.get_value("hero","model",0)),0,MODELS.size()-1)
	player_weapon_item=INVENTORY.new().equipped_id("Main Hand")
	var hero_asset := _player_asset()
	if not ResourceLoader.exists(hero_asset): push_error("Human model is missing")
	player = body(Vector3.ZERO,hero_asset,Color.BEIGE)
	_startup_note("player model initialized")
	var quest_save:=ConfigFile.new()
	if not combat_arena_mode and quest_save.load("user://quest_progress.cfg")==OK:
		quest_goblin_kills=clampi(int(quest_save.get_value("goblins","defeated",0)),0,10)
	enemies = preload("res://enemy_spawner.gd").new()
	enemies.arena_mode=combat_arena_mode
	enemies.single_enemy_test=testing_branch_room
	add_child(enemies)
	enemies.cleared_goblins=quest_goblin_kills
	if PHONE_QUALITY.is_phone():enemies.configure_phone_quality(phone_settings)
	if hub_mode:
		# No forest mob spawning in the safe hub; retain object for all existing
		# combat/HUD/targeting APIs, and do not rewrite those systems.
		enemies.set_process(false)
		enemies.set_physics_process(false)
	elif pc_mode:enemies.setup(player)
	elif DIAG_MODE.skip_enemies(diagnostic_mode):
		enemies.set_physics_process(false)
	# Mobile enemy source scenes begin loading after the scenery/terrain gate;
	# otherwise 3 heavy model imports compete with startup GPU allocations.
	enemies.on_player_hit = _on_enemy_attack
	enemies.on_player_condition=apply_player_condition
	enemies.on_player_grapple=_on_enemy_grappled
	enemies.on_player_grapple_ended=_on_enemy_grapple_ended
	enemies.on_player_opportunity=_player_reaction_attack
	enemies.player_athletics_bonus=_player_skill_bonus("Athletics")
	enemies.player_acrobatics_bonus=_player_skill_bonus("Acrobatics")
	enemies.player_size=_player_size()
	enemies.player_ac=_current_player_ac()
	enemies.player_resistances=CORE.resistances(str(player_character.get("race","")),str(player_character.get("subrace","")))
	enemies.world_lighting=self
	enemies.on_kill=func(count: int):
		if combat_arena_mode:return
		quest_goblin_kills=mini(count,10)
		var quest_writer:=ConfigFile.new()
		quest_writer.set_value("goblins","defeated",quest_goblin_kills)
		quest_writer.save("user://quest_progress.cfg")
		if is_instance_valid(inventory_panel):
			inventory_panel.set_goblin_kills(count)
	var sun := DirectionalLight3D.new()
	_sun=sun
	add_child(sun)
	sun.rotation_degrees = Vector3(-55,-35,0)
	# Compatibility renderer shadow maps are expensive on midrange Android GPUs.
	sun.shadow_enabled = pc_mode and not combat_arena_mode
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color("#a5b8c2")
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color.WHITE
	env.environment.ambient_light_energy = 0.7
	_world_environment=env
	add_child(env)
	_update_world_clock_label()
	camera = Camera3D.new()
	add_child(camera)
	camera.current = true
	camera.projection = Camera3D.PROJECTION_PERSPECTIVE if pc_mode else Camera3D.PROJECTION_ORTHOGONAL
	camera.fov = camera_fov
	camera.size = camera_ortho_size
	camera.rotation = Vector3(-deg_to_rad(camera_angle), yaw, 0)
	# A distant far plane forces the phone to draw the entire forest.
	camera.far = float(phone_settings.get("camera_far",42.0)) if not pc_mode else 300 * FOOT
	if first_person: set_first_person(true)
	var ui := CanvasLayer.new()
	add_child(ui)
	hud = preload("res://hud.gd").new()
	hud.pc_mode = pc_mode
	hud.testing_branch_room=testing_branch_room
	hud.set_primary_action(active_combat_action,player_weapon_item if active_combat_action=="Weapon Attack" else "")
	ui.add_child(hud)
	damage_feedback=DAMAGE_FEEDBACK.new()
	ui.add_child(damage_feedback)
	damage_feedback.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	hud.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	shifter_status_icon=Label.new()
	shifter_status_icon.name="ShiftingStatusIcon"
	shifter_status_icon.position=Vector2(20,125)
	shifter_status_icon.add_theme_font_size_override("font_size",18)
	shifter_status_icon.add_theme_color_override("font_color",Color("#e6bb77"))
	ui.add_child(shifter_status_icon)
	_update_shifter_status()
	hud.movement.connect(func(value): stick = value)
	hud.command.connect(hud_action)
	hud.gameplay_speed=world_clock.speed
	_condition_icons=HBoxContainer.new()
	_condition_icons.name="ConditionStatusIcons"
	_condition_icons.visible=not pc_mode
	_condition_icons.position=Vector2(24,70)
	ui.add_child(_condition_icons)
	_world_time_label=Label.new()
	_world_time_label.name="WorldTime"
	_world_time_label.visible=not pc_mode
	_world_time_label.position=Vector2(30,80)
	_world_time_label.add_theme_font_size_override("font_size",17)
	ui.add_child(_world_time_label)
	_sunlight_indicator=Label.new()
	_sunlight_indicator.name="SunlightSensitivity"
	_sunlight_indicator.position=Vector2(30,101)
	_sunlight_indicator.add_theme_font_size_override("font_size",15)
	_sunlight_indicator.text="SUNLIGHT SENSITIVITY"
	_sunlight_indicator.visible=false
	ui.add_child(_sunlight_indicator)
	_update_world_clock_label()
	_abilities_popup=PopupPanel.new()
	_abilities_popup.name="GeneralCombatAbilities"
	ui.add_child(_abilities_popup)
	var abilities_scroll:=ScrollContainer.new()
	abilities_scroll.custom_minimum_size=Vector2(330,405)
	_abilities_popup.add_child(abilities_scroll)
	_abilities_list=VBoxContainer.new()
	_abilities_list.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	abilities_scroll.add_child(_abilities_list)
	_refresh_condition_icons()
	var marker := Label3D.new()
	marker.name = "TargetLockMarker"
	marker.text = "LOCKED"
	marker.font_size = 52
	marker.pixel_size = 0.004
	marker.outline_size = 8
	marker.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	marker.no_depth_test = true
	marker.modulate = Color("#ffe17e")
	marker.visible = false
	add_child(marker)
	target_marker = marker
	_update_combat_hud()
	# Retain the complete legacy/Android menu and its existing controls;
	# desktop users see only the approved PC pause overlay.
	menu_panel = PanelContainer.new()
	menu_panel.position = Vector2(48,110) if pc_mode else Vector2(170,120)
	menu_panel.custom_minimum_size = Vector2(380,0)
	ui.add_child(menu_panel)
	var menu := VBoxContainer.new()
	menu_panel.add_child(menu)
	var releases: VBoxContainer = preload("res://pc_release_updates.gd").new() if pc_mode else preload("res://release_updates.gd").new()
	menu.add_child(releases)
	angle_button = Button.new()
	angle_button.text = "Mouse: Look Around" if pc_mode else "Camera: 60┬░"
	angle_button.disabled = pc_mode
	menu.add_child(angle_button)
	angle_button.pressed.connect(toggle_angle)
	var time_row:=HBoxContainer.new()
	menu.add_child(time_row)
	var rest_button:=Button.new()
	rest_button.text="Rest"
	rest_button.name="OpenRest"
	rest_button.pressed.connect(_open_rest_menu)
	menu.add_child(rest_button)
	var wait_row:=HBoxContainer.new()
	menu.add_child(wait_row)
	var wait_time:=OptionButton.new()
	wait_time.name="WaitDuration"
	for pair in [[60,"Wait 1 minute"],[600,"Wait 10 minutes"],[3600,"Wait 1 hour"]]:
		wait_time.add_item(str(pair[1]),int(pair[0]))
	wait_row.add_child(wait_time)
	var wait_button:=Button.new()
	wait_button.name="WaitButton"
	wait_button.text="Wait"
	wait_button.pressed.connect(func():
		if is_instance_valid(enemies) and not enemies.nearest_target(player.global_position,12.0)==null:
			_show_combat_notice("Cannot wait with nearby enemies")
			return
		advance_wait(float(wait_time.get_selected_id()))
		_show_combat_notice(world_clock.formatted()))
	wait_row.add_child(wait_button)
	var time_heading:=Label.new()
	time_heading.text="Gameplay Speed"
	time_row.add_child(time_heading)
	_speed_selector=OptionButton.new()
	_speed_selector.name="GameplaySpeed"
	for rate in [1,2,3]:_speed_selector.add_item("%dx" % rate,rate)
	_speed_selector.select(world_clock.speed-1)
	_speed_selector.item_selected.connect(func(index:int):
		_apply_gameplay_speed(_speed_selector.get_item_id(index))
		_update_world_clock_label())
	time_row.add_child(_speed_selector)
	if not combat_arena_mode and not hub_mode:
		# Live, saved edge-only terrain blending: 0-30 inches per neighboring edge.
		var blending_row := HBoxContainer.new()
		menu.add_child(blending_row)
		terrain_blend_label = Label.new()
		terrain_blend_label.text = "Terrain edges: %d in" % roundi(terrain_layer.blend_inches)
		terrain_blend_label.custom_minimum_size.x = 170
		blending_row.add_child(terrain_blend_label)
		var blending_slider := HSlider.new()
		blending_slider.name = "TerrainBlendSlider"
		blending_slider.min_value = 0.0
		blending_slider.max_value = 30.0
		blending_slider.step = 1.0
		blending_slider.custom_minimum_size.x = 175
		blending_slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		blending_slider.value = terrain_layer.blend_inches
		blending_slider.value_changed.connect(func(value: float):
			terrain_layer.set_blend_inches(value)
			terrain_blend_label.text = "Terrain edges: %d in" % roundi(value))
		blending_row.add_child(blending_slider)
	for title in ["Run","Turn","Main Menu","Close"]:
		var button := Button.new()
		button.text = title
		menu.add_child(button)
		button.pressed.connect(func():
			if title == "Close": hud_action("Menu")
			elif title == "Main Menu": _leave_world()
			else: action(title))
	if combat_arena_mode and not testing_branch_room:
		var preview_btn:=Button.new()
		preview_btn.name="ArenaLeatherPreview"
		preview_btn.text="Leather Preview (visual only)"
		preview_btn.tooltip_text="Show placeholder leather geometry without changing AC or inventory"
		preview_btn.pressed.connect(_toggle_arena_leather_preview)
		menu.add_child(preview_btn)
		for outfit in [
			{"id":"chain_shirt","label":"Preview: Chain Shirt (medium)"},
			{"id":"chain_mail","label":"Preview: Chain Mail (heavy)"},
			{"id":"robe_of_wisdom","label":"Preview: Robe of Wisdom"}]:
			var visual_preview:=Button.new()
			visual_preview.name="ArenaPreview_"+str(outfit["id"])
			visual_preview.text=str(outfit["label"])
			visual_preview.tooltip_text="Visual fitting only; spellcasting and AC are unchanged until actually equipped"
			visual_preview.pressed.connect(_toggle_arena_outfit_preview.bind(str(outfit["id"])))
			menu.add_child(visual_preview)
		var grant:=Button.new()
		grant.name="ArenaGrantOutfits"
		grant.text="Add armor and robe samples to inventory"
		grant.tooltip_text="Adds one missing Leather, Chain Shirt, Chain Mail and Robe of Wisdom. Equipping affects real inventory and combat stats."
		grant.pressed.connect(_grant_arena_outfits)
		menu.add_child(grant)
	if testing_branch_room:
		var retry:=Button.new()
		retry.name="RestartTestingFight"
		retry.text="Restart Fight (full HP and mana)"
		retry.tooltip_text="Restart the isolated arena, restore the cleric and spawn one new enemy. Your normal save is not changed."
		retry.pressed.connect(func():
			get_tree().paused=false
			Input.mouse_mode=Input.MOUSE_MODE_VISIBLE
			get_tree().reload_current_scene())
		menu.add_child(retry)
	menu_panel.hide()
	if pc_mode:
		_pc_pause=preload("res://pc_pause_menu.gd").new()
		_pc_pause.set("current_speed",world_clock.speed)
		ui.add_child(_pc_pause)
		_pc_pause.resume_requested.connect(func():_set_pause_visible(false))
		_pc_pause.speed_requested.connect(func(rate:int):_apply_gameplay_speed(rate))
		_pc_pause.settings_requested.connect(func():_pc_pause.open_settings())
		_pc_pause.advanced_requested.connect(_open_pc_advanced_options)
		_pc_pause.main_menu_requested.connect(_leave_world)
		# Hub is now the real world controller with scenery-only hub geometry.
		_pc_pause.set("hub_enabled",false)
	_build_rest_menu(ui)
	_sync_pc_mouse_mode()
	_startup_note("scenery placing")
func _place_scenery(job: Dictionary,owner:Node3D=null) -> Node3D:
	if owner==null:owner=scenery_root
	var created: Node3D = null
	if str(job.kind) == "campfire":
		var campfire:=preload("res://campfire_site.gd").new() as StaticBody3D
		campfire.position=job.position
		owner.add_child(campfire)
		if campfire_extinguished:campfire.extinguish()
		created = campfire
	elif str(job.kind) == "tree":
		var tree := StaticBody3D.new()
		owner.add_child(tree)
		tree.position = job.position
		var path: String = job.path
		if not scenery_scene_cache.has(path):
			scenery_scene_cache[path] = ForestLoading.get_scenery(path)
		var model := (scenery_scene_cache[path] as PackedScene).instantiate() as Node3D
		tree.add_child(model)
		var scale_factor: float = job.scale
		model.scale = Vector3.ONE * scale_factor
		model.rotation.y = job.rotation
		var col := CollisionShape3D.new()
		var cylinder := CylinderShape3D.new()
		cylinder.radius = 0.095 * scale_factor
		cylinder.height = 1.1 * scale_factor
		col.shape = cylinder
		col.position.y = cylinder.height / 2.0
		tree.add_child(col)
		created = tree
	else:
		if not scenery_scene_cache.has("rock"):
			scenery_scene_cache["rock"] = ForestLoading.get_scenery("res://assets/boulder.glb")
		var rock := (scenery_scene_cache["rock"] as PackedScene).instantiate() as Node3D
		owner.add_child(rock)
		rock.position = job.position
		rock.scale = Vector3.ONE * float(job.scale)
		rock.rotation.y = job.rotation
		created = rock
	if created!=null:
		mobile_scenery.append(created)
		# Retain the already-existing phone graphics-preset draw distance.
		# Actual off-chunk geometry/collision is still freed on BOTH platforms.
		if not pc_mode and is_instance_valid(player):
			var offset:=Vector2(created.global_position.x-player.global_position.x,created.global_position.z-player.global_position.z)
			created.visible=offset.length_squared()<=mobile_scenery_limit_m*mobile_scenery_limit_m
	return created

func _sync_mobile_landmarks()->void:
	if pc_mode or not is_instance_valid(player):return
	# Stream the remaining campfire landmark only when approached,
	# without allocating its model or materials at world startup.
	for job in mobile_landmark_jobs:
		var id:String=str(job.kind)
		var pos:Vector3=job.position
		var radius:float=minf(mobile_scenery_limit_m,10.0)
		var displacement:=Vector2(pos.x-player.global_position.x,pos.z-player.global_position.z)
		var distance:float=displacement.length()
		var existing:Node3D=mobile_landmark_nodes.get(id) as Node3D
		if distance<=radius and not is_instance_valid(existing):
			BOOT_DIAGNOSTICS.note_event("approaching "+id+": streaming original source")
			var spawned:=_place_scenery(job,scenery_root)
			if spawned!=null:
				mobile_landmark_nodes[id]=spawned
				BOOT_DIAGNOSTICS.note_event(id+" imported and ready")
			return
		if distance>=radius+12.0 and is_instance_valid(existing):
			mobile_scenery.erase(existing)
			scenery_root.remove_child(existing)
			existing.queue_free()
			mobile_landmark_nodes.erase(id)
			BOOT_DIAGNOSTICS.note_event(id+" unloaded when distant")

static func _scenery_chunk_at(pos:Vector3)->Vector2i:
	return Vector2i(floori(pos.x/SCENERY_CHUNK_METERS),floori(pos.z/SCENERY_CHUNK_METERS))

func _refresh_streamed_scenery(pos:Vector3,force:bool=false)->void:
	var center:Vector2i=_scenery_chunk_at(pos)
	if not force and center==chunk_center:return
	chunk_center=center
	chunk_keep.clear()
	# Phone Performance previously allocated all nine 24m scenery chunks
	# while merely hiding far meshes. Keep only the current chunk active and
	# a one-chunk eviction buffer, so hidden 3D assets do not occupy memory.
	var keep_radius:int=SCENERY_UNLOAD_RADIUS if pc_mode else 1
	var active_radius:int=SCENERY_ACTIVE_RADIUS if pc_mode else 0
	for dz in range(-keep_radius,keep_radius+1):
		for dx in range(-keep_radius,keep_radius+1):
			chunk_keep[center+Vector2i(dx,dz)]=true
	# Remove collision, meshes and their runtime instances, not merely hide them.
	for key in chunk_nodes.keys():
		if not chunk_keep.has(key):
			var node:Node3D=chunk_nodes[key]
			if is_instance_valid(node):
				for obj in node.get_children():mobile_scenery.erase(obj)
				scenery_root.remove_child(node)
				node.queue_free()
			chunk_nodes.erase(key)
			chunk_ready.erase(key)
	for key in chunk_pending_ids.keys():
		if not chunk_keep.has(key):chunk_pending_ids.erase(key)
	for dz in range(-active_radius,active_radius+1):
		for dx in range(-active_radius,active_radius+1):
			var key:=center+Vector2i(dx,dz)
			if not chunk_jobs.has(key) or chunk_pending_ids.has(key):continue
			if chunk_nodes.has(key) and int(chunk_ready.get(key,0))>=(chunk_jobs[key] as Array).size():continue
			var distance:=absi(dx)+absi(dz)
			chunk_pending.append({"chunk":key,"distance":distance})
			chunk_pending_ids[key]=true
	chunk_pending.sort_custom(func(a:Dictionary,b:Dictionary)->bool:
		return int(a.distance)<int(b.distance))
	_update_terrain_tiles(center)

func _update_terrain_tiles(center:Vector2i)->void:
	if center==terrain_render_center or not is_instance_valid(terrain_chunk_mesh):return
	terrain_render_center=center
	var tiles:Array[Transform3D]=[]
	for dz in range(-TERRAIN_CHUNK_RADIUS,TERRAIN_CHUNK_RADIUS+1):
		for dx in range(-TERRAIN_CHUNK_RADIUS,TERRAIN_CHUNK_RADIUS+1):
			var chunk:Vector2i=center+Vector2i(dx,dz)
			var left:float=maxf(-110.0,float(chunk.x)*SCENERY_CHUNK_METERS)
			var right:float=minf(110.0,float(chunk.x+1)*SCENERY_CHUNK_METERS)
			var near:float=maxf(-110.0,float(chunk.y)*SCENERY_CHUNK_METERS)
			var far:float=minf(110.0,float(chunk.y+1)*SCENERY_CHUNK_METERS)
			if right<=left or far<=near:continue
			var midpoint:=Vector3((left+right)*0.5,0.5,(near+far)*0.5)
			var geometry:=Basis.IDENTITY.scaled(Vector3((right-left)/SCENERY_CHUNK_METERS,1.0,(far-near)/SCENERY_CHUNK_METERS))
			tiles.append(Transform3D(geometry,midpoint))
	# Change only the small visible transform list; existing full-quality
	# biome-map shader, textures and 220m physics boundaries remain intact.
	var source:Mesh=terrain_chunk_mesh.multimesh.mesh
	var multi:=MultiMesh.new()
	multi.transform_format=MultiMesh.TRANSFORM_3D
	multi.mesh=source
	multi.instance_count=tiles.size()
	for i in tiles.size():multi.set_instance_transform(i,tiles[i])
	terrain_chunk_mesh.multimesh=multi

func _process_chunk_queue()->void:
	var deadline:int=Time.get_ticks_usec()+(SCENERY_FRAME_BUDGET_USEC if pc_mode else 1500)
	var spawned:=0
	var max_per_frame:int=SCENERY_MAX_PER_FRAME if pc_mode else 2
	while chunk_pending.size()>0 and spawned<max_per_frame:
		if Time.get_ticks_usec()>=deadline:break
		var request:Dictionary=chunk_pending.pop_front()
		var key:Vector2i=request.chunk
		if not chunk_pending_ids.has(key):continue
		if not chunk_keep.has(key):
			chunk_pending_ids.erase(key)
			continue
		if not chunk_nodes.has(key):
			var container:=Node3D.new()
			container.name="Chunk_%d_%d"%[key.x,key.y]
			scenery_root.add_child(container)
			chunk_nodes[key]=container
			chunk_ready[key]=0
		var job_index:int=int(chunk_ready[key])
		var jobs:Array=chunk_jobs.get(key,[])
		if job_index<jobs.size():
			_place_scenery(jobs[job_index],chunk_nodes[key])
			scenery_placed+=1
			job_index+=1
			chunk_ready[key]=job_index
			spawned+=1
		if job_index<jobs.size():
			chunk_pending.append({"chunk":key,"distance":int(request.distance)})
		else:
			chunk_pending_ids.erase(key)

func _refresh_mobile_scenery(dt:float)->void:
	if combat_arena_mode or hub_mode:return
	# Despite the legacy name, identical scene streaming is used on PC/Android.
	if not is_instance_valid(player):return
	chunk_update_left-=dt
	if chunk_update_left>0.0:return
	chunk_update_left=SCENERY_UPDATE_SECONDS
	_sync_mobile_landmarks()
	if chunk_last_pos!=Vector3.INF and player.global_position.distance_squared_to(chunk_last_pos)<SCENERY_UPDATE_METERS*SCENERY_UPDATE_METERS and _scenery_chunk_at(player.global_position)==chunk_center:return
	chunk_last_pos=player.global_position
	_refresh_streamed_scenery(player.global_position)
	if not pc_mode:
		var limit_sq:float=mobile_scenery_limit_m*mobile_scenery_limit_m
		for object in mobile_scenery:
			if not is_instance_valid(object):continue
			var offset:=Vector2(object.global_position.x-player.global_position.x,object.global_position.z-player.global_position.z)
			object.visible=offset.length_squared()<=limit_sq
	_process_chunk_queue()

func _process(_delta: float) -> void:
	if combat_arena_mode:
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
		if not pc_mode and not hub_mode and is_instance_valid(enemies) and not is_instance_valid(enemies.player):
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
	if not pc_mode: return
	var ui_open := pending_ground_spell!="" or ForestLoading.visible or is_instance_valid(inventory_panel) or is_instance_valid(loot_dialog) or (is_instance_valid(_pc_pause) and _pc_pause.visible) or (is_instance_valid(menu_panel) and menu_panel.visible) or (is_instance_valid(_rest_popup) and _rest_popup.visible)
	mouse_looking = not ui_open
	if DisplayServer.get_name() != "headless":
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE if ui_open else Input.MOUSE_MODE_CAPTURED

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
	get_tree().paused = false
	if is_instance_valid(inventory_panel):
		inventory_panel.queue_free()
		inventory_panel = null
	if is_instance_valid(hud):
		hud.visible = true
		hud.set_process_input(true)
		# The inventory releases shared item-preview viewports on close.
		# Rebuild the HUD weapon preview from its original source GLB.
		hud.set_primary_action("","")
		_update_active_attack_display()
	_sync_pc_mouse_mode()

# Combat arena is intentionally disposable. Never replace the character's
# forest HP, spell/rest usage or running clock in the shared user:// saves.
func _persist_rest_state()->void:
	if not combat_arena_mode:REST.save_state(_combat_owner_key(),rest_state)

func _persist_world_clock()->void:
	if not combat_arena_mode:world_clock.save_state(_combat_owner_key())

func _combat_owner_key()->String:
	var legacy_key:String=str(player_character.get("race",""))+"|"+str(player_character.get("subrace",""))+"|"+str(player_character.get("rolled",[]))+"|"+str(player_character.get("assigned",[]))
	var generation:String=str(player_character.get("generation",""))
	var key:String=legacy_key if generation.is_empty() else "generation:"+generation
	return "arena:"+key if combat_arena_mode else key

func _load_combat_status() -> void:
	if combat_arena_mode:return
	var cfg:=ConfigFile.new()
	if cfg.load("user://combat_status.cfg")!=OK:
		return
	if str(cfg.get_value("combat","owner_key",""))!=_combat_owner_key():
		return
	var saved_class:String=str(cfg.get_value("combat","class",_hero_class))
	_saved_player_hp=int(cfg.get_value("combat","hp",-1)) if saved_class==_hero_class else -1
	var stored:Variant=cfg.get_value("combat","conditions",[])
	if stored is Array:
		player_conditions=CONDITIONS.advance(stored,0.0)
	var timers:Variant=cfg.get_value("combat","actions",{})
	if timers is Dictionary:
		for field in player_actions:
			player_actions[field]=maxf(0.0,float(timers.get(field,0.0)))
	player_hidden=bool(cfg.get_value("combat","hidden",false))
	player_stealth_total=int(cfg.get_value("combat","stealth_total",-1))
	campfire_extinguished=bool(cfg.get_value("combat","campfire_extinguished",false))
	var same_class:=saved_class==_hero_class
	var effects:Variant=cfg.get_value("combat","class_spell_effects",{}) if same_class else {}
	if effects is Dictionary:class_spell_effects=effects.duplicate(true)
	if _is_shifter_monk():
		var shift_saved:Variant=cfg.get_value("combat","shifter_shift",{})
		if shift_saved is Dictionary:
			shifter_shift=shift_saved.duplicate(true)
			if not bool(shifter_shift.get("active",false)):shifter_shift["temp_hp"]=0
			shifter_shift["uses"]=mini(int(shifter_shift.get("uses",0)),int(rest_state.get("resources",{}).get(SHIFTER_MONK.SHIFT_RESOURCE,{}).get("remaining",1))) if not rest_state.is_empty() else int(shifter_shift.get("uses",0))
			player_temp_hp=maxi(0,int(shifter_shift.get("temp_hp",0)))
	if class_effect_active("False Life"):player_temp_hp=maxi(0,int(cfg.get_value("combat","temp_hp",0)))
	last_action_spell_level=int(cfg.get_value("combat","last_action_spell_level",-1)) if same_class else -1
	last_bonus_was_spell=bool(cfg.get_value("combat","last_bonus_was_spell",false)) and same_class
	if same_class:
		auto_shield_armed = bool(cfg.get_value("combat", "auto_shield_armed", false))
		_auto_opportunity_armed = bool(cfg.get_value("combat", "auto_opportunity_armed", true))
		var order: Variant = cfg.get_value("combat", "reaction_priority", [])
		if order is Array and order.size() == 2 and "Shield" in order and "Opportunity Attack" in order:
			_reaction_priority.assign(order)
		_spell_slot_mode = clampi(int(cfg.get_value("combat", "spell_slot_mode", 0)), 0, CLASS_CASTING.SLOT_SELECTION.size() - 1)
		var spells: Variant = cfg.get_value("combat", "spell_hotbar", [])
		if spells is Array:
			for i in mini(SPELL_HOTBAR_SIZE, spells.size()): _spell_hotbar[i] = str(spells[i])
		var shortcuts: Variant = cfg.get_value("combat", "spell_hotbar_keys", [])
		if shortcuts is Array and shortcuts.size() == SPELL_HOTBAR_SIZE:
			var unique := {}
			for value in shortcuts:
				if value is int and value >= KEY_1 and value <= KEY_9: unique[value] = true
			if unique.size() == SPELL_HOTBAR_SIZE: _spell_hotbar_keys.assign(shortcuts)
	var restored_areas: Variant = cfg.get_value("combat", "grease_zones", []) if same_class else []
	if restored_areas is Array:
		for zone in restored_areas:
			if not zone is Dictionary: continue
			var point: Variant = zone.get("point")
			var remaining := float(zone.get("remaining", 0.0))
			var dc := int(zone.get("dc", 0))
			if point is Vector3 and point.is_finite() and remaining > 0.0 and remaining <= 60.0 and dc > 0:
				grease_zones.append({"point": point, "remaining": remaining, "dc": dc, "checks": {}})
	var casting:Variant=cfg.get_value("combat","concentration",{}) if same_class else {}
	if casting is Dictionary:
		player_concentration=casting.duplicate(true)
		var restored_spell := str(player_concentration.get("spell", ""))
		if restored_spell in ["True Strike","Bane","Witch Bolt","Detect Magic ritual"] or restored_spell.begins_with("Casting "):
			player_concentration.clear()

func _save_combat_status() -> void:
	if combat_arena_mode:return
	var cfg:=ConfigFile.new()
	cfg.set_value("combat","owner_key",_combat_owner_key())
	cfg.set_value("combat","conditions",player_conditions)
	cfg.set_value("combat", "spell_hotbar", _spell_hotbar)
	cfg.set_value("combat", "spell_hotbar_keys", _spell_hotbar_keys)
	cfg.set_value("combat", "spell_slot_mode", _spell_slot_mode)
	cfg.set_value("combat", "auto_shield_armed", auto_shield_armed)
	cfg.set_value("combat", "auto_opportunity_armed", _auto_opportunity_armed)
	cfg.set_value("combat", "reaction_priority", _reaction_priority)
	cfg.set_value("combat","actions",player_actions)
	cfg.set_value("combat","concentration",player_concentration)
	var stored_areas: Array[Dictionary] = []
	for zone in grease_zones:
		stored_areas.append({"point": zone.point, "remaining": zone.remaining, "dc": zone.dc})
	cfg.set_value("combat", "grease_zones", stored_areas)
	cfg.set_value("combat","class_spell_effects",class_spell_effects)
	cfg.set_value("combat","campfire_extinguished",campfire_extinguished)
	cfg.set_value("combat","temp_hp",player_temp_hp)
	if _is_shifter_monk():cfg.set_value("combat","shifter_shift",shifter_shift.duplicate(true))
	cfg.set_value("combat","last_action_spell_level",last_action_spell_level)
	cfg.set_value("combat","last_bonus_was_spell",last_bonus_was_spell)
	cfg.set_value("combat","hp",player_hp)
	cfg.set_value("combat","class",_hero_class)
	cfg.set_value("combat","hidden",player_hidden)
	cfg.set_value("combat","stealth_total",player_stealth_total)
	cfg.save("user://combat_status.cfg")

func apply_player_condition(id:String,source:String="",duration:float=-1.0,
		save_ability:String="",save_dc:int=0,tags:Array=[],repeat_save:bool=false) -> bool:
	if CONDITIONS.prevented_by_immunity(id,str(player_character.get("race","")),
			str(player_character.get("subrace","")),tags):
		return false
	if id in ["charmed","frightened"] and _protected_effect_source(source):return false
	if id=="poisoned" and CONDITIONS.has_condition(player_conditions,"petrified"):
		return false
	player_conditions=CONDITIONS.add_condition(player_conditions,id,source,duration,save_ability,save_dc,repeat_save)
	for row in player_conditions:
		if row is Dictionary and str(row.get("id",""))==id and str(row.get("source",""))==source:
			row["tags"]=tags.duplicate()
	if CONDITIONS.ends_concentration(player_conditions) and not player_concentration.is_empty():
		player_concentration.clear()
		_refresh_player_ac()
	if CONDITIONS.exhaustion_level(player_conditions)>=6:
		player_hp=0
	player_hp=mini(player_hp,_effective_player_max_hp())
	_save_combat_status()
	_refresh_condition_icons()
	_update_combat_hud()
	return true

func clear_player_condition(id:String,source:String="") -> void:
	player_conditions=CONDITIONS.remove_condition(player_conditions,id,source)
	_save_combat_status()
	_refresh_condition_icons()

func _effective_player_max_hp()->int:
	return maxi(1,int(player_max_hp/2)) if CONDITIONS.exhaustion_level(player_conditions)>=4 else player_max_hp

func _player_skill_bonus(skill:String)->int:
	if not bool(player_character.get("complete",false)):
		return 0
	return CORE.skill_modifier(skill,player_character.get("scores",{}),
		CHAR_PROFILE.skills_for(player_character),1)

func _guided_skill_bonus(skill:String)->int:
	var bonus:=_player_skill_bonus(skill)
	if class_effect_active("Guidance"):
		bonus+=rng.randi_range(1,4)
		end_concentration()
	return bonus

func _player_passive_perception()->int:
	if not bool(player_character.get("complete",false)):return 10
	var skills:Array=CHAR_PROFILE.skills_for(player_character)
	return CORE.passive_check("Perception",player_character.get("scores",{}),
		skills,1,[],false,false)

func _can_hide_now()->bool:
	if not is_instance_valid(enemies) or not is_instance_valid(player):return false
	var natural:bool=_cover_at(player.global_position)=="canopy"
	var light:int=_light_at(player.global_position)
	var mask:bool=(player_racial_profile.get("traits",[]) as Array).has("mask_of_the_wild")
	for mob in enemies.mobs:
		if int(mob.get("hp",0))<=0:continue
		if enemies.mob_raw_can_see_player(mob):
			var body:CharacterBody3D=mob.get("body",null)
			if is_instance_valid(body):
				var distance_ft:float=enemies.flat_distance(body.global_position,player.global_position)/FOOT
				if float(mob.get("stats",{}).get("blindsight_ft",0.0))>=distance_ft and distance_ft>0.0:return false
			if not STEALTH.can_hide(true,light,natural,mask):return false
	return true

func _player_perception_search()->void:
	var disadvantage:bool=LIGHTING.perception_disadvantage(
		_light_at(player.global_position),0.0,player_racial_profile)
	var check:Dictionary=STEALTH.perception(rng,_guided_skill_bonus("Perception"),
		false,disadvantage,str(player_character.get("race",""))=="Halfling")
	var found:int=0
	if is_instance_valid(enemies):
		for mob in enemies.mobs:
			if not bool(mob.get("hidden",false)) or int(mob.get("hp",0))<=0:continue
			var body:CharacterBody3D=mob.get("body",null)
			if not is_instance_valid(body) or _line_blocked(player,body):continue
			if not LIGHTING.visible(_light_at(body.global_position),
				enemies.flat_distance(player.global_position,body.global_position)/FOOT,
				player_racial_profile):continue
			if STEALTH.notice_hidden(int(mob.get("stealth_total",0)),int(check.total)):
				mob["spotted_by_player"]=true
				found+=1
	_spend_primary_action()
	_show_combat_notice("Search %d: detected %d hiding creature(s)" % [int(check.total),found])

func _player_size()->String:
	return str(player_racial_profile.get("size","Medium"))

func _selected_enemy(max_distance:float=2.2)->CharacterBody3D:
	if not is_instance_valid(enemies) or not is_instance_valid(player):
		return null
	var target:CharacterBody3D=locked_target if enemies.target_is_alive(locked_target) else null
	if target==null:
		target=enemies.nearest_target(player.global_position,max_distance)
	if is_instance_valid(target) and enemies.flat_distance(player.global_position,target.global_position)<=max_distance:
		return target
	return null

func start_concentration(spell:String,duration:float=-1.0)->void:
	player_concentration={"spell":spell,"remaining":duration}
	_save_combat_status()
	_refresh_condition_icons()

func end_concentration()->void:
	player_concentration.clear()
	_refresh_player_ac()
	_save_combat_status()
	_refresh_condition_icons()

func _refresh_condition_icons()->void:
	if not is_instance_valid(_condition_icons):
		return
	for child in _condition_icons.get_children():
		_condition_icons.remove_child(child)
		child.queue_free()
	if player_hidden:
		var hidden_label:=Button.new()
		hidden_label.text="Hidden"
		hidden_label.tooltip_text="Stealth %d; enemies compare Perception." % player_stealth_total
		hidden_label.pressed.connect(func():_show_combat_notice(hidden_label.tooltip_text))
		_condition_icons.add_child(hidden_label)
	for id in CONDITIONS.names(player_conditions):
		var button:=Button.new()
		button.text=id.capitalize()+(" %d" % CONDITIONS.exhaustion_level(player_conditions) if id=="exhaustion" else "")
		button.tooltip_text=CONDITIONS.tooltip(player_conditions,id)
		button.custom_minimum_size=Vector2(75,31)
		button.pressed.connect(func():_show_combat_notice(button.tooltip_text.replace("\n"," | ")))
		_condition_icons.add_child(button)
	if not player_concentration.is_empty():
		var concentration_button:=Button.new()
		concentration_button.text="Focus: "+str(player_concentration.get("spell",""))
		concentration_button.tooltip_text="Concentrating; taking damage requires a CON save."
		concentration_button.pressed.connect(func():_show_combat_notice(concentration_button.tooltip_text))
		_condition_icons.add_child(concentration_button)

func _is_player_fighter()->bool:
	return _hero_class=="Fighter" and bool(player_character.get("complete",false))

func _fighter_style()->String:
	return str(player_character.get("fighting_style","Defense")) if _is_player_fighter() else ""

func _second_wind_uses()->int:
	return int(rest_state.get("resources",{}).get(SECOND_WIND_RESOURCE,{}).get("remaining",0))

func _war_priest_available()->bool:
	return _hero_class=="Cleric" and player_hp>0 and war_priest_followup_left>0.0 and CLASS_CASTING.remaining(rest_state,CLASS_CASTING.WAR_PRIEST)>0 and ACTIONS.available(player_actions,player_conditions,"bonus") and not WEAPON_STATS.data(player_weapon_item).is_empty()

func _nearby_sleeper()->CharacterBody3D:
	for mob in enemies.mobs:
		var body:CharacterBody3D=mob.body
		if not enemies.target_is_alive(body) or player.global_position.distance_to(body.global_position)>5.0*FOOT or _line_blocked(player,body):continue
		for effect in CONDITIONS.sources(mob.get("conditions",[]),"unconscious"):
			if str(effect.get("source",""))=="Sleep":return body
	return null

func _general_ability_available(name:String)->bool:
	if name=="Sustain Witch Bolt":return _witch_bolt_connected() and ACTIONS.available(player_actions,player_conditions)
	if name=="Retreat Dash":return class_effect_active("Expeditious Retreat") and ACTIONS.available(player_actions,player_conditions,"bonus")
	if name=="Inspect Magical Auras":return class_effect_active("Detect Magic") and ACTIONS.available(player_actions,player_conditions)
	if name=="Wake Sleeper":return ACTIONS.available(player_actions,player_conditions) and is_instance_valid(_nearby_sleeper())
	if name=="War Priest":return _war_priest_available()
	if name=="Off-Hand Attack":
		return offhand_followup_left>0.0 and player_hp>0 and ACTIONS.available(player_actions,player_conditions,"bonus") and _offhand_weapon()==offhand_followup_weapon and is_instance_valid(_selected_enemy())
	if name=="Second Wind":
		return _is_player_fighter() and player_hp>0 and player_hp<_effective_player_max_hp() and _second_wind_uses()>0 and ACTIONS.available(player_actions,player_conditions,"bonus")
	if name=="Release Grapple":
		return is_instance_valid(player_grappled_enemy)
	if name=="Stand Up":
		return player_stand_left<=0.0 and ACTIONS.can_stand(player_conditions)
	if name=="Escape Grapple":
		return CONDITIONS.has_condition(player_conditions,"grappled") and ACTIONS.available(player_actions,player_conditions)
	if name in ["Grapple","Shove","Knock Prone"]:
		return ACTIONS.available(player_actions,player_conditions) and is_instance_valid(_selected_enemy())
	if name=="Hide":
		return ACTIONS.available(player_actions,player_conditions) and _can_hide_now()
	return ACTIONS.available(player_actions,player_conditions)

func _open_racial_abilities()->void:
	if not is_instance_valid(_abilities_popup):return
	for child in _abilities_list.get_children():
		_abilities_list.remove_child(child)
		child.queue_free()
	var title:=Label.new()
	title.text="Racial Abilities"
	_abilities_list.add_child(title)
	var traits:Array=player_racial_profile.get("traits",[])
	if traits.is_empty():
		var empty:=Label.new()
		empty.text="No racial features selected."
		_abilities_list.add_child(empty)
	else:
		for feature in traits:
			var line:=Label.new()
			line.text=str(feature).replace("_"," ").capitalize()
			_abilities_list.add_child(line)
	var note:=Label.new()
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
	var heading:=Label.new()
	heading.text="General Combat Abilities"
	_abilities_list.add_child(heading)
	var abilities:Array=ACTIONS.GENERAL.duplicate()
	if is_instance_valid(_nearby_sleeper()):abilities.append("Wake Sleeper")
	if class_effect_active("Detect Magic"):abilities.append("Inspect Magical Auras")
	if class_effect_active("Witch Bolt"):abilities.append("Sustain Witch Bolt")
	if class_effect_active("Expeditious Retreat"):abilities.append("Retreat Dash")
	if _is_player_fighter():abilities.append("Second Wind")
	if _hero_class=="Cleric" and bool(player_character.get("complete",false)):abilities.append("War Priest")
	if _offhand_weapon()!="":abilities.append("Off-Hand Attack")
	for name in abilities:
		var item:=Button.new()
		item.text=name if name!="Second Wind" else "Second Wind (%d/1)" % _second_wind_uses()
		if name=="War Priest":item.text+=" (%d uses)" % CLASS_CASTING.remaining(rest_state,CLASS_CASTING.WAR_PRIEST)
		item.disabled=not _general_ability_available(name)
		if name in ["Dodge","Dash","Disengage"]:
			item.text+="  (%ds active)" % ceili(float(player_actions.get(name.to_lower(),0.0))) if float(player_actions.get(name.to_lower(),0.0))>0.0 else ""
		item.pressed.connect(_use_general_ability.bind(name))
		_abilities_list.add_child(item)
	if CLASS_CASTING.is_caster(_hero_class) and bool(player_character.get("complete",false)):
		var spells:=Button.new()
		spells.text="Spells"
		spells.pressed.connect(_open_class_spells)
		_abilities_list.add_child(spells)
	if not _extended_cast.is_empty():
		var cancel := Button.new()
		cancel.text = "Cancel Casting"
		cancel.pressed.connect(func():
			_cancel_extended_cast()
			_abilities_popup.hide())
		_abilities_list.add_child(cancel)
	var reactions := Button.new()
	reactions.text = "Reaction Settings"
	reactions.pressed.connect(_show_reaction_settings)
	_abilities_list.add_child(reactions)
	var cooldown:=Label.new()
	cooldown.text="Action: %ds | Bonus: %ds | Reaction: %ds" % [
		ceili(float(player_actions.get("action",0.0))),
		ceili(float(player_actions.get("bonus",0.0))),
		ceili(float(player_actions.get("reaction",0.0)))]
	_abilities_list.add_child(cooldown)
	_abilities_popup.popup_centered()

func _open_class_spells()->void:
	for child in _abilities_list.get_children():
		_abilities_list.remove_child(child)
		child.queue_free()
	var title:=Label.new()
	title.text="Spellbook  |  Mana %d/2" % CLASS_CASTING.remaining(rest_state,CLASS_CASTING.MANA)
	_abilities_list.add_child(title)
	_manual_spell = ""
	_manual_level = 0
	var slot_mode := OptionButton.new()
	for choice: String in CLASS_CASTING.SLOT_SELECTION: slot_mode.add_item(choice)
	slot_mode.select(_spell_slot_mode)
	slot_mode.item_selected.connect(func(selected: int):
		_spell_slot_mode = selected
		_save_combat_status())
	_abilities_list.add_child(slot_mode)
	var available := CLASS_CASTING.available_spells(_hero_class, player_character)
	_show_spell_hotbar(available)
	for name in available:
		var spell:=str(name)
		var button:=Button.new()
		if spell=="Shield":
			button.text = "Shield Reaction Settings"
			button.pressed.connect(_show_reaction_settings)
			_abilities_list.add_child(button)
			continue
		var reason:=_cast_blocker(spell)
		button.text=spell if reason.is_empty() else spell+" — "+reason
		button.disabled=not reason.is_empty()
		button.pressed.connect(_select_book_spell.bind(spell))
		_abilities_list.add_child(button)
	# Old spellbook/prepared lists are retained for save migration only;
	# all class-level-eligible spells are already in 'available'.
	for name in CLASS_CASTING.ritual_spells(_hero_class, player_character):
		var spell := str(name)
		var ritual := Button.new()
		ritual.text = spell + " ritual (10 min + 1 action)"
		ritual.disabled = not _cast_blocker(spell, true).is_empty()
		ritual.pressed.connect(_confirm_spell_ritual.bind(spell))
		_abilities_list.add_child(ritual)
	var back:=Button.new()
	back.text="Back"
	back.pressed.connect(_open_general_abilities)
	_abilities_list.add_child(back)

func _show_reaction_settings() -> void:
	for child in _abilities_list.get_children():
		_abilities_list.remove_child(child)
		child.queue_free()
	var title := Label.new()
	title.text = "Automatic Reactions"
	_abilities_list.add_child(title)
	var can_shield := "Shield" in CLASS_CASTING.available_spells(_hero_class, player_character)
	for reaction: String in _reaction_priority:
		if reaction == "Shield" and not can_shield: continue
		var row := HBoxContainer.new()
		var toggle := CheckButton.new()
		toggle.text = reaction
		toggle.button_pressed = auto_shield_armed if reaction == "Shield" else _auto_opportunity_armed
		toggle.toggled.connect(func(enabled: bool):
			if reaction == "Shield": auto_shield_armed = enabled
			else: _auto_opportunity_armed = enabled
			_save_combat_status())
		row.add_child(toggle)
		if can_shield and reaction != _reaction_priority[0]:
			var promote := Button.new()
			promote.text = "Move Up"
			promote.pressed.connect(func():
				_reaction_priority.reverse()
				_save_combat_status()
				_show_reaction_settings())
			row.add_child(promote)
		_abilities_list.add_child(row)
	var back := Button.new()
	back.text = "Back"
	back.pressed.connect(_open_general_abilities)
	_abilities_list.add_child(back)
	if not _abilities_popup.visible: _abilities_popup.popup_centered()

func _show_spell_hotbar(available: Array) -> void:
	var title := Label.new()
	title.text = "Spell Hotbar"
	_abilities_list.add_child(title)
	for index in SPELL_HOTBAR_SIZE:
		var row := HBoxContainer.new()
		var assigned := _spell_hotbar[index]
		var cast := Button.new()
		var reason := "Unassigned" if assigned.is_empty() else _cast_blocker(assigned)
		cast.text = "Slot %d" % (index + 1) if assigned.is_empty() else assigned
		cast.tooltip_text = reason
		cast.custom_minimum_size.x = 130
		cast.clip_text = true
		cast.disabled = not reason.is_empty() and assigned != "Shield"
		cast.pressed.connect(_activate_hotbar.bind(index))
		row.add_child(cast)
		var choose := OptionButton.new()
		choose.clip_text = true
		choose.custom_minimum_size.x = 150
		choose.add_item("Assign spell" if assigned.is_empty() else "Clear assignment")
		for spell: String in available:
			choose.add_item(spell)
			if spell == assigned: choose.select(choose.item_count - 1)
		choose.item_selected.connect(func(item: int):
			_assign_spell_hotbar(index, "" if item == 0 else choose.get_item_text(item)))
		row.add_child(choose)
		if pc_mode:
			var key_picker := OptionButton.new()
			for code in range(KEY_1, KEY_9 + 1):
				key_picker.add_item(OS.get_keycode_string(code), code)
				if code == _spell_hotbar_keys[index]: key_picker.select(key_picker.item_count - 1)
			key_picker.item_selected.connect(func(item: int):
				var code := key_picker.get_item_id(item)
				var occupied := _spell_hotbar_keys.find(code)
				if occupied >= 0: _spell_hotbar_keys[occupied] = _spell_hotbar_keys[index]
				_spell_hotbar_keys[index] = code
				_save_combat_status()
				_open_class_spells())
			row.add_child(key_picker)
		_abilities_list.add_child(row)

func _assign_spell_hotbar(index: int, spell: String) -> void:
	if index < 0 or index >= SPELL_HOTBAR_SIZE: return
	if not spell.is_empty() and spell not in CLASS_CASTING.available_spells(_hero_class, player_character): return
	_spell_hotbar[index] = spell
	_save_combat_status()
	if is_instance_valid(_abilities_list): _open_class_spells()

func _activate_hotbar(index: int) -> void:
	if index < 0 or index >= SPELL_HOTBAR_SIZE: return
	var spell := _spell_hotbar[index]
	if spell.is_empty(): return
	if spell == "Shield":
		if spell in CLASS_CASTING.available_spells(_hero_class, player_character): _show_reaction_settings()
		return
	var reason := _cast_blocker(spell)
	if not reason.is_empty():
		_show_combat_notice(reason)
		return
	_select_book_spell(spell)

func _spell_slot_level(spell: String) -> int:
	var levels := CLASS_CASTING.available_slot_levels(_hero_class, rest_state)
	if levels.is_empty(): return 0
	if _manual_spell == spell and _manual_level in levels: return _manual_level
	return levels[-1] if _spell_slot_mode == 1 else levels[0]

func _spend_casting_slot(spell: String) -> int:
	var level := _spell_slot_level(spell)
	if level == 0 or not CLASS_CASTING.spend_mana(rest_state,level):return 0
	_persist_rest_state()
	_manual_spell = ""
	_manual_level = 0
	return level

func _select_book_spell(spell: String) -> void:
	_manual_spell = ""
	_manual_level = 0
	var levels := CLASS_CASTING.available_slot_levels(_hero_class, rest_state)
	if _spell_slot_mode == 2 and levels.size() > 1 and not bool(CLASS_CASTING.SPELLS.detail(spell).get("cantrip", false)):
		if not _abilities_popup.visible: _abilities_popup.popup_centered()
		var labels: Array[String] = []
		for level in levels: labels.append("Level %d · %s" % [level, CLASS_CASTING.slot_benefit(spell, level)])
		_spell_choice_menu(labels, func(label: String):
			_manual_spell = spell
			_manual_level = levels[labels.find(label)]
			_dispatch_book_spell(spell))
		return
	_dispatch_book_spell(spell)

func _dispatch_book_spell(spell: String) -> void:
	if spell in ["Magic Missile", "Bane", "Chromatic Orb", "Command", "Create or Destroy Water", "Thaumaturgy", "Acid Splash"] and not _abilities_popup.visible:
		_abilities_popup.popup_centered()
	match spell:
		"Magic Missile": _begin_magic_missile()
		"Bane": _begin_bane()
		"Chromatic Orb": _open_chromatic_orb()
		"Command": _open_command()
		"Create or Destroy Water": _open_water_spell()
		"Thaumaturgy": _open_thaumaturgy()
		"Acid Splash": _begin_acid_splash()
		_:
			if CLASS_CASTING.is_ground_spell(spell) or spell in ["Thunderwave", "Burning Hands"]:
				_begin_ground_spell(spell)
			else: _cast_class_spell(spell)

func _cast_blocker(spell:String,ritual:bool=false,action_already_spent:=false)->String:
	if player_hp<=0:return "Cannot cast"
	if ritual:
		if spell not in CLASS_CASTING.ritual_spells(_hero_class, player_character): return "Ritual unavailable"
		if _spell_combat_active(): return "Ritual unavailable during combat"
	elif spell not in CLASS_CASTING.available_spells(_hero_class,player_character):return "Spell unavailable at current level"
	if spell=="Spare the Dying":return "Deferred until downed allies exist"
	if spell not in CLASS_CASTING.LIVE:return "Effect pending"
	var detail:=CLASS_CASTING.SPELLS.detail(spell)
	var cost:=CLASS_CASTING.action_cost(spell)
	var level:=0 if bool(detail.get("cantrip",false)) else 1
	if cost=="bonus" and float(player_actions.get("action",0.0))>0.0 and last_action_spell_level>0:
		return "Leveled spell already cast"
	if cost=="action" and level>0 and float(player_actions.get("bonus",0.0))>0.0 and last_bonus_was_spell:
		return "Cantrip only after a bonus spell"
	if not action_already_spent and not _extended_cast.is_empty() and cost == "action": return "Already casting"
	if not action_already_spent and not ACTIONS.available(player_actions,player_conditions,cost):return "Action unavailable"
	if not ritual and not bool(detail.get("cantrip",false)) and _spell_slot_level(spell)==0:return "Not enough mana"
	if testing_branch_room:
		var test_components:=CLASS_CASTING.component_blocker(spell,CONDITIONS.can_speak(player_conditions),{
			"free_hand":true,"held_focus":false,"displayed_symbol":false,"pouch":false,
			"diamond":false,"holy_water":false})
		if not test_components.is_empty():return test_components
	else:
		var gear=INVENTORY.new()
		var main:String=gear.equipped_id("Main Hand")
		var off:String=gear.equipped_id("Off Hand")
		var armor:String=gear.equipped_id("Body")
		if not ARMOR.proficient(armor,off=="shield",_hero_class,player_racial_profile.get("armors",[])):return "Armor proficiency required"
		if spell=="Mage Armor" and not ARMOR.data(armor).is_empty():return "Remove armor first"
		if spell=="Light" and main=="":return "Equip an object to illuminate"
		var components := _spell_component_blocker(spell, gear)
		if not components.is_empty(): return components
	if spell in ["Magic Missile","Bane"]:return "No visible target in range" if _magic_missile_targets(30.0 if spell=="Bane" else 120.0).is_empty() else ""
	if str(detail.get("target",""))=="enemy":
		var target:=_selected_enemy(float(detail.range)*FOOT)
		if not is_instance_valid(target) or not _player_can_see(target):return "No visible target in range"
	return ""

func _spell_component_blocker(spell: String, gear: RefCounted) -> String:
	var main: String = gear.equipped_id("Main Hand")
	var off: String = gear.equipped_id("Off Hand")
	return CLASS_CASTING.component_blocker(spell, CONDITIONS.can_speak(player_conditions), {
		"free_hand": main.is_empty() or off.is_empty(),
		"held_focus": (_hero_class in ["Wizard", "Sorcerer", "Warlock"] and "arcane_focus" in [main, off] and gear.count_of("arcane_focus") > 0)
			or (_hero_class == "Cleric" and off == "shield" and gear.shield_has_emblem()),
		"displayed_symbol": _hero_class == "Cleric" and gear.equipped_id("Accessory") == "holy_symbol" and gear.count_of("holy_symbol") > 0,
		"pouch": gear.equipped_id("Waist") == "component_pouch" and gear.count_of("component_pouch") > 0,
		"diamond": gear.count_of("spell_diamond") > 0,
		"holy_water": gear.count_of("holy_water") > 0,
	})

func _magic_missile_targets(range_ft:float=120.0)->Array[CharacterBody3D]:
	var eligible:Array[CharacterBody3D]=[]
	for mob in enemies.mobs:
		var target:CharacterBody3D=mob.body
		if enemies.target_is_alive(target) and enemies.flat_distance(player.global_position,target.global_position)<=range_ft*FOOT and _player_can_see(target) and _can_attack_target(target):
			eligible.append(target)
	return eligible

func _acid_target_eligible(target:CharacterBody3D)->bool:
	return enemies.target_is_alive(target) and enemies.flat_distance(player.global_position,target.global_position)<=60.0*FOOT and _player_can_see(target)

func _begin_acid_splash()->void:
	var first:=_selected_enemy(60.0*FOOT)
	if not _acid_target_eligible(first):return
	for child in _abilities_list.get_children():
		_abilities_list.remove_child(child)
		child.queue_free()
	var solo:=Button.new()
	solo.text="Cast at selected target"
	solo.pressed.connect(_cast_acid_splash.bind(first,null))
	_abilities_list.add_child(solo)
	var index:=0
	for mob in enemies.mobs:
		var second:CharacterBody3D=mob.body
		if first==second or not _acid_target_eligible(second):continue
		if first.global_position.distance_to(second.global_position)>5.0*FOOT:continue
		index+=1
		var pair:=Button.new()
		pair.text="Also target %s %d" % [str(mob.kind),index]
		pair.pressed.connect(_cast_acid_splash.bind(first,second))
		_abilities_list.add_child(pair)
	var cancel:=Button.new()
	cancel.text="Cancel"
	cancel.pressed.connect(_open_class_spells)
	_abilities_list.add_child(cancel)

func _cast_acid_splash(first:CharacterBody3D,second:CharacterBody3D)->void:
	if _cast_blocker("Acid Splash")!="" or not _acid_target_eligible(first) or not _can_attack_target(first):return
	if second!=null:
		if second==first or not _acid_target_eligible(second) or not _can_attack_target(second):return
		if first.global_position.distance_to(second.global_position)>5.0*FOOT:return
	_spend_primary_action()
	last_action_spell_level=0
	class_spell_effects.erase("Sanctuary")
	var strike:=CLASS_CASTING.strike_profile(_hero_class,player_character.get("scores",{}),"Acid Splash",0,int(player_character.get("level",1)))
	strike["shared_damage"]=COMBAT.damage_roll(rng,strike)
	var first_result:Dictionary=enemies.damage_target(first,strike)
	var total:=int(first_result.damage)
	if second!=null:
		var second_result:Dictionary=enemies.damage_target(second,strike)
		total+=int(second_result.damage)
	_reveal_attack_noise()
	_show_combat_notice("Acid Splash dealt %d damage" % total)
	_save_combat_status()
	_abilities_popup.hide()

func _begin_bane()->void:
	bane_targets.clear()
	_show_magic_missile_targets(true)

func _assign_bane(target:CharacterBody3D)->void:
	if target not in _magic_missile_targets(30.0) or target in bane_targets or bane_targets.size() >= 2 + maxi(1, _spell_slot_level("Bane")):return
	bane_targets.append(target)
	_show_magic_missile_targets(true)

func _cast_bane()->void:
	if bane_targets.is_empty() or _cast_blocker("Bane")!="":return
	var eligible:=_magic_missile_targets(30.0)
	for target in bane_targets:
		if target not in eligible:return
	var level := _spend_casting_slot("Bane")
	if level == 0: return
	_spend_primary_action()
	last_action_spell_level=level
	var dc:=CLASS_CASTING.save_dc(_hero_class,player_character.get("scores",{}))
	start_concentration("Bane",60.0)
	var afflicted:Array[int]=[]
	for target in bane_targets:
		if not enemies._mob_saves_against_spell(enemies.mob_for_target(target),"CHA",dc):
			afflicted.append(target.get_instance_id())
	player_concentration["bane_targets"]=afflicted
	class_spell_effects.erase("Sanctuary")
	_reveal_attack_noise()
	_show_combat_notice("Bane affected %d creatures" % afflicted.size())
	_save_combat_status()
	_abilities_popup.hide()

func bane_penalty(target:CharacterBody3D)->int:
	if not class_effect_active("Bane") or not is_instance_valid(target):return 0
	if target.get_instance_id() not in player_concentration.get("bane_targets",[]):return 0
	return rng.randi_range(1,4)

func _begin_magic_missile()->void:
	missile_targets.clear()
	_show_magic_missile_targets()

func _show_magic_missile_targets(bane:bool=false)->void:
	for child in _abilities_list.get_children():
		_abilities_list.remove_child(child)
		child.queue_free()
	var title:=Label.new()
	var limit := 2 + maxi(1, _spell_slot_level("Bane" if bane else "Magic Missile"))
	title.text = "Bane targets (%d/%d)" % [bane_targets.size(), limit] if bane else "Assign missile %d of %d" % [missile_targets.size() + 1, limit]
	_abilities_list.add_child(title)
	var scroll:=ScrollContainer.new()
	scroll.custom_minimum_size=Vector2(320,240)
	_abilities_list.add_child(scroll)
	var list:=VBoxContainer.new()
	list.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	scroll.add_child(list)
	var targets:=_magic_missile_targets(30.0 if bane else 120.0)
	for i in targets.size():
		var target:=targets[i]
		var details:Dictionary=enemies.get_target_stats(target)
		var button:=Button.new()
		var distance:float=enemies.flat_distance(player.global_position,target.global_position)/FOOT
		button.text="%d. %s (%d ft, %d assigned)" % [i+1,str(details.kind),roundi(distance),bane_targets.count(target) if bane else missile_targets.count(target)]
		if bane:
			button.disabled=target in bane_targets or bane_targets.size() >= 2 + maxi(1, _spell_slot_level("Bane"))
			if target in bane_targets:button.text+=" (selected)"
			button.pressed.connect(_assign_bane.bind(target))
		else:button.pressed.connect(_assign_magic_missile.bind(target))
		list.add_child(button)
	if bane:
		var confirm:=Button.new()
		confirm.text="Cast Bane"
		confirm.disabled=bane_targets.is_empty()
		confirm.pressed.connect(_cast_bane)
		_abilities_list.add_child(confirm)
	var back:=Button.new()
	back.text="Cancel"
	back.pressed.connect(_open_class_spells)
	_abilities_list.add_child(back)

func _assign_magic_missile(target:CharacterBody3D)->void:
	if target not in _magic_missile_targets():return
	missile_targets.append(target)
	if missile_targets.size() < 2 + maxi(1, _spell_slot_level("Magic Missile")):
		_show_magic_missile_targets()
		return
	var eligible:=_magic_missile_targets()
	for selected in missile_targets:
		if selected not in eligible:
			_show_combat_notice("A missile target is no longer available")
			_begin_magic_missile()
			return
	if not _cast_blocker("Magic Missile").is_empty():return
	var level := _spend_casting_slot("Magic Missile")
	if level == 0: return
	_spend_primary_action()
	last_action_spell_level=level
	class_spell_effects.erase("Sanctuary")
	var missile_damage:=rng.randi_range(1,4)+1
	var unique:Array[CharacterBody3D]=[]
	for selected in missile_targets:
		if selected not in unique:unique.append(selected)
	for selected in unique:
		enemies.damage_target(selected,{"automatic_hit":true,"shared_damage":missile_damage*missile_targets.count(selected),"attack_type":"force","melee":false})
	missile_targets.clear()
	_reveal_attack_noise()
	_show_combat_notice("Magic Missile cast")
	_save_combat_status()
	_abilities_popup.hide()

func _spell_combat_active() -> bool:
	if not is_instance_valid(enemies) or not is_instance_valid(player): return false
	for mob in enemies.mobs:
		var hostile: CharacterBody3D = mob.get("body")
		if not enemies.target_is_alive(hostile): continue
		var distance := player.global_position.distance_to(hostile.global_position)
		if str(mob.get("awareness", "")) == "detected" and distance <= float(mob.stats.notice_m):
			return true
	return false

func _confirm_spell_ritual(spell: String) -> void:
	if not _cast_blocker(spell, true).is_empty(): return
	var confirm := ConfirmationDialog.new()
	confirm.title = spell + " ritual"
	confirm.dialog_text = "Cast as a ritual? The world advances by 10 minutes and one action."
	confirm.ok_button_text = "Cast Ritual"
	add_child(confirm)
	confirm.confirmed.connect(_cast_detect_magic_ritual)
	confirm.popup_hide.connect(confirm.queue_free)
	confirm.popup_centered()

func _cast_detect_magic_ritual() -> void:
	if _ritual_pending or not _cast_blocker("Detect Magic", true).is_empty(): return
	_ritual_pending = true
	_abilities_popup.hide()
	start_concentration("Detect Magic ritual", 6.0)
	play_imported_animation("ritual")
	await get_tree().create_timer(0.35, false).timeout
	_ritual_pending = false
	if str(player_concentration.get("spell", "")) != "Detect Magic ritual": return
	end_concentration()
	if not _cast_blocker("Detect Magic", true).is_empty(): return
	advance_wait(600.0 + ACTIONS.ROUND_SECONDS)
	if player_hp<=0: return
	start_concentration("Detect Magic", 600.0)
	_scan_detect_magic(0.0)
	_show_combat_notice("Detect Magic ritual complete")

func _nearby_magic(visible_only:bool)->Array[String]:
	var matches:Array[String]=[]
	var radius:=30.0*FOOT
	for mob in enemies.mobs:
		var body:CharacterBody3D=mob.body
		if int(mob.get("weapon_enhancement",0))<=0 or not enemies.target_is_alive(body):continue
		if player.global_position.distance_to(body.global_position)>radius:continue
		if _line_blocked(player,body):continue
		if not visible_only or _player_can_see(body):matches.append(str(mob.kind)+" weapon")
	for corpse in enemies.corpses:
		var body:Node3D=corpse.body
		if not is_instance_valid(body) or bool(corpse.looted) or int(corpse.enhancement)<=0:continue
		if player.global_position.distance_to(body.global_position)>radius:continue
		var trace:=PhysicsRayQueryParameters3D.create(player.global_position+Vector3.UP,body.global_position+Vector3.UP*0.4)
		trace.exclude=[player.get_rid()]
		if not get_world_3d().direct_space_state.intersect_ray(trace).is_empty():continue
		if visible_only and not LIGHTING.visible(_light_at(body.global_position),body.global_position.distance_to(player.global_position)/FOOT,player_racial_profile,false):continue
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
	var sensed:=not _nearby_magic(false).is_empty()
	if sensed and not detect_magic_present:_show_combat_notice("You sense magic nearby")
	detect_magic_present=sensed

func _begin_ground_spell(spell:String)->void:
	var reason:=_cast_blocker(spell)
	if reason!="":
		_show_combat_notice(reason)
		return
	pending_ground_spell=spell
	_spell_aim_point = null
	_abilities_popup.hide()
	_sync_pc_mouse_mode()
	if spell in ["Burning Hands", "Thunderwave"]:
		var locked := _selected_enemy(15.0 * FOOT)
		if is_instance_valid(locked): _preview_spell_point(locked.global_position)
	var instruction := "Move to aim, then click to cast." if pc_mode else "Tap to aim. Tap the same area again to cast."
	_show_combat_notice("%s  %s" % [spell, instruction])

func _cancel_ground_spell()->void:
	pending_ground_spell=""
	_spell_aim_point = null
	if is_instance_valid(_spell_aim_outline): _spell_aim_outline.queue_free()
	_spell_aim_outline = null
	_sync_pc_mouse_mode()

func _spell_point_is_valid(spell: String, point: Vector3) -> bool:
	var directional := spell in ["Burning Hands", "Thunderwave"]
	if directional: return Vector2(point.x - player.global_position.x, point.z - player.global_position.z).length() > 0.1
	var feet := float(CLASS_CASTING.SPELLS.detail(spell).range)
	if player.global_position.distance_to(point) > feet * FOOT: return false
	var cover := PhysicsRayQueryParameters3D.create(player.global_position + Vector3.UP, point + Vector3.UP * 0.05)
	cover.exclude = [player.get_rid()]
	return get_world_3d().direct_space_state.intersect_ray(cover).is_empty()

func _spell_ground_point(screen_position: Vector2) -> Variant:
	var origin:=camera.project_ray_origin(screen_position)
	var direction:=camera.project_ray_normal(screen_position)
	var ray:=PhysicsRayQueryParameters3D.create(origin,origin+direction*180.0)
	ray.exclude=[player.get_rid()]
	var hit:=get_world_3d().direct_space_state.intersect_ray(ray)
	if hit.is_empty() or (hit.normal as Vector3).dot(Vector3.UP)<0.6: return null
	return hit.position

func _spell_direction(point: Vector3) -> Vector2:
	var offset := point - player.global_position
	return Vector2(offset.x, offset.z).normalized()

func _preview_spell_point(point: Vector3) -> void:
	var spell := pending_ground_spell
	if not _spell_point_is_valid(spell, point):
		_spell_aim_point = null
		if is_instance_valid(_spell_aim_outline): _spell_aim_outline.hide()
		return
	if _spell_aim_point is Vector3 and _spell_aim_point.distance_squared_to(point) < 0.02: return
	_spell_aim_point = point
	if not is_instance_valid(_spell_aim_outline):
		_spell_aim_outline = MeshInstance3D.new()
		_spell_aim_outline.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_spell_aim_outline.mesh = ImmediateMesh.new()
		var outline_material := StandardMaterial3D.new()
		outline_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		outline_material.vertex_color_use_as_albedo = true
		_spell_aim_outline.material_override = outline_material
		add_child(_spell_aim_outline)
	_spell_aim_outline.show()
	var surface := _spell_aim_outline.mesh as ImmediateMesh
	surface.clear_surfaces()
	var warns := (spell == "Sleep" and player.global_position.distance_to(point) <= 20.0 * FOOT) or (spell == "Grease" and CLASS_CASTING.in_grease(player.global_position, point, FOOT))
	var outline_color := Color("#ff8b67") if warns else Color("#f3d577")
	var vertices := PackedVector3Array()
	var center := point + Vector3.UP * 0.06
	if spell in ["Burning Hands", "Thunderwave"]:
		var view := _spell_direction(point)
		var forward := Vector3(view.x, 0, view.y) * 15.0 * FOOT
		var side := Vector3(-view.y, 0, view.x) * 7.5 * FOOT
		center = player.global_position + Vector3.UP * 0.06
		if spell == "Burning Hands":
			vertices = PackedVector3Array([center, center + forward + side, center + forward - side, center])
		else:
			vertices = PackedVector3Array([center + side, center + forward + side, center + forward - side, center - side, center + side])
	elif spell in ["Grease", "Create or Destroy Water"]:
		var side := 5.0 * FOOT if spell == "Grease" else _water_area_half_width(_spell_slot_level(spell))
		for offset in [Vector3(-side,0,-side), Vector3(side,0,-side), Vector3(side,0,side), Vector3(-side,0,side), Vector3(-side,0,-side)]:
			vertices.append(center + offset)
	else:
		var radius := 20.0 * FOOT if spell == "Sleep" else 20.0 * FOOT * maxi(1, _spell_slot_level(spell)) if spell == "Fog Cloud" else 5.0 * FOOT
		for segment in 33:
			var angle := TAU * segment / 32.0
			vertices.append(center + Vector3(cos(angle),0,sin(angle)) * radius)
	surface.surface_begin(Mesh.PRIMITIVE_LINE_STRIP)
	surface.surface_set_color(outline_color)
	for vertex in vertices: surface.surface_add_vertex(vertex)
	surface.surface_end()
	if warns:
		_spell_preview_ring(surface, player.global_position, Color("#ffb568"))
		_show_combat_notice("This area can affect you. You can still cast.")
	if not is_instance_valid(enemies) or spell not in ["Sleep", "Grease", "Burning Hands", "Thunderwave"]: return
	for mob in enemies.mobs:
		var hostile: CharacterBody3D = mob.get("body")
		if not enemies.target_is_alive(hostile): continue
		var position := hostile.global_position
		var inside := false
		match spell:
			"Sleep": inside = position.distance_to(point) <= 20.0 * FOOT
			"Grease": inside = CLASS_CASTING.in_grease(position, point, FOOT)
			_:
				var offset := position - player.global_position
				inside = absf(offset.y) <= 15.0 * FOOT and CLASS_CASTING.in_self_area(spell,
					Vector2(offset.x, offset.z), _spell_direction(point), FOOT)
				inside = inside and not _line_blocked(player, hostile) and _can_attack_target(hostile)
		if inside: _spell_preview_ring(surface, position, Color("#ee776a"))

func _spell_preview_ring(surface: ImmediateMesh, point: Vector3, color: Color) -> void:
	surface.surface_begin(Mesh.PRIMITIVE_LINE_STRIP)
	surface.surface_set_color(color)
	for segment in 13:
		var angle := TAU * segment / 12.0
		surface.surface_add_vertex(point + Vector3(cos(angle) * 0.45, 0.09, sin(angle) * 0.45))
	surface.surface_end()

func _move_spell_preview(screen_position: Vector2) -> void:
	var point: Variant = _spell_ground_point(screen_position)
	if point is Vector3: _preview_spell_point(point)

func _aim_ground_spell(screen_position: Vector2, forced_point:Variant=null) -> void:
	var point: Variant = forced_point if forced_point is Vector3 else _spell_ground_point(screen_position)
	if not point is Vector3 or not _spell_point_is_valid(pending_ground_spell, point):
		_show_combat_notice("Choose a clear point in range")
		return
	if not pc_mode and (not _spell_aim_point is Vector3 or _spell_aim_point.distance_to(point) > FOOT * 3.0):
		_preview_spell_point(point)
		return
	var spell := pending_ground_spell
	if spell in ["Burning Hands", "Thunderwave"]:
		_cancel_ground_spell()
		_cast_class_spell(spell, "", _spell_direction(point))
		return
	var reason:=_cast_blocker(spell)
	if reason!="":
		_cancel_ground_spell()
		_show_combat_notice(reason)
		return
	var cantrip:=bool(CLASS_CASTING.SPELLS.detail(spell).get("cantrip",false))
	var level := 0 if cantrip else _spend_casting_slot(spell)
	if not cantrip and level == 0: return
	_cancel_ground_spell()
	_spend_primary_action()
	last_action_spell_level=level
	if spell=="Sleep":
		var pool:=COMBAT.damage_roll(rng,{"damage_dice":5 + 2 * maxi(0, level - 1),"damage_sides":8})
		_resolve_sleep(point,pool)
	elif spell=="Grease":
		_create_grease(point,CLASS_CASTING.save_dc(_hero_class,player_character.get("scores",{})))
	elif spell=="Fog Cloud":
		_cast_fog_cloud(point, level)
	elif spell=="Create or Destroy Water":
		_apply_water_area(point, level)
	elif spell=="Thaumaturgy":_thaumaturgy_sound(point)
	_save_combat_status()
	_update_combat_hud()

func _cast_fog_cloud(point:Vector3, level := 1)->void:
	start_concentration("Fog Cloud",3600.0)
	player_concentration["point"]=point
	player_concentration["radius"] = 20.0 * FOOT * level
	_sync_fog_cloud_visual()
	_show_combat_notice("Fog Cloud cast")

func fog_obscures(origin:Vector3,destination:Vector3)->bool:
	if str(player_concentration.get("spell",""))!="Fog Cloud" or not player_concentration.has("point"):return false
	return CLASS_CASTING.segment_intersects_sphere(origin,destination,player_concentration.point,float(player_concentration.get("radius", 20.0 * FOOT)))

func _sync_fog_cloud_visual()->void:
	var active:=str(player_concentration.get("spell",""))=="Fog Cloud" and player_concentration.has("point")
	if not active or not _spell_area_visible(player_concentration.point):
		if is_instance_valid(fog_cloud_visual):
			fog_cloud_visual.queue_free()
			fog_cloud_visual=null
		return
	if not is_instance_valid(fog_cloud_visual):
		fog_cloud_visual=MeshInstance3D.new()
		var mesh:=SphereMesh.new()
		mesh.radial_segments=20
		mesh.rings=10
		fog_cloud_visual.mesh=mesh
		var material:=StandardMaterial3D.new()
		material.albedo_color=Color(0.67,0.72,0.76,0.63)
		material.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
		material.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
		material.cull_mode=BaseMaterial3D.CULL_DISABLED
		fog_cloud_visual.material_override=material
		fog_cloud_visual.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(fog_cloud_visual)
	var sphere := fog_cloud_visual.mesh as SphereMesh
	sphere.radius = float(player_concentration.get("radius", 20.0 * FOOT))
	sphere.height = 2.0 * sphere.radius
	fog_cloud_visual.global_position=player_concentration.point

func _resolve_sleep(point:Vector3,hp_pool:int)->int:
	class_spell_effects.erase("Sanctuary")
	var candidates:Array[Dictionary]=[]
	for mob in enemies.mobs:
		var body:CharacterBody3D=mob.body
		var identity:Dictionary=mob.get("racial_profile",{})
		if not enemies.target_is_alive(body) or body.global_position.distance_to(point)>20.0*FOOT:continue
		if CONDITIONS.has_condition(mob.get("conditions",[]),"unconscious"):continue
		if CONDITIONS.prevented_by_immunity("unconscious",str(identity.get("race","")),str(identity.get("subrace","")),["magical_sleep"]):continue
		if str(mob.get("stats",{}).get("creature_type",""))=="undead" or bool(mob.get("stats",{}).get("charm_immune",false)):continue
		candidates.append({"body":body,"hp":int(mob.hp)})
	if player_hp>0 and player.global_position.distance_to(point)<=20.0*FOOT and not CONDITIONS.has_condition(player_conditions,"unconscious") and not CONDITIONS.prevented_by_immunity("unconscious",str(player_character.get("race","")),str(player_character.get("subrace","")),["magical_sleep"]):
		candidates.append({"body":player,"hp":player_hp})
	candidates.sort_custom(func(a:Dictionary,b:Dictionary)->bool:return int(a.hp)<int(b.hp))
	var affected:=0
	for entry in candidates:
		var hp:=int(entry.hp)
		if hp>hp_pool:break
		hp_pool-=hp
		if entry.body==player:
			apply_player_condition("unconscious","Sleep",60.0,"",0,["magical_sleep"])
		else:
			enemies.apply_target_condition(entry.body,"unconscious","Sleep",60.0)
		affected+=1
	_show_combat_notice("Sleep affected %d creatures" % affected)
	return affected

func _spell_area_visible(point: Vector3) -> bool:
	return combat_arena_mode or chunk_keep.has(_scenery_chunk_at(point))

func _create_grease(point: Vector3, dc: int) -> void:
	grease_zones.append({"point": point, "remaining": 60.0, "dc": dc, "checks": {}})
	_advance_grease(0.0)
	_show_combat_notice("Grease cast")

func _grease_marker(point: Vector3) -> MeshInstance3D:
	var marker:=MeshInstance3D.new()
	var plane:=PlaneMesh.new()
	plane.size=Vector2.ONE*10.0*FOOT
	marker.mesh=plane
	var material:=StandardMaterial3D.new()
	material.albedo_color=Color(0.43,0.34,0.12,0.48)
	material.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
	marker.material_override=material
	marker.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(marker)
	marker.global_position=point+Vector3.UP*0.025
	return marker

func _advance_grease(dt:float)->void:
	if grease_zones.is_empty():return
	var bodies:Array[CharacterBody3D]=[player]
	for mob in enemies.mobs:
		if enemies.target_is_alive(mob.body):bodies.append(mob.body)
	for index in range(grease_zones.size()-1,-1,-1):
		var zone:=grease_zones[index]
		zone.remaining=float(zone.remaining)-dt
		var marker := zone.get("marker") as MeshInstance3D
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
			var id:=body.get_instance_id()
			if not CLASS_CASTING.in_grease(body.global_position,zone.point,FOOT):
				checks.erase(id)
				continue
			var remaining:=float(checks.get(id,0.0))-dt
			if remaining>0.0:
				checks[id]=remaining
				continue
			checks[id]=ACTIONS.ROUND_SECONDS
			if body==player:
				var mods:=CONDITIONS.saving_throw_modifiers(player_conditions,"DEX",str(player_character.get("race","")),str(player_character.get("subrace","")),["magic"])
				var roll:=CORE.roll_d20(rng,CHAR_PROFILE.saving_throw_bonus(player_character,_hero_class,"DEX")+_spell_save_bonus(),bool(mods.advantage),bool(mods.disadvantage))
				if bool(mods.auto_fail) or int(roll.total)<int(zone.dc):apply_player_condition("prone","Grease")
			else:
				var mob:Dictionary=enemies.mob_for_target(body)
				if not enemies._mob_saves_against_spell(mob,"DEX",int(zone.dc)):enemies.apply_target_condition(body,"prone","Grease")

func grease_movement_factor(point:Vector3)->float:
	for zone in grease_zones:
		if CLASS_CASTING.in_grease(point,zone.point,FOOT):return 0.5
	return 1.0

func _spell_choice_menu(options:Array,handler:Callable)->void:
	for child in _abilities_list.get_children():
		_abilities_list.remove_child(child)
		child.queue_free()
	for choice in options:
		var option:=Button.new()
		option.text=str(choice)
		option.pressed.connect(handler.bind(str(choice)))
		_abilities_list.add_child(option)
	var cancel:=Button.new()
	cancel.text="Cancel"
	cancel.pressed.connect(_open_class_spells)
	_abilities_list.add_child(cancel)

func _loaded_campfire()->Node3D:
	return scenery_root.find_child("TavernCampfire",true,false) as Node3D

func _open_water_spell()->void:
	_spell_choice_menu(["Fill waterskin","Empty waterskin","Rain on area","Clear fog in area"],_choose_water_spell)

func _choose_water_spell(mode:String)->void:
	if _cast_blocker("Create or Destroy Water")!="":return
	if mode in ["Rain on area","Clear fog in area"]:
		water_ground_mode=mode
		_begin_ground_spell("Create or Destroy Water")
		return
	if INVENTORY.new().count_of("waterskin")==0:
		_show_combat_notice("A waterskin is needed")
		return
	var fill:=mode=="Fill waterskin"
	var amount:=float(rest_state.get("water_storage",0.0))
	if (fill and amount>=0.5) or (not fill and amount<=0.0):
		_show_combat_notice("Waterskin already full" if fill else "Waterskin already empty")
		return
	var level := _spend_casting_slot("Create or Destroy Water")
	if level == 0: return
	_spend_primary_action()
	last_action_spell_level=level
	rest_state["water_storage"]=0.5 if fill else 0.0
	_persist_rest_state()
	_save_combat_status()
	_abilities_popup.hide()
	_show_combat_notice("Waterskin filled" if fill else "Waterskin emptied")

func _water_area_half_width(level: int) -> float:
	return (15.0 + 2.5 * maxi(0, level - 1)) * FOOT

func _water_area_contains(center:Vector3,point:Vector3,level:=1)->bool:
	var offset:=point-center
	var extent := _water_area_half_width(level)
	return absf(offset.x)<=extent and absf(offset.z)<=extent and absf(offset.y)<=extent

func _apply_water_area(point:Vector3, level := 1)->void:
	if water_ground_mode=="Rain on area":
		var fire:=_loaded_campfire()
		if is_instance_valid(fire) and _water_area_contains(point,fire.global_position,level):
			fire.extinguish()
			campfire_extinguished=true
		_show_combat_notice("Rain fell in the selected area")
	elif water_ground_mode=="Clear fog in area":
		if class_effect_active("Fog Cloud") and player_concentration.has("point") and _water_area_contains(point,player_concentration.point,level):
			end_concentration()
			_sync_fog_cloud_visual()
		_show_combat_notice("Water destroyed in the selected area")

func _open_thaumaturgy()->void:
	_spell_choice_menu(["Booming Voice","Flicker Flames","Harmless Tremor","Thunderclap"],_cast_thaumaturgy_choice)

func _cast_thaumaturgy_choice(mode:String)->void:
	if _cast_blocker("Thaumaturgy")!="":return
	if mode=="Thunderclap":
		_begin_ground_spell("Thaumaturgy")
		return
	var fire:=_loaded_campfire()
	if mode=="Flicker Flames" and (not is_instance_valid(fire) or fire.extinguished or player.global_position.distance_to(fire.global_position)>30.0*FOOT):
		_show_combat_notice("No lit campfire within 30 feet")
		return
	_spend_primary_action()
	last_action_spell_level=0
	if mode=="Flicker Flames":
		fire.thaumaturgy_left=60.0
		_show_combat_notice("Thaumaturgy: the flames flicker")
	elif mode=="Harmless Tremor":
		class_spell_effects["Harmless Tremor"]=60.0
		_show_combat_notice("Thaumaturgy: the ground trembles")
	else:
		class_spell_effects["Booming Voice"]=60.0
		enemies.register_player_noise("booming_voice")
		_show_combat_notice("Thaumaturgy: your voice booms")
	_save_combat_status()
	_abilities_popup.hide()

func _thaumaturgy_sound(point:Vector3)->void:
	var data:=PackedByteArray()
	var sample_count:=4800
	data.resize(sample_count*2)
	var local_rng:=RandomNumberGenerator.new()
	local_rng.seed=7731
	for i in sample_count:
		var envelope:=pow(1.0-float(i)/sample_count,3.0)
		var tone:=sin(TAU*57.0*float(i)/16000.0)
		var sample:=roundi((tone*0.65+local_rng.randf_range(-0.35,0.35))*envelope*16000.0)
		data.encode_s16(i*2,sample)
	var stream:=AudioStreamWAV.new()
	stream.format=AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate=16000
	stream.data=data
	var emitter:=AudioStreamPlayer3D.new()
	emitter.stream=stream
	emitter.max_distance=30.0
	add_child(emitter)
	emitter.global_position=point
	emitter.finished.connect(emitter.queue_free)
	emitter.play()
	enemies.register_spell_noise(point)
	_show_combat_notice("Thaumaturgy: thunderclap")

func _open_command()->void:
	if _cast_blocker("Command")!="":return
	for child in _abilities_list.get_children():
		_abilities_list.remove_child(child)
		child.queue_free()
	for command in CLASS_CASTING.COMMANDS:
		var option:=Button.new()
		option.text=str(command)
		option.pressed.connect(_target_command.bind(str(command)))
		_abilities_list.add_child(option)
	var cancel:=Button.new()
	cancel.text="Cancel"
	cancel.pressed.connect(_open_class_spells)
	_abilities_list.add_child(cancel)

func _target_command(word: String) -> void:
	if _spell_slot_level("Command") <= 1:
		_cast_class_spell("Command", word)
		return
	var targets: Array[CharacterBody3D] = []
	var locked := _selected_enemy(60.0 * FOOT)
	if locked in _magic_missile_targets(60.0): targets.append(locked)
	_show_command_targets(word, targets)

func _show_command_targets(word: String, selected: Array[CharacterBody3D]) -> void:
	for child in _abilities_list.get_children():
		_abilities_list.remove_child(child)
		child.queue_free()
	var limit := _spell_slot_level("Command")
	var title := Label.new()
	title.text = "Command: %s (%d/%d)" % [word, selected.size(), limit]
	_abilities_list.add_child(title)
	for target in _magic_missile_targets(60.0):
		var button := CheckButton.new()
		var stats: Dictionary = enemies.get_target_stats(target)
		button.text = "%s (%d ft)" % [str(stats.kind), roundi(player.global_position.distance_to(target.global_position) / FOOT)]
		button.button_pressed = target in selected
		button.disabled = not button.button_pressed and (selected.size() >= limit or not _command_target_near(selected, target))
		button.toggled.connect(func(active: bool):
			if active: selected.append(target)
			else: selected.erase(target)
			_show_command_targets(word, selected))
		_abilities_list.add_child(button)
	var cast := Button.new()
	cast.text = "Cast Command"
	cast.disabled = selected.is_empty()
	cast.pressed.connect(_cast_command_targets.bind(word, selected))
	_abilities_list.add_child(cast)
	var cancel := Button.new()
	cancel.text = "Cancel"
	cancel.pressed.connect(_open_class_spells)
	_abilities_list.add_child(cancel)

func _command_target_near(selected: Array[CharacterBody3D], target: CharacterBody3D) -> bool:
	for other in selected:
		if not is_instance_valid(other) or other.global_position.distance_to(target.global_position) > 30.0 * FOOT:
			return false
	return true

func _cast_command_targets(word: String, selected: Array[CharacterBody3D]) -> void:
	if selected.is_empty() or selected.size() > _spell_slot_level("Command") or not _cast_blocker("Command").is_empty():
		return
	var eligible := _magic_missile_targets(60.0)
	for target in selected:
		if target not in eligible or not _command_target_near(selected, target): return
	var level := _spend_casting_slot("Command")
	if level == 0: return
	_spend_primary_action()
	last_action_spell_level = level
	var dc := CLASS_CASTING.save_dc(_hero_class, player_character.get("scores", {}))
	var affected := 0
	for target in selected: affected += int(enemies.command_target(target, word, dc))
	class_spell_effects.erase("Sanctuary")
	_reveal_attack_noise()
	_show_combat_notice("Command affected %d creatures" % affected)
	_save_combat_status()
	_abilities_popup.hide()

func _open_chromatic_orb()->void:
	if _cast_blocker("Chromatic Orb")!="":return
	for child in _abilities_list.get_children():
		_abilities_list.remove_child(child)
		child.queue_free()
	var heading:=Label.new()
	heading.text="Chromatic Orb damage type"
	_abilities_list.add_child(heading)
	for kind in CLASS_CASTING.ORB_DAMAGE_TYPES:
		var option:=Button.new()
		option.text=str(kind).capitalize()
		option.pressed.connect(_cast_class_spell.bind("Chromatic Orb",str(kind)))
		_abilities_list.add_child(option)
	var cancel:=Button.new()
	cancel.text="Cancel"
	cancel.pressed.connect(_open_class_spells)
	_abilities_list.add_child(cancel)

func protected_from_creature(mob:Dictionary)->bool:
	return class_effect_active("Protection from Evil and Good") and str(mob.get("stats",{}).get("creature_type","")).to_lower() in CLASS_CASTING.PROTECTED_CREATURE_TYPES

func _protected_effect_source(source:String)->bool:
	if not class_effect_active("Protection from Evil and Good") or not source.begins_with("enemy:") or not is_instance_valid(enemies):return false
	var id:=source.trim_prefix("enemy:").to_int()
	for mob in enemies.mobs:
		var body:CharacterBody3D=mob.body
		if is_instance_valid(body) and body.get_instance_id()==id:return protected_from_creature(mob)
	return false

func _confirm_extended_cast(spell: String, detail: String, aim: Vector2, seconds: float) -> void:
	var in_combat := _spell_combat_active()
	if in_combat and seconds >= 600.0:
		_show_combat_notice("This spell takes too long to cast in combat.")
		return
	if in_combat:
		_begin_extended_cast(spell, detail, aim, seconds, true)
		return
	var prompt := ConfirmationDialog.new()
	prompt.title = spell
	prompt.dialog_text = "Cast and advance world time by %d seconds?" % ceili(seconds)
	prompt.ok_button_text = "Cast"
	add_child(prompt)
	prompt.confirmed.connect(_begin_extended_cast.bind(spell, detail, aim, seconds, false))
	prompt.popup_hide.connect(prompt.queue_free)
	prompt.popup_centered()

func _begin_extended_cast(spell: String, detail: String, aim: Vector2, seconds: float, in_combat: bool) -> void:
	if not _cast_blocker(spell).is_empty() or in_combat != _spell_combat_active(): return
	_abilities_popup.hide()
	var concentration := "Casting " + spell
	start_concentration(concentration)
	_extended_cast = {"name": spell, "detail": detail, "aim": aim, "seconds": seconds,
		"concentration": concentration, "combat": in_combat, "cycles": CLASS_CASTING.casting_cycles(seconds), "remaining": 0.0}
	play_imported_animation("ritual")
	if in_combat:
		_advance_extended_cast(0.0)
		return
	await get_tree().create_timer(0.35, false).timeout
	if _extended_cast.is_empty(): return
	if str(player_concentration.get("spell", "")) != concentration or _spell_combat_active():
		_cancel_extended_cast()
		return
	_finish_extended_cast(seconds, false)

func _advance_extended_cast(dt: float) -> void:
	if _extended_cast.is_empty() or not bool(_extended_cast.combat): return
	if str(player_concentration.get("spell", "")) != str(_extended_cast.concentration):
		_cancel_extended_cast()
		return
	_extended_cast.remaining = float(_extended_cast.remaining) - dt
	if float(_extended_cast.remaining) > 0.0: return
	if int(_extended_cast.cycles) == 0:
		_finish_extended_cast(0.0, true)
		return
	if not ACTIONS.available(player_actions, player_conditions): return
	_spend_primary_action()
	_extended_cast.remaining = ACTIONS.ROUND_SECONDS
	_extended_cast.cycles = int(_extended_cast.cycles) - 1
	_show_combat_notice("%s: %d actions remaining" % [_extended_cast.name, _extended_cast.cycles])

func _finish_extended_cast(wait: float, action_already_spent: bool) -> void:
	var cast := _extended_cast
	_extended_cast = {}
	end_concentration()
	if wait > 0.0: advance_wait(wait)
	if player_hp > 0: _cast_class_spell(cast.name, cast.detail, cast.aim, true, action_already_spent)

func _cancel_extended_cast() -> void:
	if _extended_cast.is_empty(): return
	if str(player_concentration.get("spell", "")) == str(_extended_cast.concentration): end_concentration()
	_extended_cast.clear()
	_show_combat_notice("Casting interrupted")

func _cast_class_spell(spell:String,damage_type:String="",area_direction:=Vector2.ZERO,past_cast_time:=false,action_already_spent:=false)->void:
	if spell=="Chromatic Orb" and damage_type not in CLASS_CASTING.ORB_DAMAGE_TYPES:return
	if spell=="Command" and damage_type not in CLASS_CASTING.COMMANDS:return
	if spell in ["Shield","Magic Missile","Acid Splash","Bane","Create or Destroy Water","Thaumaturgy"] or CLASS_CASTING.is_ground_spell(spell):return
	var reason:=_cast_blocker(spell, false, action_already_spent)
	if not reason.is_empty():
		_show_combat_notice(spell+" — "+reason)
		return
	var detail:=CLASS_CASTING.SPELLS.detail(spell)
	var seconds := float(detail.get("casting_seconds", 0.0))
	if seconds > ACTIONS.ROUND_SECONDS and not past_cast_time:
		_confirm_extended_cast(spell, damage_type, area_direction, seconds)
		return
	var target:CharacterBody3D=null
	if str(detail.get("target",""))=="enemy":target=_selected_enemy(float(detail.range)*FOOT)
	if str(detail.get("target",""))=="enemy":
		if not is_instance_valid(target) or not enemies.target_is_alive(target):
			_show_combat_notice("No visible target in range")
			return
		if not _player_can_see(target):
			_show_combat_notice("Target is not visible")
			return
		# Sacred Flame ignores cover for its Dexterity saving throw (2014 PHB).
		# Physical line-blocking remains for ordinary ranged attacks.
		if spell!="Sacred Flame" and _line_blocked(player,target):
			_show_combat_notice("Target behind cover")
			return
	if target!=null and not _can_attack_target(target):return
	var cantrip := bool(detail.get("cantrip", false))
	var level := 0 if cantrip else _spend_casting_slot(spell)
	if not cantrip and level == 0: return
	var cost:=CLASS_CASTING.action_cost(spell)
	if not action_already_spent:
		if cost=="action":_spend_primary_action()
		else:player_actions=ACTIONS.spend(player_actions,cost)
	if cost=="action":last_action_spell_level=level
	if cost=="bonus":last_bonus_was_spell=true
	if target!=null and spell=="Command":
		var dc:=CLASS_CASTING.save_dc(_hero_class,player_character.get("scores",{}))
		var obeyed:bool=enemies.command_target(target,damage_type,dc)
		class_spell_effects.erase("Sanctuary")
		_reveal_attack_noise()
		_show_combat_notice("Command: "+damage_type if obeyed else "Command had no effect")
	elif target!=null and spell=="True Strike":
		start_concentration("True Strike",2.0*ACTIONS.ROUND_SECONDS)
		true_strike_target=target
		_show_combat_notice("True Strike ready in six seconds")
	elif target!=null:
		var strike:=CLASS_CASTING.strike_profile(_hero_class,player_character.get("scores",{}),spell,level,int(player_character.get("level",1)))
		strike["spell"]=spell
		if spell=="Chromatic Orb":strike["attack_type"]=damage_type
		if spell=="Shocking Grasp":
			strike["advantage"]=bool(enemies.mob_for_target(target).get("stats",{}).get("metal_armor",false))
		if detail.get("attack",false) and not strike.melee:
			strike["disadvantage"]=_has_adjacent_ranged_threat()
		var hit:bool=false
		if spell=="Sacred Flame":
			# The saved-for-zero-damage case is still a successful cast.
			# Resolve the 2014 DEX save once, then display the SAME result.
			var before_hp:int=int(enemies.get_target_stats(target).get("hp",0))
			strike["conditions"]=player_conditions
			strike["disadvantage"]=false
			var result:Dictionary=enemies.damage_target(target,strike)
			_reveal_attack_noise()
			if bool(result.get("valid",false)):
				var saved:bool=bool(result.get("saved",false))
				var dealt:int=int(result.get("damage",0))
				var defeated:bool=bool(result.get("defeated",false))
				sacred_flame_cast_count+=1
				sacred_flame_last_result={"saved":saved,"damage":dealt,"defeated":defeated,"hp_before":before_hp,"target":target}
				_play_sacred_flame_visual(target,saved,dealt,sacred_flame_cast_count)
				_play_sacred_flame_cast_animation()
				_show_combat_notice("Sacred Flame: DEX save - no damage" if saved else "Sacred Flame: %d radiant damage%s" % [dealt," (defeated)" if defeated else ""])
				hit=not saved
				_refresh_target()
		else:
			hit=_resolve_player_strike(target,strike)
		if spell=="Witch Bolt" and hit and enemies.target_is_alive(target):
			start_concentration("Witch Bolt",60.0)
			witch_bolt_target=target
	elif bool(detail.get("area",false)):
		_cast_self_area(spell, area_direction, level)
	elif detail.has("heal"):
		var healing:int=maxi(1,COMBAT.damage_roll(rng, {"damage_dice":level,"damage_sides":int(detail.heal[1])})+CLASS_CASTING.casting_modifier(_hero_class,player_character.get("scores",{})))
		var previous:=player_hp
		player_hp=mini(_effective_player_max_hp(),player_hp+healing)
		_show_combat_notice("%s restored %d HP" % [spell,player_hp-previous])
	else:
		var duration:=float(detail.get("duration",0.0))
		if bool(detail.get("concentration",false)):
			start_concentration(spell,duration)
		else:
			class_spell_effects[spell]=duration
		if spell=="Expeditious Retreat":player_actions["dash"]=ACTIONS.ROUND_SECONDS
		if spell=="Light":_sync_spell_light()
		if spell=="False Life":
			player_temp_hp=maxi(player_temp_hp,rng.randi_range(1,4)+4+5*maxi(0,level-1))
		_refresh_player_ac()
		_show_combat_notice(spell+" cast")
		if spell=="Detect Magic":_scan_detect_magic(0.0)
	_save_combat_status()
	_update_combat_hud()
	_abilities_popup.hide()

func _cast_self_area(spell: String, forward := Vector2.ZERO, level := 1) -> void:
	class_spell_effects.erase("Sanctuary")
	if forward == Vector2.ZERO:
		var locked := _selected_enemy(15.0 * FOOT)
		if is_instance_valid(locked): forward = _spell_direction(locked.global_position)
		if forward == Vector2.ZERO:
			var facing := player.global_transform.basis.z
			forward = Vector2(facing.x, facing.z).normalized()
	var targets:Array[CharacterBody3D]=[]
	for mob in enemies.mobs:
		var target:CharacterBody3D=mob.body
		if not enemies.target_is_alive(target):continue
		var offset:=target.global_position-player.global_position
		if absf(offset.y)>15.0*FOOT:continue
		if not CLASS_CASTING.in_self_area(spell,Vector2(offset.x,offset.z),forward,FOOT):continue
		if _line_blocked(player,target) or not _can_attack_target(target):continue
		targets.append(target)
	var strike:=CLASS_CASTING.strike_profile(_hero_class,player_character.get("scores",{}),spell,level,int(player_character.get("level",1)))
	strike["shared_damage"]=COMBAT.damage_roll(rng,strike)
	strike["half_damage_on_save"]=true
	var total:=0
	for target in targets:
		var result:Dictionary=enemies.damage_target(target,strike)
		total+=int(result.damage)
		if spell=="Thunderwave" and not bool(result.get("saved",true)) and enemies.target_is_alive(target):
			var away:=target.global_position-player.global_position
			away.y=0.0
			if away.length_squared()>0.001:target.move_and_collide(away.normalized()*(10.0*FOOT))
	_reveal_attack_noise()
	_show_combat_notice("%s: %d targets, %d damage" % [spell,targets.size(),total])

func try_shield_reaction(roll:Dictionary)->bool:
	if not auto_shield_armed or class_effect_active("Shield") or not bool(roll.get("hit",false)):return false
	if CLASS_CASTING.preferred_reaction(_reaction_priority, ["Shield"]) != "Shield": return false
	if int(roll.get("natural",0))==20 or int(roll.get("total",0))>=_current_player_ac()+5:return false
	if not _cast_blocker("Shield").is_empty():return false
	if _spend_casting_slot("Shield") == 0: return false
	player_actions=ACTIONS.spend(player_actions,"reaction")
	class_spell_effects["Shield"]=ACTIONS.ROUND_SECONDS
	_refresh_player_ac()
	_save_combat_status()
	return true

func class_effect_active(spell:String)->bool:
	return float(class_spell_effects.get(spell,0.0))>0.0 or str(player_concentration.get("spell",""))==spell

func _use_general_ability(name:String)->void:
	_abilities_popup.hide()
	if not _general_ability_available(name):
		_show_combat_notice(name+" unavailable")
		return
	match name:
		"Sustain Witch Bolt":
			_sustain_witch_bolt()
		"Retreat Dash":
			player_actions=ACTIONS.spend(player_actions,"bonus")
			player_actions["dash"]=ACTIONS.ROUND_SECONDS
			_show_combat_notice("Expeditious Retreat: bonus action Dash")
		"Inspect Magical Auras":
			_spend_primary_action()
			var auras:=_nearby_magic(true)
			_show_combat_notice("Visible magical auras: "+", ".join(auras) if not auras.is_empty() else "No visible magical auras")
		"Wake Sleeper":
			var sleeper:=_nearby_sleeper()
			if is_instance_valid(sleeper):
				_spend_primary_action()
				enemies.clear_target_condition(sleeper,"unconscious","Sleep")
				_show_combat_notice("Creature awakened")
		"War Priest":
			_attack_once(true)
		"Off-Hand Attack":
			_offhand_attack()
		"Second Wind":
			if not spend_rest_resource(SECOND_WIND_RESOURCE):return
			player_actions=ACTIONS.spend(player_actions,"bonus")
			var healing:=mini(rng.randi_range(1,10)+1,_effective_player_max_hp()-player_hp)
			player_hp+=healing
			_save_combat_status()
			_show_combat_notice("Second Wind restored %d HP" % healing)
		"Release Grapple":
			if is_instance_valid(enemies):
				enemies.clear_grapple_from_player(player_grappled_enemy)
			player_grappled_enemy=null
			_show_combat_notice("Grapple released")
		"Stand Up":
			player_stand_left=3.0
			_show_combat_notice("Standing up (3 seconds of movement)")
		"Dodge","Dash","Disengage":
			if class_effect_active("Witch Bolt"):end_concentration()
			player_actions=ACTIONS.begin(player_actions,name)
			_show_combat_notice(name+" active for six seconds")
		"Grapple","Shove","Knock Prone":
			var target:=_selected_enemy()
			if not is_instance_valid(target):
				return
			var success:bool=false
			if name=="Grapple":
				var gear:=INVENTORY.new()
				var free_hand:bool=gear.equipped_id("Main Hand")=="" or gear.equipped_id("Off Hand")==""
				success=enemies.player_grapple(target,_player_size(),free_hand,_guided_skill_bonus("Athletics"))
				if success:
					player_grappled_enemy=target
			else:
				success=enemies.player_shove(target,_player_size(),_guided_skill_bonus("Athletics"),name=="Knock Prone")
			_spend_primary_action()
			_show_combat_notice(name+(" succeeded" if success else " failed"))
		"Escape Grapple":
			var escaped:bool=false
			if is_instance_valid(player_grappled_by):
				escaped=enemies.player_escape_grapple(player_grappled_by,
					maxi(_player_skill_bonus("Athletics"),_player_skill_bonus("Acrobatics")))
			if escaped:
				clear_player_condition("grappled")
				player_grappled_by=null
			_spend_primary_action()
			_show_combat_notice("Escaped grapple" if escaped else "Escape failed")
		"Hide":
			var gear:=INVENTORY.new()
			var armor_disadvantage:bool=ARMOR.stealth_disadvantage(gear.equipped_id("Body"))
			var roll:Dictionary=STEALTH.hide(rng,_guided_skill_bonus("Stealth"),
				armor_disadvantage,str(player_character.get("race",""))=="Halfling")
			_spend_primary_action()
			player_hidden=true
			player_stealth_total=int(roll.total)
			if is_instance_valid(enemies):enemies.player_hides()
			_refresh_condition_icons()
			_show_combat_notice("Hide (Stealth %d%s)" % [player_stealth_total,
				", armor disadvantage" if armor_disadvantage else ""])
		"Search":
			_player_perception_search()
	_save_combat_status()
	_update_combat_hud()

func advance_wait(seconds:float)->void:
	# Explicit waiting advances world and rule timers, but not movements or source
	# animation playback. Rest-specific recharge belongs to Phase 4.
	var amount:float=maxf(0.0,seconds)
	if amount<=0.0:return
	world_clock.wait_seconds(amount)
	_advance_combat_status(amount)
	_shifter_tick(amount)
	var exhaustion:int=REST.advance_survival(rest_state,world_clock.elapsed,CORE.modifier(CHAR_PROFILE.score(player_character,"CON")),rng,false,CONDITIONS.exhaustion_level(player_conditions))
	if exhaustion>0:_gain_survival_exhaustion(exhaustion)
	if is_instance_valid(enemies):
		for mob in enemies.mobs:
			mob["attack_cooldown"]=maxf(0.0,float(mob.get("attack_cooldown",0.0))-amount)
			mob["actions"]=ACTIONS.tick(mob.get("actions",{}),amount)
			enemies.advance_spell_timers(mob,amount)
			mob["conditions"]=CONDITIONS.advance(mob.get("conditions",[]),amount)
			mob["conditions"]=CONDITIONS.resolve_repeat_saves(mob.get("conditions",[]),amount,enemies._mob_repeat_save.bind(mob))
	_persist_world_clock()
	_save_combat_status()
	_persist_rest_state()
	_update_world_lighting()

func _gain_survival_exhaustion(levels:int)->void:
	player_conditions=CONDITIONS.add_exhaustion(player_conditions,levels,"survival")
	if CONDITIONS.exhaustion_level(player_conditions)>=6:player_hp=0
	player_hp=mini(player_hp,_effective_player_max_hp())
	_refresh_condition_icons()
	_update_combat_hud()
	_save_combat_status()

func _build_rest_menu(layer:CanvasLayer)->void:
	_rest_popup=PopupPanel.new()
	_rest_popup.name="RestMenu"
	layer.add_child(_rest_popup)
	var container:=VBoxContainer.new()
	container.custom_minimum_size=Vector2(350,0)
	_rest_popup.add_child(container)
	var heading:=Label.new()
	heading.text="Rest and Recovery"
	heading.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	container.add_child(heading)
	_rest_details=Label.new()
	_rest_details.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	container.add_child(_rest_details)
	for entry in [["Short Rest (1 hour)","short"],["Long Rest (8 hours)","long"],["Elven Trance (4 hours)","trance"]]:
		var b:=Button.new()
		b.name="Rest_"+str(entry[1])
		b.text=str(entry[0])
		b.pressed.connect(_begin_rest.bind(str(entry[1])))
		container.add_child(b)
	_rest_hit_dice=Button.new()
	_rest_hit_dice.name="SpendHitDie"
	_rest_hit_dice.text="Spend Hit Die"
	_rest_hit_dice.pressed.connect(_spend_rest_hit_die)
	container.add_child(_rest_hit_dice)
	_rest_arcane_recovery=Button.new()
	_rest_arcane_recovery.name="ArcaneRecovery"
	_rest_arcane_recovery.text="Arcane Recovery (1 mana)"
	_rest_arcane_recovery.visible=false
	_rest_arcane_recovery.pressed.connect(_use_arcane_recovery)
	container.add_child(_rest_arcane_recovery)
	_rest_prepare_section=VBoxContainer.new()
	_rest_prepare_section.visible=false
	container.add_child(_rest_prepare_section)
	_rest_popup.popup_hide.connect(func():
		_rest_preparation_open=false
		_rest_prepare_section.hide())
	for entry in [["Eat ration","eat"],["Drink from waterskin","drink"]]:
		var b:=Button.new()
		b.name="Rest_"+str(entry[1])
		b.text=str(entry[0])
		b.pressed.connect(_consume_rest_supply.bind(str(entry[1])))
		container.add_child(b)
	var close:=Button.new()
	close.text="Close"
	close.pressed.connect(func():_rest_popup.hide())
	container.add_child(close)
	_rest_popup.popup_hide.connect(_sync_pc_mouse_mode)

func _rest_safe()->bool:
	if not is_instance_valid(player) or player_hp<1:return false
	if CONDITIONS.has_condition(player_conditions,"incapacitated") or CONDITIONS.has_condition(player_conditions,"unconscious"):return false
	if is_instance_valid(enemies) and enemies.nearest_target(player.global_position,REST_DANGER_RADIUS_METERS)!=null:return false
	return true

func _refresh_rest_menu(message:String="")->void:
	if not is_instance_valid(_rest_details):return
	var available:int=REST.available_dice(rest_state,_hero_class)
	_rest_details.text="%s\nHP %d/%d | Hit Dice %d/%d (d%d) | Exhaustion %d\nFood %.1f lb | Water %.1f gal\n%s" % [
		world_clock.formatted(),player_hp,_effective_player_max_hp(),available,
		int(rest_state.get("hit_dice",{}).get(_hero_class,1)),REST.hit_die(_hero_class),
		CONDITIONS.exhaustion_level(player_conditions),float(rest_state.get("food",0.0)),
		float(rest_state.get("water",0.0)),message]
	_rest_hit_dice.disabled=not _short_rest_in_progress or available<=0 or player_hp>=_effective_player_max_hp()
	_rest_arcane_recovery.visible=_hero_class=="Wizard" and bool(player_character.get("complete",false))
	_rest_arcane_recovery.disabled=not _short_rest_in_progress or not CLASS_CASTING.can_recover_arcane_slot(rest_state,world_clock.elapsed)
	var trance:Button=_rest_popup.find_child("Rest_trance",true,false)
	trance.visible=REST.can_trance(str(player_character.get("race","")),str(player_character.get("subrace","")))
	var food:Button=_rest_popup.find_child("Rest_eat",true,false)
	food.disabled=INVENTORY.new().count_of("ration")<1
	var drink:Button=_rest_popup.find_child("Rest_drink",true,false)
	drink.disabled=INVENTORY.new().count_of("waterskin")<1 or float(rest_state.get("water_storage",0.5))<=0.0

func _open_rest_menu()->void:
	_short_rest_in_progress=false
	_refresh_rest_menu()
	_rest_popup.popup_centered()
	_sync_pc_mouse_mode()

func _begin_rest(kind:String)->void:
	if not _rest_safe():
		_refresh_rest_menu("Cannot rest: enemies, danger, incapacity or 0 HP.")
		return
	var trance:bool=kind=="trance"
	if trance and not REST.can_trance(str(player_character.get("race","")),str(player_character.get("subrace",""))):
		_refresh_rest_menu("Trance unavailable for this race.")
		return
	var long_rest:bool=kind!="short"
	if long_rest and not REST.can_long_rest(rest_state,world_clock.elapsed):
		_refresh_rest_menu("Long rest recovery is available once per 24 game hours.")
		return
	if long_rest and not trance and INVENTORY.new().count_of("bedroll")<1:
		_refresh_rest_menu("A bedroll or bed is required for a long rest.")
		return
	_short_rest_in_progress=false
	_rest_preparation_open=false
	_rest_prepare_section.hide()
	var duration:float=REST.SHORT_SECONDS if not long_rest else REST.TRANCE_SECONDS if trance else REST.LONG_SECONDS
	var nourished:bool=float(rest_state.get("food",0.0))>=1.0 and float(rest_state.get("water",0.0))>=1.0
	advance_wait(duration)
	var report:String=""
	if long_rest:
		var result:Dictionary=REST.finish_long(rest_state,world_clock.elapsed,nourished,duration)
		if bool(result.get("recover_exhaustion",false)):
			player_conditions=CONDITIONS.recover_exhaustion(player_conditions)
		player_hp=_effective_player_max_hp()
		# No spell preparation step at a long rest. Eligible magic is
		# granted automatically by the shared class/race/level catalog.
		report="%s complete. HP restored; %d Hit Dice recovered." % ["Trance" if trance else "Long rest",int(result.get("hit_dice",0))]
	else:
		REST.finish_short(rest_state)
		_short_rest_in_progress=true
		report="Short rest complete. Spend individual Hit Dice below."
	if _is_shifter_monk():
		shifter_shift["uses"]=int(rest_state.get("resources",{}).get(SHIFTER_MONK.SHIFT_RESOURCE,{}).get("remaining",1))
		_update_shifter_status()
	_save_combat_status()
	_persist_rest_state()
	_refresh_condition_icons()
	_update_combat_hud()
	_refresh_rest_menu(report)

func _show_rest_preparation()->void:
	# Informational only: all class-eligible spells are available without
	# selection. Existing direct call sites cannot reopen the old checklist.
	_rest_preparation_open=false
	_rest_prepare_section.hide()
	_refresh_rest_menu("All eligible spells are always available.")

func _toggle_rest_preparation(_chosen:bool,_spell:String,_limit:int)->void:
	# Intentionally inert. Preparation has been removed from this ruleset.
	return

func _save_rest_preparation()->void:
	# Old UI callbacks must not write a restricted prepared_spells save list.
	_rest_preparation_open=false
	_rest_prepare_section.hide()

func _use_arcane_recovery()->void:
	if _hero_class!="Wizard" or not _short_rest_in_progress or not _rest_safe():return
	if not CLASS_CASTING.recover_arcane_slot(rest_state,world_clock.elapsed):return
	_persist_rest_state()
	_refresh_rest_menu("Arcane Recovery restored 1 mana.")

func _spend_rest_hit_die()->void:
	if not _short_rest_in_progress:return
	var result:Dictionary=REST.spend_die(rest_state,_hero_class,CORE.modifier(CHAR_PROFILE.score(player_character,"CON")),player_hp,_effective_player_max_hp(),rng)
	if bool(result.get("success",false)):
		player_hp=int(result.get("hp",player_hp))
		_refresh_rest_menu("Rolled %d + CON: %d healing (%d HP restored)." % [int(result.roll),int(result.rolled_healing),int(result.healing)])
		_persist_rest_state()
		_update_combat_hud()

func _consume_rest_supply(kind:String)->void:
	var bag:=INVENTORY.new()
	if kind=="eat":
		if not bag.remove_item("ration"):return
		REST.eat(rest_state,1.0)
		_refresh_rest_menu("Consumed one daily ration.")
	else:
		if bag.count_of("waterskin")<1 or float(rest_state.get("water_storage",0.5))<=0.0:return
		var quantity:float=float(rest_state.get("water_storage",0.5))
		REST.drink(rest_state,quantity)
		rest_state["water_storage"]=0.0
		_refresh_rest_menu("Drank %.1f gallon from waterskin. Refill support pending." % quantity)
	_persist_rest_state()

func register_rest_resource(id:String,maximum:int,recharge_type:String)->void:
	REST.register_resource(rest_state,id,maximum,recharge_type)
	_persist_rest_state()

func spend_rest_resource(id:String)->bool:
	if not REST.spend_resource(rest_state,id):return false
	_persist_rest_state()
	return true

func _spell_attack_bonus()->int:
	return rng.randi_range(1,4) if class_effect_active("Bless") else 0

func _spell_save_bonus()->int:
	if class_effect_active("Bless"):return rng.randi_range(1,4)
	if class_effect_active("Resistance"):
		# Capture the bonus before ending the one-use concentration spell.
		var bonus:=rng.randi_range(1,4)
		end_concentration()
		return bonus
	return 0

func _player_repeat_save(row:Dictionary)->bool:
	var ability:String=str(row.get("save_ability",""))
	if ability=="":return false
	var mods:Dictionary=CONDITIONS.saving_throw_modifiers(player_conditions,ability,
		str(player_character.get("race","")),str(player_character.get("subrace","")),
		row.get("tags",[]))
	if bool(mods.auto_fail):return false
	var roll:Dictionary=CORE.roll_d20(rng,
		CHAR_PROFILE.saving_throw_bonus(player_character,_hero_class,ability)+_spell_save_bonus(),
		bool(mods.advantage) or (str(row.get("id","")) in ["charmed","frightened"] and _protected_effect_source(str(row.get("source","")))),bool(mods.disadvantage),str(player_character.get("race",""))=="Halfling")
	return int(roll.total)>=int(row.get("save_dc",0))

func _advance_combat_status(dt:float)->void:
	player_conditions=CONDITIONS.advance(player_conditions,dt)
	player_conditions=CONDITIONS.resolve_repeat_saves(player_conditions,dt,_player_repeat_save)
	var old_shield:=class_effect_active("Shield")
	var spell_armor_before:=class_effect_active("Shield of Faith") or class_effect_active("Mage Armor")
	player_actions=ACTIONS.tick(player_actions,dt)
	if _is_shifter_monk() and float(player_actions.get("action",0.0))<=0.0:monk_bonus_ready=false
	_advance_grease(dt)
	if float(player_actions.get("action",0.0))<=0.0:last_action_spell_level=-1
	if float(player_actions.get("bonus",0.0))<=0.0:last_bonus_was_spell=false
	for spell in class_spell_effects.keys():
		var left:=float(class_spell_effects[spell])-dt
		if left<=0.0:
			class_spell_effects.erase(spell)
			if spell=="False Life":player_temp_hp=0
		else:class_spell_effects[spell]=left
	offhand_followup_left=maxf(0.0,offhand_followup_left-dt)
	war_priest_followup_left=maxf(0.0,war_priest_followup_left-dt)
	attack=float(player_actions.get("action",0.0))
	if CONDITIONS.ends_concentration(player_conditions) and not player_concentration.is_empty():
		player_concentration.clear()
	if not player_concentration.is_empty():
		var duration:float=float(player_concentration.get("remaining",-1.0))
		if duration>=0.0:
			duration-=dt
			if duration<=0.0:
				player_concentration.clear()
			else:
				player_concentration["remaining"]=duration
	if class_effect_active("Witch Bolt") and not _witch_bolt_connected():end_concentration()
	_sync_fog_cloud_visual()
	_sync_spell_light()
	_scan_detect_magic(dt)
	if old_shield!=class_effect_active("Shield") or spell_armor_before != (class_effect_active("Shield of Faith") or class_effect_active("Mage Armor")):
		_refresh_player_ac()
	if player_stand_left>0.0:
		player_stand_left=maxf(0.0,player_stand_left-dt)
		if player_stand_left==0.0:
			player_conditions=CONDITIONS.remove_condition(player_conditions,"prone")
	_combat_save_elapsed+=dt
	_status_refresh_elapsed+=dt
	if _combat_save_elapsed>=5.0:
		_combat_save_elapsed=0.0
		_save_combat_status()
	if _status_refresh_elapsed>=1.0:
		_status_refresh_elapsed=0.0
		_refresh_condition_icons()

func _exit_tree() -> void:
	INVENTORY.test_room_mode=false
	_persist_world_clock()
	_save_combat_status()
	BOOT_DIAGNOSTICS.mark_clean_return()
	if get_tree() != null: get_tree().paused = false

func toggle_inventory(tab: String = "") -> void:
	if is_instance_valid(inventory_panel) and tab != "":
		inventory_panel._select_tab(tab)
		return
	if is_instance_valid(inventory_panel):
		_inventory_closed()
		return
	if is_instance_valid(menu_panel): menu_panel.hide()
	stick = Vector2.ZERO
	hud.set_process_input(false)
	hud.visible = false
	var overlay:Control=preload("res://minimal_inventory_screen.tscn").instantiate() if pc_mode else preload("res://inventory_screen.tscn").instantiate()
	overlay.process_mode = Node.PROCESS_MODE_ALWAYS
	if pc_mode:overlay.testing_branch_room=testing_branch_room
	inventory_panel = overlay
	hud.get_parent().add_child(overlay)
	if pc_mode:overlay.set_hud_state(hud)
	overlay.equipment_changed.connect(_on_equipment_changed)
	overlay.set_model(str(player_character.get("origin_id","")) if _is_predefined_origin() else MODELS[model_index])
	overlay.set_goblin_kills(quest_goblin_kills)
	overlay.set_character_summary(_character_sheet_summary())
	if pc_mode:
		overlay.set_action_data(_action_definitions(),str(action_preferences.owner),active_combat_action)
		overlay.action_selected.connect(_select_combat_action)
		overlay.shortcut_assigned.connect(func(_id:String,_digit:int):_update_active_attack_display())
		overlay.casting_mode_changed.connect(func(_id:String,_mode:String):_update_active_attack_display())
	if tab != "": overlay._select_tab(tab)
	overlay.closed.connect(_inventory_closed)
	_sync_pc_mouse_mode()
	get_tree().paused = true

func _open_pc_corpse_loot(corpse:Node3D,item:Dictionary)->void:
	# The reference is visual only. List the corpse's actual weapon and
	# rolled component, not the example sword, armor, gold and potions.
	var drops:Array[Dictionary]=[]
	var weapon_id:String=str(item.get("id",""))
	var component_id:String=str(item.get("component",""))
	if weapon_id!="":
		drops.append({"id":weapon_id,"count":1,"variant":int(item.get("variant",0)),
			"enhancement":int(item.get("enhancement",0))})
	if component_id!="":drops.append({"id":component_id,"count":1})
	var kind:String=str(item.get("kind","Corpse"))
	var title:String=kind if kind=="Dropped Weapon" or kind.ends_with("Corpse") else kind+" Corpse"
	var panel:Control=preload("res://corpse_loot_screen.gd").new()
	panel.name="CorpseLootScreen"
	panel.configure(title,drops)
	panel.process_mode=Node.PROCESS_MODE_ALWAYS
	hud.get_parent().add_child(panel)
	loot_dialog=panel
	_loot_hud_previous_z=hud.z_index
	# The mockup preserves the clock and the four-action HUD over black.
	hud.z_index=10
	hud.set_process_input(false)
	panel.closed.connect(func():panel.hide())
	panel.take_all.connect(func():
		# Transfer only verified real drops, retaining the corpse on failure.
		if not is_instance_valid(corpse) or enemies.corpse_weapon(corpse).is_empty():
			panel.set_error("This corpse is no longer available")
			return
		var gear=INVENTORY.new()
		if not gear.add_item(weapon_id,int(item.get("variant",0)),int(item.get("enhancement",0))):
			panel.set_error("Inventory could not store the weapon")
			return
		if enemies.claim_corpse_weapon(corpse):
			if component_id!="":gear.add_item(component_id)
			_show_combat_notice("Looted "+str(gear.detail(weapon_id).get("name",weapon_id)))
			panel.hide()
		else:
			# Existing transfer path saves weapon before consuming corpse.
			# Claim should be stable while the world is paused.
			panel.set_error("Could not claim the corpse; check inventory"))
	panel.visibility_changed.connect(func():
		if panel.visible:return
		if loot_dialog==panel:loot_dialog=null
		hud.z_index=_loot_hud_previous_z
		hud.set_process_input(true)
		get_tree().paused=false
		panel.queue_free()
		_sync_pc_mouse_mode())
	get_tree().paused=true
	_sync_pc_mouse_mode()

func _search_nearest_corpse() -> void:
	if not is_instance_valid(enemies) or not is_instance_valid(player):return
	if is_instance_valid(loot_dialog):return
	var corpse:Node3D=enemies.nearest_corpse(player.global_position)
	if not is_instance_valid(corpse):
		_show_combat_notice("No searchable corpse nearby")
		return
	var item:Dictionary=enemies.corpse_weapon(corpse)
	if item.is_empty():return
	if pc_mode:
		_open_pc_corpse_loot(corpse,item)
		return
	# Android keeps its existing compact loot confirmation and controls.
	var id:=str(item.id)
	var details:Dictionary=INVENTORY.new().detail(id)
	var item_name:=str(details.get("name",id))+(" +%d" % int(item.get("enhancement",0)) if int(item.get("enhancement",0))>0 else "")
	var component:=str(item.get("component",""))
	if component!="":
		item_name+=" and "+str(INVENTORY.new().detail(component).get("name",component))
	var dialog:=ConfirmationDialog.new()
	dialog.name="CorpseLootDialog"
	dialog.title="Search Corpse"
	dialog.dialog_text="Found: %s\nTake the loot?" % item_name
	dialog.ok_button_text="Take Loot"
	dialog.process_mode=Node.PROCESS_MODE_ALWAYS
	add_child(dialog)
	loot_dialog=dialog
	dialog.confirmed.connect(func():
		# Save first; consume the corpse's loot only on successful transfer.
		var gear=INVENTORY.new()
		if gear.add_item(id,int(item.variant),int(item.get("enhancement",0))):
			if enemies.claim_corpse_weapon(corpse):
				if component!="":gear.add_item(component)
				_show_combat_notice("Looted " + item_name)
		else:
			_show_combat_notice("Inventory could not store the weapon")
	)
	dialog.visibility_changed.connect(func():
		if not dialog.visible:
			get_tree().paused=false
			if loot_dialog==dialog:loot_dialog=null
			dialog.queue_free()
			_sync_pc_mouse_mode()
	)
	dialog.popup_centered(Vector2i(440,200))
	get_tree().paused=true
	_sync_pc_mouse_mode()

func _open_pc_advanced_options()->void:
	if not pc_mode or not is_instance_valid(_pc_pause):return
	# Preserve existing Rest, Wait, terrain sliders and update controls in a
	# secondary PC settings route; they never clutter the approved pause view.
	_pc_pause.close_pause()
	get_tree().paused=false
	menu_panel.show()
	_sync_pc_mouse_mode()

func _set_pause_visible(open:bool)->void:
	if pc_mode and is_instance_valid(_pc_pause):
		if open:
			menu_panel.hide()
			_pc_pause.open_pause()
		else:
			_pc_pause.close_pause()
		get_tree().paused=open
	else:
		menu_panel.visible=open
	stick=Vector2.ZERO
	_sync_pc_mouse_mode()

func _unhandled_key(event: InputEvent) -> void:
	if not pc_mode or not (event is InputEventKey): return
	var key := event as InputEventKey
	if not key.pressed or key.echo: return
	if key.keycode == KEY_ESCAPE:
		if is_instance_valid(inventory_panel):
			toggle_inventory()
		elif not is_instance_valid(loot_dialog):
			hud_action("Menu")
	elif key.keycode == KEY_I:
		toggle_inventory()
	elif key.keycode == KEY_Q:
		if not testing_branch_room:toggle_inventory("Quest")
	elif is_instance_valid(inventory_panel) or menu_panel.visible or (is_instance_valid(_pc_pause) and _pc_pause.visible):
		return
	elif key.keycode in [KEY_0,KEY_1,KEY_2,KEY_3,KEY_4,KEY_5,KEY_6,KEY_7,KEY_8,KEY_9]:
		var digit:int=key.keycode-KEY_0
		var chosen:String=action_preferences.action_for(digit)
		if chosen!="":
			_select_combat_action(chosen)
			get_viewport().set_input_as_handled()
	elif key.keycode == KEY_E:
		_search_nearest_corpse()
	elif key.keycode == KEY_SPACE:
		action("Jump")
	elif key.keycode == KEY_C:
		hud_action("Crouch")
	elif key.keycode == KEY_V:
		set_first_person(not first_person)
	elif key.keycode == KEY_TAB:
		hud_action("Lock")
	elif key.keycode == KEY_F:
		hud_action("A")

func _unhandled_input(event: InputEvent) -> void:
	if pending_ground_spell!="":
		if event is InputEventMouseMotion or event is InputEventScreenDrag:
			_move_spell_preview(event.position)
			get_viewport().set_input_as_handled()
			return
		if event is InputEventMouseButton and event.pressed:
			if event.button_index==MOUSE_BUTTON_RIGHT:_cancel_ground_spell()
			elif event.button_index==MOUSE_BUTTON_LEFT:_aim_ground_spell(event.position)
			get_viewport().set_input_as_handled()
			return
		if event is InputEventScreenTouch and event.pressed:
			_aim_ground_spell(event.position)
			get_viewport().set_input_as_handled()
			return
		if event is InputEventKey and event.pressed and event.keycode==KEY_ESCAPE:
			_cancel_ground_spell()
			get_viewport().set_input_as_handled()
			return
	if not pc_mode: return
	if event is InputEventKey:
		_unhandled_key(event)
		return
	if event is InputEventMouseButton:
		var mouse := event as InputEventMouseButton
		if mouse.pressed and not menu_panel.visible and not is_instance_valid(inventory_panel) and mouse.button_index in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN]:
			var increment := -0.5 if mouse.button_index==MOUSE_BUTTON_WHEEL_UP else 0.5
			if first_person:
				camera_fov = clampf(camera_fov + increment*4.0,55.0,95.0)
				camera.fov = camera_fov
			else:
				pc_camera_distance = clampf(pc_camera_distance+increment,2.0,15.0)
			_save_camera_preferences()
			get_viewport().set_input_as_handled()
			return
		if mouse.button_index == MOUSE_BUTTON_LEFT and mouse.pressed and not menu_panel.visible and not is_instance_valid(inventory_panel):
			_execute_active_action()
	elif event is InputEventMouseMotion and mouse_looking:
		camera_yaw -= event.relative.x * MOUSE_SENSITIVITY
		camera_pitch = clampf(camera_pitch+event.relative.y*MOUSE_SENSITIVITY,deg_to_rad(-75),deg_to_rad(85))
		get_viewport().set_input_as_handled()

func _camera_character_height()->float:
	# Keep the existing adjustable-body path unchanged for original creator
	# characters. Only predefined source avatars bypass those appearance scales.
	if not is_instance_valid(player):return 1.70
	var collider:=player.get_node_or_null("CollisionShape3D") as CollisionShape3D
	var capsule:=collider.shape as CapsuleShape3D if collider!=null else null
	var fallback:float=capsule.height if capsule!=null else 1.70
	if not _is_predefined_origin():
		return fallback
	var visual:=player.get_node_or_null("CharacterVisual") as Node3D
	if visual==null:return fallback
	# The original supplied 28-bone rig is the authority for character size.
	# Bone names and rest poses are never changed. Head is used over hair/hat,
	# staff and equipment meshes so accessories cannot elevate the camera.
	var skeleton:=visual.find_child("Skeleton3D",true,false) as Skeleton3D
	if skeleton!=null:
		for name in ["mixamorig_Head","mixamorig_HeadTop_End","Head"]:
			var index:int=skeleton.find_bone(name)
			if index>=0:
				var head:Vector3=player.to_local(skeleton.to_global(skeleton.get_bone_global_pose(index).origin))
				if is_finite(head.y) and head.y>0.30 and head.y<3.50:
					return head.y+0.12
	# A conservative fallback only if the source head bone is unavailable:
	# the visible original skinned geometry, excluding child equipment meshes.
	var top:float=0.0
	for node in visual.find_children("*","MeshInstance3D",true,false):
		var instance:=node as MeshInstance3D
		if instance==null or instance.skin==null:continue
		for corner in 8:
			var bound:Vector3=player.to_local(instance.to_global(instance.get_aabb().get_endpoint(corner)))
			top=maxf(top,bound.y)
	if top>0.30 and top<3.50:return top
	return fallback

func _camera_eye_height()->float:
	if not is_instance_valid(player):return 1.57
	if _is_predefined_origin():
		# Eyes are slightly below the original head-top / head joint.
		return clampf(_camera_character_height()-0.10,0.38,2.7)
	return 1.57*APPEARANCE.body_scale(APPEARANCE.settings()).y

func _camera_third_person_focus_height()->float:
	if _is_predefined_origin():
		# Shoulder / upper-torso framing; eyes are used for first person only.
		return clampf(_camera_character_height()*0.68,0.28,2.0)
	return _camera_eye_height()

func _save_camera_preferences() -> void:
	var preferences := get_node_or_null("/root/DesktopFullscreen")
	if preferences != null:
		preferences.save_camera(first_person,camera_angle,camera_ortho_size,pc_camera_distance,camera_fov)

func set_first_person(enabled: bool) -> void:
	first_person = enabled
	_save_camera_preferences()
	camera.projection = Camera3D.PROJECTION_PERSPECTIVE if enabled or pc_mode else Camera3D.PROJECTION_ORTHOGONAL
	# Originals are restored when returning to third person. Character rigs,
	# textures and animation resources are never altered on disk.
	for entry in first_person_meshes:
		if is_instance_valid(entry.instance):
			(entry.instance as MeshInstance3D).mesh = entry.original
	if not enabled: return
	if not first_person_meshes.is_empty():
		for entry in first_person_meshes:
			if is_instance_valid(entry.instance):
				(entry.instance as MeshInstance3D).mesh = entry.filtered
		return
	var model := player.get_node_or_null("CharacterVisual")
	if model == null: return
	for child in model.find_children("*","MeshInstance3D",true,false):
		var instance := child as MeshInstance3D
		if instance == null or instance.mesh == null: continue
		var source_mesh := instance.mesh as ArrayMesh
		if source_mesh == null: continue
		var truncated := _first_person_body_mesh(source_mesh)
		if truncated == null: continue
		first_person_meshes.append({"instance":instance,"original":instance.mesh,"filtered":truncated})
		instance.mesh = truncated

func _first_person_body_mesh(original: ArrayMesh) -> ArrayMesh:
	# Both human models use one skinned mesh, so hiding a separate Head
	# MeshInstance would also hide the chest, legs and feet. Keep skinned
	# surfaces intact except triangles in the head/face above 1.43m.
	var result := ArrayMesh.new()
	for surface in original.get_surface_count():
		if original.surface_get_primitive_type(surface) != Mesh.PRIMITIVE_TRIANGLES: return null
		var arrays := original.surface_get_arrays(surface)
		var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		var indexes: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
		if indexes.is_empty(): return null
		var kept := PackedInt32Array()
		for i in range(0,indexes.size(),3):
			if i+2>=indexes.size(): break
			var a: int = indexes[i]
			var b: int = indexes[i+1]
			var c: int = indexes[i+2]
			if points[a].y < 1.43 and points[b].y < 1.43 and points[c].y < 1.43:
				kept.append_array(PackedInt32Array([a,b,c]))
		arrays[Mesh.ARRAY_INDEX] = kept
		result.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
		result.surface_set_material(surface,original.surface_get_material(surface))
	return result

func _action_definitions()->Array[Dictionary]:
	return ACTION_CATALOG.build(_hero_class,player_character,player_weapon_item)

func _action_record(id:String)->Dictionary:
	for entry in _action_definitions():
		if str(entry.get("id",""))==id:return entry
	return {}

func _update_active_attack_display()->void:
	if not is_instance_valid(hud):return
	var weapon_id:String=player_weapon_item if active_combat_action=="Weapon Attack" else ""
	hud.set_primary_action(active_combat_action,weapon_id)

func _select_combat_action(id:String)->void:
	if _action_record(id).is_empty():return
	if is_instance_valid(targeting_overlay):_cancel_combat_targeting()
	active_combat_action=id
	if action_preferences!=null:action_preferences.select(id)
	_update_active_attack_display()
	_show_combat_notice("Selected: "+id)

func _cast_sacred_flame_at(target:CharacterBody3D)->void:
	if not is_instance_valid(target) or not is_instance_valid(enemies) or not enemies.target_is_alive(target):
		_show_combat_notice("Sacred Flame: no living target")
		return
	var reach:float=float(CLASS_CASTING.SPELLS.detail("Sacred Flame").get("range",60))*FOOT
	if enemies.flat_distance(player.global_position,target.global_position)>reach:
		_show_combat_notice("Sacred Flame: target outside 60 feet")
		return
	if not _player_can_see(target):
		_show_combat_notice("Sacred Flame: target out of sight")
		return
	var previous:CharacterBody3D=locked_target
	locked_target=target
	_cast_class_spell("Sacred Flame")
	# Lock-on off must not leave a persistent invisible lock.
	if not lock_enabled:
		locked_target=previous if enemies.target_is_alive(previous) else null

func _play_sacred_flame_cast_animation()->void:
	var visual:Node=player.get_node_or_null("CharacterVisual")
	if not is_instance_valid(visual):return
	var animator:AnimationPlayer=visual.get_node_or_null("SharedHumanoidAnimations") as AnimationPlayer
	if not is_instance_valid(animator) or not animator.has_animation("Cast_RangedWeakOneHanded_01_Standard"):
		push_warning("Supplied ranged cast clip unavailable on player rig; Sacred Flame gameplay remains active")
		return
	var layer:AnimationTree=visual.get_node_or_null(LAYERED.NODE_NAME) as AnimationTree
	if is_instance_valid(layer):
		LAYERED.attack(layer,"Cast_RangedWeakOneHanded_01_Standard",1.0)
	else:
		animator.play("Cast_RangedWeakOneHanded_01_Standard")

func _play_sacred_flame_visual(target:CharacterBody3D,saved:bool,damage:int=0,cast_number:int=0)->void:
	if not is_instance_valid(target):return
	var effect:Node3D=SACRED_FLAME_VFX.new()
	effect.name="SacredFlameVFX_%d" % cast_number
	# Configure the damage/save result BEFORE _ready builds the 3D label,
	# colors and audio. Otherwise the first frame can display -0 RADIANT.
	effect.configure(target,saved,damage)
	add_child(effect)

func _execute_active_action()->void:
	if not pc_mode:
		action("Attack")
		return
	if is_instance_valid(targeting_overlay) or is_instance_valid(inventory_panel) or menu_panel.visible:return
	var data:Dictionary=_action_record(active_combat_action)
	if data.is_empty():
		_show_combat_notice("Select an available action")
		return
	var mode:String=action_preferences.mode_for(active_combat_action) if action_preferences!=null else "Instant"
	var kind:String=str(data.get("kind",""))
	var targeted:bool=kind=="weapon" or (kind=="spell" and (str(data.get("target",""))=="enemy" or bool(data.get("area",false))))
	if mode in ["Hold","Tactical"] and targeted:
		_begin_combat_targeting(active_combat_action,mode,data)
	else:
		_execute_action_direct(active_combat_action)

func _execute_action_direct(id:String)->void:
	var data:Dictionary=_action_record(id)
	if data.is_empty():return
	match str(data.get("kind","")):
		"weapon":
			_attack_once()
		"monk":
			_shift_command(id)
		"general":
			_use_general_ability(id)
		"spell":
			var detail:Dictionary=CLASS_CASTING.SPELLS.detail(id)
			if CLASS_CASTING.is_ground_spell(id):
				# Instant AoE lands at the currently locked/nearest target,
				# never at a guessed position if none is visible.
				var target:CharacterBody3D=_selected_enemy(float(detail.get("range",0))*FOOT)
				if not is_instance_valid(target):
					_show_combat_notice("No visible target in range")
					return
				pending_ground_spell=id
				_aim_ground_spell(Vector2.ZERO,target.global_position)
			elif id in ["Burning Hands","Thunderwave"]:
				var target:CharacterBody3D=_selected_enemy(15.0*FOOT)
				var direction:=_spell_direction(target.global_position) if is_instance_valid(target) else Vector2.ZERO
				_cast_class_spell(id,"",direction)
			elif id in ["Shield","Magic Missile","Bane","Acid Splash","Create or Destroy Water","Thaumaturgy","Chromatic Orb","Command"]:
				# Reuse existing resolver/choice dialogs rather than bypassing
				# spell-specific mechanics or material requirements.
				_dispatch_book_spell(id)
			elif id=="Sacred Flame":
				var reach:float=float(detail.get("range",60))*FOOT
				var target:CharacterBody3D=_selected_enemy(reach)
				if not is_instance_valid(target):
					_show_combat_notice("Sacred Flame: aim at an enemy within 60 feet")
					return
				_cast_sacred_flame_at(target)
			else:
				_cast_class_spell(id)

func _begin_combat_targeting(id:String,mode:String,record:Dictionary)->void:
	if not pc_mode or is_instance_valid(targeting_overlay) or not is_instance_valid(camera):return
	var range_text:String=str(record.get("Range/Area","60 ft."))
	var max_range:float=60.0
	if record.get("kind","")=="weapon":
		max_range=_player_attack_range()/FOOT
	elif str(record.get("kind",""))=="spell":
		max_range=float(CLASS_CASTING.SPELLS.detail(id).get("range",60))
	if max_range<=0.0:return
	if id=="Sacred Flame":
		var blocker:String=_cast_blocker(id)
		# Out-of-range without an automatic target is permitted when the
		# player explicitly chooses a target during Hold or Tactical.
		if not blocker.is_empty() and blocker!="No visible target in range":
			_show_combat_notice(blocker)
			return
	target_action=id
	target_mode=mode
	tactical_camera_restore=camera.global_transform
	tactical_camera_projection=camera.projection
	targeting_overlay=TARGETING.new()
	targeting_overlay.name="CombatTargeting"
	targeting_overlay.process_mode=Node.PROCESS_MODE_ALWAYS
	hud.get_parent().add_child(targeting_overlay)
	targeting_overlay.begin(self,id,mode,max_range,bool(record.get("area",false)))
	targeting_overlay.confirmed.connect(_confirm_combat_targeting)
	targeting_overlay.cancelled.connect(_cancel_combat_targeting)
	if mode=="Tactical":
		camera.projection=Camera3D.PROJECTION_PERSPECTIVE
		camera.position=player.global_position+Vector3(0,25.0,1.3)
		camera.look_at(player.global_position,Vector3.UP)
	get_tree().paused=true
	if DisplayServer.get_name()!="headless":Input.mouse_mode=Input.MOUSE_MODE_VISIBLE

func _finish_combat_targeting()->void:
	var ui:Control=targeting_overlay
	targeting_overlay=null
	target_mode=""
	target_action=""
	if is_instance_valid(ui):ui.queue_free()
	get_tree().paused=false
	if is_instance_valid(camera):
		camera.projection=tactical_camera_projection
		camera.global_transform=tactical_camera_restore
	_sync_pc_mouse_mode()

func _cancel_combat_targeting()->void:
	if not is_instance_valid(targeting_overlay):return
	_finish_combat_targeting()
	_show_combat_notice("Targeting cancelled; no action spent")

func _confirm_combat_targeting(enemy:CharacterBody3D,point:Vector3)->void:
	var id:String=target_action
	var record:Dictionary=_action_record(id)
	var kind:String=str(record.get("kind",""))
	var ground_spell:bool=bool(record.get("area",false))
	var range_m:float=_player_attack_range() if kind=="weapon" else float(CLASS_CASTING.SPELLS.detail(id).get("range",0))*FOOT
	var valid:bool=false
	if ground_spell:
		valid=point is Vector3 and player.global_position.distance_to(point)<=range_m
	else:
		valid=is_instance_valid(enemy) and enemies.target_is_alive(enemy) and enemies.flat_distance(player.global_position,enemy.global_position)<=range_m and _player_can_see(enemy)
		if valid and id!="Sacred Flame":valid=not _line_blocked(player,enemy)
	if not valid:
		_show_combat_notice("Select a valid target in range")
		return
	_finish_combat_targeting()
	if is_instance_valid(enemy):locked_target=enemy
	if id=="Sacred Flame" and is_instance_valid(enemy):
		# Preserve the selected creature for this resolution even if lock-on
		# is disabled; no nearest-enemy substitution during confirmation.
		_cast_sacred_flame_at(enemy)
		return
	if ground_spell and id in ["Sleep","Grease","Fog Cloud"]:
		pending_ground_spell=id
		_aim_ground_spell(Vector2.ZERO,point)
	elif ground_spell and id in ["Burning Hands","Thunderwave"]:
		_cast_class_spell(id,"",_spell_direction(point))
	else:
		_execute_action_direct(id)

func hud_action(name: String):
	if name=="Mute":
		ForestLoading.toggle_mute()
		return
	if is_instance_valid(inventory_panel): return
	if (menu_panel.visible or (is_instance_valid(_pc_pause) and _pc_pause.visible)) and name != "Menu": return
	if name=="Sacred Flame" and testing_branch_room:
		_execute_active_action()
		return
	if name == "Menu":
		_set_pause_visible(not (_pc_pause.visible if pc_mode and is_instance_valid(_pc_pause) else menu_panel.visible))
	elif name == "Attack": _execute_active_action()
	elif name == "Active Attack": _execute_active_action()
	elif name == "Abilities":
		if pending_ground_spell!="":_cancel_ground_spell()
		_open_general_abilities()
	elif name == "Racial": _open_racial_abilities()
	elif name == "Speed": _apply_gameplay_speed(world_clock.speed%3+1)
	elif name == "Lock":
		lock_enabled = not lock_enabled
		if not lock_enabled:
			locked_target = null
		_refresh_target()
		hud.toggles["Lock"] = lock_enabled
		hud.queue_redraw()
	elif name == "A" or name == "Attack Mode":
		auto_attack_enabled = not auto_attack_enabled
		hud.toggles["A"] = auto_attack_enabled
		hud.toggles["Attack Mode"] = auto_attack_enabled
		hud.queue_redraw()
	elif name == "Jump": action("Jump")
	elif name == "Crouch":
		sneaking = not sneaking
		hud.toggles["Crouch"] = sneaking
		hud.queue_redraw()
	elif name == "Loot": _search_nearest_corpse()
	elif name == "Inventory": toggle_inventory()
	elif name == "Pause":
		_set_pause_visible(true)
	else:
		var notice := AcceptDialog.new()
		notice.dialog_text = name + " is not yet migrated."
		hud.add_child(notice)
		notice.confirmed.connect(notice.queue_free)
		notice.canceled.connect(notice.queue_free)
		notice.popup_centered()

func play_imported_animation(state: String) -> void:
	if player_hp<=0:return
	if _is_predefined_origin():
		if not is_instance_valid(origin_source_anim):return
		var attack_clip:=_original_predefined_attack()
		if state=="attack":
			if origin_source_anim.has_animation(attack_clip):origin_source_anim.play(attack_clip)
			return
		# Keep the existing world/camera/action cadence. Reuse ONLY source clips.
		if origin_source_anim.assigned_animation==attack_clip and origin_source_anim.is_playing():return
		if state=="idle":
			var idle_clip:String="origin_retarget/Idle_03" if _is_predefined_gnome() else "runtime_idle/Idle_03" if _is_shifter_monk() else "Idle_03"
			if not origin_source_anim.has_animation(idle_clip):
				push_error("STOP: Compatible original source idle unavailable: "+idle_clip)
				return
			if origin_source_anim.assigned_animation!=idle_clip or not origin_source_anim.is_playing():
				origin_source_anim.play(idle_clip)
			return
		var clip:="Running" if state=="run" else "Walking"
		if origin_source_anim.has_animation(clip) and (origin_source_anim.assigned_animation!=clip or not origin_source_anim.is_playing()):
			origin_source_anim.play(clip)
		return
	var visual := player.get_node_or_null("CharacterVisual")
	if visual == null: return
	var animator := visual.get_node_or_null("SharedHumanoidAnimations") as AnimationPlayer
	if animator == null: animator = SHARED.attach(visual)
	if animator == null: return
	var clip:String=""
	match state:
		"run":clip="Running"
		"walk":clip=SHARED.gameplay_walk_clip(MODELS[model_index])
		"sneak":clip="Movement_Sneak_01_Standard"
		"jump":clip="Movement_Jump_01_Standard"
		"ritual":clip="Cast_Self_01_Standard"
		"attack":
			clip=WEAPONS.attack_clip(player_weapon_item)
			if clip=="" or not animator.has_animation(clip):
				clip="Attack_MeleeOneHanded_01_Standard" if MODELS[model_index]=="female_goblin" else "Attack_MeleeTwoHanded_01_OverheadSmash"
		_:clip=WEAPONS.idle_clip(player_weapon_item)
	if not animator.has_animation(clip) and state=="idle":clip="Idle"
	if not animator.has_animation(clip): return
	var resource := animator.get_animation(clip)
	# Do not force source attacks into a half-second window. The existing
	# six-second action cycle and 2x/3x cooldown reduction are independent
	# of the authored animation speed (and remain interruptible).
	var speed:float=resource.length / 0.65 if state == "jump" else 1.0
	speed*=WEAPONS.animation_rate(visual,player_weapon_item,clip)
	# Idle/walk animation may be requested 60 times a second. Saved profile
	# reads and 66/82-bone grip remapping need only run on a clip change.
	if clip != _last_fitted_clip or player_weapon_item != _last_fitted_weapon:
		WEAPONS.apply_fit(visual,clip)
		_last_fitted_clip = clip
		_last_fitted_weapon = player_weapon_item
	var layered:=visual.get_node_or_null(LAYERED.NODE_NAME) as AnimationTree
	if layered!=null:
		if state in ["attack", "ritual"]:
			LAYERED.attack(layered,clip,speed)
		else:
			LAYERED.locomote(layered,clip,speed)
		return
	animator.speed_scale=speed
	if animator.assigned_animation == clip and animator.is_playing(): return
	animator.play(clip)
func toggle_angle():
	camera_angle = 75.0 if camera_angle == 60.0 else 60.0
	_save_camera_preferences()
	angle_button.text = "Camera: %d┬░" % int(camera_angle)
func action(title: String):
	if title == "Attack" and not _extended_cast.is_empty(): return
	if title == "Run": running = not running
	elif title == "Turn": yaw += PI/4
	elif title == "Jump":
		if jump_cooldown <= 0.0 and player.is_on_floor() and CONDITIONS.can_move(player_conditions) and player_stand_left<=0.0:
			jump_cooldown = TEST_JUMP_COOLDOWN_SECONDS
			jump_animation_left = 0.65
			empowered_jump_in_flight=class_effect_active("Jump")
			player.velocity.y=JUMP_VELOCITY*(sqrt(3.0) if empowered_jump_in_flight else 1.0)
	elif title == "Attack":
		_attack_once()

func _player_reaction_attack(target:CharacterBody3D)->void:
	if not _auto_opportunity_armed or CLASS_CASTING.preferred_reaction(_reaction_priority, ["Opportunity Attack"]) != "Opportunity Attack": return
	if not is_instance_valid(enemies) or not enemies.target_is_alive(target):return
	if not ACTIONS.available(player_actions,player_conditions,"reaction"):return
	if CONDITIONS.has_condition(player_conditions,"blinded"):return
	var properties:Array=WEAPON_STATS.data(player_weapon_item).get("properties",[])
	if properties.has("ammunition") or player_weapon_item in ["dart","net"]:return
	var info:Dictionary=enemies.get_target_stats(target)
	if str(info.get("conditions","")).contains("Invisible"):return
	for charm in CONDITIONS.sources(player_conditions,"charmed"):
		if str(charm.get("source",""))=="enemy:%d" % target.get_instance_id():return
	player_actions=ACTIONS.spend(player_actions,"reaction")
	var strike:Dictionary=_player_attack_profile()
	strike["conditions"]=player_conditions
	strike["attack_bonus"]=int(strike.get("attack_bonus",0))+_spell_attack_bonus()
	_apply_true_strike(target,strike)
	class_spell_effects.erase("Sanctuary")
	enemies.damage_target(target,strike)
	if jump_animation_left<=0.0:play_imported_animation("attack")
	_show_combat_notice("Opportunity attack used reaction")

func _on_enemy_grappled(attacker:CharacterBody3D)->void:
	player_grappled_by=attacker

func _on_enemy_grapple_ended(attacker:CharacterBody3D)->void:
	clear_player_condition("grappled","enemy:%d" % attacker.get_instance_id())
	if player_grappled_by==attacker:player_grappled_by=null

func _on_enemy_attack(kind: String, hit: bool, damage: int, attack_name: String, attacker_position:Vector3=Vector3.INF) -> void:
	if player_hp <= 0: return
	if hit:
		if damage>0 and is_instance_valid(damage_feedback) and is_instance_valid(player) and is_instance_valid(camera):
			var source:Vector3=attacker_position if attacker_position.is_finite() else player.global_position
			damage_feedback.indicate(source,player.global_position,camera.global_transform.basis)
		if damage>0:player_conditions=CONDITIONS.remove_condition(player_conditions,"unconscious","Sleep")
		var remaining:int=damage
		if player_temp_hp>0:
			var absorbed:int=mini(player_temp_hp,remaining)
			player_temp_hp-=absorbed
			remaining-=absorbed
			if _is_shifter_monk() and bool(shifter_shift.get("active",false)):
				shifter_shift["temp_hp"]=player_temp_hp
				_update_shifter_status()
		player_hp = maxi(0,player_hp-remaining)
		if damage>0 and not player_concentration.is_empty():
			var con_bonus:int=CHAR_PROFILE.saving_throw_bonus(player_character,_hero_class,"CON")
			# Resistance cannot protect the concentration keeping itself active.
			if class_effect_active("Bless"):con_bonus+=rng.randi_range(1,4)
			var focus_save:Dictionary=ACTIONS.concentration_save(rng,damage,con_bonus,player_conditions,
				str(player_character.get("race","")),str(player_character.get("subrace","")))
			if not bool(focus_save.get("success",false)):
				player_concentration.clear()
				_refresh_player_ac()
				_show_combat_notice("Concentration lost (CON DC %d)" % int(focus_save.dc))
		_save_combat_status()
		if player_hp==0:
			player_conditions.clear()
			player_concentration.clear()
			player_actions=ACTIONS.initial()
			_save_combat_status()
		_show_combat_notice("%s %s: -%d HP" % [kind, attack_name, damage])
		if player_hp == 0:
			var dead_visual:=player.get_node_or_null("CharacterVisual") as Node3D
			if is_instance_valid(dead_visual):
				var dead_layer:=dead_visual.get_node_or_null(LAYERED.NODE_NAME) as AnimationTree
				if dead_layer!=null:dead_layer.active=false
				var dead_anim:=dead_visual.get_node_or_null("SharedHumanoidAnimations") as AnimationPlayer
				if dead_anim!=null:dead_anim.stop()
				DEATH.play(dead_visual)
			_show_combat_notice("DEFEATED - return to the main menu")
	else:
		_show_combat_notice("%s missed you" % kind)
	_update_combat_hud()

func _show_combat_notice(message: String) -> void:
	combat_notice = message
	combat_notice_left = 1.6
	_update_combat_hud()

func _refresh_target() -> void:
	if not is_instance_valid(enemies): return
	if not lock_enabled:
		locked_target = null
	else:
		if not enemies.target_is_alive(locked_target) or enemies.flat_distance(
			player.global_position, locked_target.global_position) > AUTO_LOCK_RANGE*1.5:
			locked_target = _nearest_visible_target(AUTO_LOCK_RANGE)
		if is_instance_valid(locked_target) and not _player_can_see(locked_target):locked_target=_nearest_visible_target(AUTO_LOCK_RANGE)
	if is_instance_valid(target_marker):
		target_marker.visible = is_instance_valid(locked_target)
		if is_instance_valid(locked_target):
			var info: Dictionary = enemies.get_target_stats(locked_target)
			target_marker.global_position = locked_target.global_position + Vector3(0,1.8,0)
			if not info.is_empty():
				target_marker.text = "LOCK  %s  %d/%d HP" % [
					str(info.kind),int(info.hp),int(info.max_hp)]

func _offhand_weapon()->String:
	var gear=INVENTORY.new()
	var main:Dictionary=WEAPON_STATS.data(gear.equipped_id("Main Hand"))
	var off_id:String=gear.equipped_id("Off Hand")
	var off:Dictionary=WEAPON_STATS.data(off_id)
	for weapon in [main,off]:
		var properties:Array=weapon.get("properties",[])
		if not properties.has("light") or properties.has("ammunition"):return ""
	return off_id

func _offhand_attack()->void:
	var target:=_selected_enemy()
	if not is_instance_valid(target) or _line_blocked(player,target) or not _can_attack_target(target):return
	var strike:=_player_attack_profile("Off Hand")
	if enemies.flat_distance(player.global_position,target.global_position)>maxf(AUTO_ATTACK_RANGE,float(strike.get("reach_ft",5))*FOOT):
		_show_combat_notice("Target out of melee range")
		return
	player_actions=ACTIONS.spend(player_actions,"bonus")
	offhand_followup_left=0.0
	if jump_animation_left<=0.0:play_imported_animation("attack")
	_resolve_player_strike(target,strike)

func _player_attack_profile(slot:String="Main Hand")->Dictionary:
	if _shifter_martial_eligible() and slot=="Main Hand" and INVENTORY.new().equipped_id("Main Hand")=="":
		return SHIFTER_MONK.attack(player_character.get("scores",{}),1,false)
	var gear=INVENTORY.new()
	var id:String=gear.equipped_id(slot)
	var rules:Dictionary=WEAPON_STATS.data(id)
	if rules.is_empty():return COMBAT.TEST_PLAYER.duplicate()
	var race:String=str(player_character.get("race",""))
	var subrace:String=str(player_character.get("subrace",""))
	var strength_mod:int=CORE.modifier(CHAR_PROFILE.score(player_character,"STR")) if bool(player_character.get("complete",false)) else CORE.modifier(int(gear.strength))
	var dexterity_mod:int=CORE.modifier(CHAR_PROFILE.score(player_character,"DEX")) if bool(player_character.get("complete",false)) else 0
	var ability:int=strength_mod
	if _shifter_martial_eligible():ability=maxi(strength_mod,dexterity_mod)
	if (rules.properties as Array).has("finesse"):
		ability=maxi(strength_mod,dexterity_mod)
	if (rules.properties as Array).has("ammunition"):
		ability=dexterity_mod
	var chosen:Array=player_character.get("choices",{}).get("weapons",[])
	var style:=_fighter_style()
	var properties:Array=rules.properties
	var off_hand:String=gear.equipped_id("Off Hand")
	var melee:=not properties.has("ammunition") and id!="net" and id!="dart"
	var two_handed:=properties.has("two-handed") or (style=="Great Weapon Fighting" and off_hand=="" and properties.has("versatile"))
	var result:Dictionary=WEAPON_STATS.attack_profile(id,ability,CORE.proficiency_bonus(1),
		WEAPON_STATS.is_proficient(id,_hero_class,race,subrace,chosen),gear.equipped_enhancement(slot),two_handed)
	if slot=="Off Hand" and style!="Two-Weapon Fighting" and ability>0:
		result["damage_bonus"]=int(result.damage_bonus)-ability
	if style=="Archery" and not melee:
		result["attack_bonus"]=int(result.attack_bonus)+2
	if melee and style=="Dueling" and not two_handed and (off_hand=="" or off_hand=="shield"):
		result["damage_bonus"]=int(result.damage_bonus)+2
	if melee and style=="Great Weapon Fighting" and two_handed and off_hand=="":
		result["reroll_low_weapon_dice"]=true
	if bool(player_character.get("complete",false)):
		result["halfling_lucky"]=race=="Halfling"
		var small_heavy:bool=str(player_racial_profile.get("size","Medium"))=="Small" and (rules.properties as Array).has("heavy")
		var nonproficient_armor:bool=not ARMOR.proficient(gear.equipped_id("Body"),gear.equipped_id("Off Hand")=="shield",_hero_class,player_racial_profile.get("armors",[]))
		result["disadvantage"]=small_heavy or nonproficient_armor
	return result

func _player_attack_range()->float:
	# Called each physics frame during auto-attack; avoid loading inventory saves.
	var rules:Dictionary=WEAPON_STATS.data(player_weapon_item)
	var properties:Array=rules.get("properties",[])
	if properties.has("ammunition") or player_weapon_item=="dart":
		return float(rules.get("range_long",0))*FOOT
	return maxf(AUTO_ATTACK_RANGE,float(rules.get("reach_ft",5))*FOOT)

func _reveal_attack_noise()->void:
	# A swing with no target is still an audible action and ends hiding.
	player_hidden=false
	player_stealth_total=-1
	if is_instance_valid(enemies):enemies.register_player_noise("attack")
	_refresh_condition_icons()

func _attack_once(war_priest:bool=false) -> void:
	if player_hp<=0:return
	if war_priest:
		if not _war_priest_available():return
	elif not ACTIONS.available(player_actions,player_conditions):
		return
	else:
		# A regular swing still consumes an action even without a target.
		_spend_primary_action()
		if _hero_class=="Cleric" and not WEAPON_STATS.data(player_weapon_item).is_empty():
			war_priest_followup_left=float(player_actions.action)
	attack=float(player_actions.action)
	punch_left=1.0 if MODELS[model_index]=="female_goblin" else 0.5
	if jump_animation_left<=0.0:play_imported_animation("attack")
	if not is_instance_valid(enemies):
		_reveal_attack_noise()
		return
	var target: CharacterBody3D = locked_target if enemies.target_is_alive(locked_target) else null
	if target == null:
		target = _nearest_visible_target(_player_attack_range()) if auto_attack_enabled else enemies.nearest_target(player.global_position,_player_attack_range())
	if not is_instance_valid(target):
		_reveal_attack_noise()
		return
	var horizontal_distance: float = enemies.flat_distance(player.global_position,target.global_position)
	var reach:=_player_attack_range()
	if _line_blocked(player,target):
		_show_combat_notice("Target behind solid cover")
		_reveal_attack_noise()
		return
	if horizontal_distance > reach:
		_show_combat_notice("Target out of weapon range")
		_reveal_attack_noise()
		return
	var facing := target.global_position-player.global_position
	facing.y = 0.0
	if facing.length_squared() > 0.001:
		player.rotation.y = atan2(facing.x,facing.z)
	var weapon_rules:Dictionary=WEAPON_STATS.data(player_weapon_item)
	if not weapon_rules.is_empty() and (weapon_rules.properties as Array).has("two-handed") and INVENTORY.new().equipped_id("Off Hand")!="":
		_show_combat_notice("This weapon requires two free hands")
		_reveal_attack_noise()
		return
	if not weapon_rules.is_empty() and player_weapon_item=="net":
		_show_combat_notice("Net special attack not yet implemented")
		_reveal_attack_noise()
		return
	if not _can_attack_target(target):
		_reveal_attack_noise()
		return
	var strike:Dictionary=_player_attack_profile()
	if (weapon_rules.get("properties",[]) as Array).has("ammunition") or player_weapon_item=="dart":
		var gear=INVENTORY.new()
		var dart:=player_weapon_item=="dart"
		var ammo:="dart" if dart else WEAPON_STATS.ammunition_for(player_weapon_item)
		if not dart and not (weapon_rules.properties as Array).has("two-handed") and gear.equipped_id("Off Hand")!="":
			_show_combat_notice("A free hand is needed to load this weapon")
			return
		if not gear.remove_item(ammo):
			_show_combat_notice("Out of ammunition")
			return
		if dart and gear.count_of("dart")==0:
			gear.equipped.erase("Main Hand")
			gear.equipped_variants.erase("Main Hand")
			gear.equipped_enhancements.erase("Main Hand")
			gear._save()
			_on_equipment_changed("Main Hand","")
		var adjacent:=_has_adjacent_ranged_threat()
		strike["melee"]=false
		strike["disadvantage"]=bool(strike.get("disadvantage",false)) or horizontal_distance>float(weapon_rules.range_normal)*FOOT or adjacent
	elif not war_priest:
		offhand_followup_weapon=_offhand_weapon()
		offhand_followup_left=float(player_actions.action) if offhand_followup_weapon!="" else 0.0
	if war_priest:
		if not spend_rest_resource(CLASS_CASTING.WAR_PRIEST):return
		player_actions=ACTIONS.spend(player_actions,"bonus")
		war_priest_followup_left=0.0
		_save_combat_status()
	if _shifter_martial_eligible() and not war_priest and player_weapon_item=="":
		monk_bonus_ready=true
	_resolve_player_strike(target,strike)

func _has_adjacent_ranged_threat()->bool:
	for mob in enemies.mobs:
		var body:CharacterBody3D=mob.body
		if is_instance_valid(body) and enemies.target_is_alive(body) and enemies.flat_distance(player.global_position,body.global_position)<=5.0*FOOT and CONDITIONS.can_act(mob.get("conditions",[])) and enemies.mob_can_see_player(mob):
			return true
	return false
func _can_attack_target(target:CharacterBody3D)->bool:
	for charm in CONDITIONS.sources(player_conditions,"charmed"):
		if str(charm.get("source",""))=="enemy:%d" % target.get_instance_id():
			_show_combat_notice("Cannot attack the creature charming you")
			return false
	return true

func _apply_true_strike(target:CharacterBody3D,strike:Dictionary)->void:
	if not class_effect_active("True Strike") or not is_instance_valid(true_strike_target) or target!=true_strike_target:return
	var left:=float(player_concentration.get("remaining",0.0))
	if left<=0.0 or left>ACTIONS.ROUND_SECONDS:return
	strike["advantage"]=true
	true_strike_target=null
	end_concentration()

func _spend_primary_action()->void:
	if class_effect_active("Witch Bolt"):end_concentration()
	player_actions=ACTIONS.spend(player_actions)

func _witch_bolt_connected()->bool:
	return class_effect_active("Witch Bolt") and enemies.target_is_alive(witch_bolt_target) and player.global_position.distance_to(witch_bolt_target.global_position)<=30.0*FOOT and not _line_blocked(player,witch_bolt_target)

func _sustain_witch_bolt()->void:
	if not _witch_bolt_connected() or not ACTIONS.available(player_actions,player_conditions):return
	player_actions=ACTIONS.spend(player_actions)
	last_action_spell_level=-1
	var strike:Dictionary={"automatic_hit":true,"shared_damage":rng.randi_range(1,12),"attack_type":"lightning","melee":false}
	var result:Dictionary=enemies.damage_target(witch_bolt_target,strike)
	if bool(result.get("defeated",false)):end_concentration()
	_reveal_attack_noise()
	_show_combat_notice("Witch Bolt dealt %d lightning damage" % int(result.damage))
	_save_combat_status()

func _resolve_player_strike(target:CharacterBody3D,strike:Dictionary)->bool:
	if str(strike.get("saving_throw",""))=="":
		strike["attack_bonus"]=int(strike.get("attack_bonus",0))+_spell_attack_bonus()
		_apply_true_strike(target,strike)
	class_spell_effects.erase("Sanctuary")
	if not strike.has("saving_throw") and class_effect_active("Divine Favor") and strike.has("attack_type"):
		strike["divine_favor"]=true
	strike["conditions"]=player_conditions
	strike["advantage"]=bool(strike.get("advantage",false)) or not enemies.mob_can_see_player(enemies.mob_for_target(target))
	strike["disadvantage"]=bool(strike.get("disadvantage",false)) or not _player_can_see(target) or LIGHTING.sunlight_disadvantage(player_racial_profile,_sunlight_at(player.global_position),_sunlight_at(target.global_position))
	var result:Dictionary=enemies.damage_target(target,strike)
	_reveal_attack_noise()
	if not bool(result.get("valid",false)):return false
	if not bool(result.get("hit",false)):
		_show_combat_notice("Miss: %s (AC %d)" % [str(result.kind),
			int(enemies.get_target_stats(target).get("ac",0))])
	elif bool(result.get("defeated",false)):
		_show_combat_notice("Defeated %s" % str(result.kind))
	else:
		_show_combat_notice("Hit %s for %d (%d HP left)" % [
			str(result.kind),int(result.damage),int(result.remaining_hp)])
	_refresh_target()
	return bool(result.hit)

func _apply_gameplay_speed(rate:int)->void:
	world_clock.set_speed(rate)
	if is_instance_valid(_pc_pause):_pc_pause.set_speed(world_clock.speed)
	_persist_world_clock()
	if is_instance_valid(_speed_selector):_speed_selector.select(world_clock.speed-1)
	if is_instance_valid(hud):
		hud.gameplay_speed=world_clock.speed
		hud.queue_redraw()
	_update_world_clock_label()

func _simulation_blocked()->bool:
	return _gameplay_started_once and not _simulation_active()

func _simulation_active()->bool:
	return _gameplay_active and not ForestLoading.visible and not is_instance_valid(inventory_panel) and not is_instance_valid(loot_dialog) and not menu_panel.visible and not (is_instance_valid(_pc_pause) and _pc_pause.visible) and not (is_instance_valid(_rest_popup) and _rest_popup.visible) and not get_tree().paused

func _nearest_visible_target(max_distance:float)->CharacterBody3D:
	if not is_instance_valid(enemies) or not is_instance_valid(player):return null
	var nearest:CharacterBody3D
	var shortest:float=max_distance
	for mob in enemies.mobs:
		var target:CharacterBody3D=mob.get("body",null)
		if not is_instance_valid(target) or not enemies.target_is_alive(target):continue
		var distance:float=enemies.flat_distance(player.global_position,target.global_position)
		if distance<shortest and _player_can_see(target):
			shortest=distance
			nearest=target
	return nearest

func _refresh_enemy_visibility()->void:
	if not is_instance_valid(enemies):return
	for mob in enemies.mobs:
		var target:CharacterBody3D=mob.get("body",null)
		if is_instance_valid(target):target.visible=_player_can_see(target)

func _update_world_clock_label()->void:
	var parts:PackedStringArray=world_clock.formatted().split(" ")
	if is_instance_valid(hud) and parts.size()>=4:
		var clock_value:String=str(parts[2])
		if clock_value.split(":")[0].length()==1:clock_value="0"+clock_value
		var display_value:String=clock_value+" "+str(parts[3])
		if hud.clock_text!=display_value:
			hud.clock_text=display_value
			hud.queue_redraw()
	if is_instance_valid(_world_time_label):
		_world_time_label.text="%s   %dx" % [world_clock.formatted(),world_clock.speed]

func _update_world_lighting()->void:
	if combat_arena_mode:return
	var hour:float=world_clock.hour()
	if is_instance_valid(_sun):
		_sun.light_energy=LIGHTING.visual_energy(hour)
	if is_instance_valid(_world_environment):
		var brightness:float=LIGHTING.visual_energy(hour)
		_world_environment.environment.ambient_light_energy=0.13+0.57*brightness
		_world_environment.environment.background_color=Color("#07101e").lerp(Color("#a5b8c2"),brightness)
	# Cheap fullscreen grayscale when viewing real darkness with Darkvision.
	# No extra shadow maps or full-resolution postprocess materials on Android.
	var darkvision_active:bool=is_instance_valid(player) and LIGHTING.racial_range_ft(player_racial_profile)>0.0 and _light_at(player.global_position)==LIGHTING.DARK
	_world_environment.environment.adjustment_enabled=darkvision_active
	_world_environment.environment.adjustment_saturation=0.0 if darkvision_active else 1.0
	_last_darkvision_visual=darkvision_active
	if is_instance_valid(_sunlight_indicator):
		_sunlight_indicator.visible=not pc_mode and is_instance_valid(player) and LIGHTING.sunlight_disadvantage(player_racial_profile,_sunlight_at(player.global_position),false)
	_update_world_clock_label()

func _cover_at(position:Vector3)->String:
	# Read deterministic source placements, rather than inspecting/rendering
	# thousands of source meshes or enabling GPU shadowmaps on Android.
	var coord:Vector2i=_scenery_chunk_at(position)
	for dx in [-1,0,1]:
		for dz in [-1,0,1]:
			var key:Vector2i=coord+Vector2i(dx,dz)
			for job in chunk_jobs.get(key,[]):
				if str(job.get("kind",""))!="tree":continue
				var location:Vector3=job.get("position",Vector3.ZERO)
				var radius:float=1.75*float(job.get("scale",1.0))
				if Vector2(position.x-location.x,position.z-location.z).length_squared()<=radius*radius:
					return "canopy"
	return "open"

func register_light_source(kind:String,position:Vector3,direction:Vector3=Vector3.FORWARD)->int:
	var source:Dictionary=LIGHTING.source(kind,position,direction)
	if source.is_empty():return -1
	_light_sources.append(source)
	return _light_sources.size()-1

func unregister_light_source(index:int)->void:
	if index>=0 and index<_light_sources.size():_light_sources[index]={}

func _sync_spell_light()->void:
	if not class_effect_active("Light"):
		if is_instance_valid(spell_light):
			spell_light.queue_free()
			spell_light=null
			unregister_light_source(spell_light_source)
			spell_light_source=-1
		return
	if not is_instance_valid(player):return
	var position:=player.global_position+Vector3.UP*1.25
	if not is_instance_valid(spell_light):
		spell_light=OmniLight3D.new()
		spell_light.omni_range=40.0*FOOT
		spell_light.light_energy=1.15
		spell_light.shadow_enabled=false
		add_child(spell_light)
		if spell_light_source<0:
			spell_light_source=register_light_source("Light",position)
		else:
			_light_sources[spell_light_source]=LIGHTING.source("Light",position)
	spell_light.global_position=position
	if spell_light_source>=0:_light_sources[spell_light_source]["position"]=position

func _illumination_blocked(origin:Vector3,target:Vector3,exclude_player:bool=false)->bool:
	var ray:=PhysicsRayQueryParameters3D.create(origin+Vector3.UP*0.4,target+Vector3.UP*0.4)
	if exclude_player and is_instance_valid(player):ray.exclude=[player.get_rid()]
	return not get_world_3d().direct_space_state.intersect_ray(ray).is_empty()

func _light_at(position:Vector3)->int:
	var reachable:Array=[]
	for source in _light_sources:
		if not source is Dictionary or (source as Dictionary).is_empty():continue
		var origin:Vector3=source.get("position",Vector3.ZERO)
		var length_ft:float=Vector2(origin.x-position.x,origin.z-position.z).length()/FOOT
		if length_ft>float(source.get("bright_ft",0.0))+float(source.get("dim_ft",0.0)):continue
		if not _illumination_blocked(origin,position,str(source.get("kind",""))=="Light"):reachable.append(source)
	return LIGHTING.local_light(LIGHTING.ambient(world_clock.hour()),_cover_at(position),reachable,position)

func _sunlight_at(position:Vector3)->bool:
	return LIGHTING.direct_sun(world_clock.hour(),_cover_at(position),_weather)

func _line_blocked(observer:CharacterBody3D,target:CharacterBody3D)->bool:
	if not is_instance_valid(observer) or not is_instance_valid(target):return true
	var origin:Vector3=observer.global_position+Vector3.UP*1.2
	var destination:Vector3=target.global_position+Vector3.UP*1.2
	var query:=PhysicsRayQueryParameters3D.create(origin,destination)
	query.exclude=[observer.get_rid(),target.get_rid()]
	return not get_world_3d().direct_space_state.intersect_ray(query).is_empty()

func _player_can_see(target:CharacterBody3D)->bool:
	if not is_instance_valid(target) or not is_instance_valid(player):return false
	var distance_ft:float=enemies.flat_distance(player.global_position,target.global_position)/FOOT
	var blocked:bool=_line_blocked(player,target) or fog_obscures(player.global_position+Vector3.UP,target.global_position+Vector3.UP)
	var mob:Dictionary=enemies.mob_for_target(target)
	if CONDITIONS.has_condition(mob.get("conditions",[]),"invisible"):return false
	var target_light:int=_light_at(target.global_position)
	if not LIGHTING.visible(target_light,distance_ft,player_racial_profile,blocked):return false
	if bool(mob.get("hidden",false)) and not bool(mob.get("spotted_by_player",false)):
		var natural:bool=_cover_at(target.global_position)=="canopy"
		var traits:Array=mob.get("racial_profile",{}).get("traits",[])
		if not STEALTH.can_hide(true,target_light,natural,traits.has("mask_of_the_wild")):
			mob["spotted_by_player"]=true
		elif not STEALTH.notice_hidden(int(mob.get("stealth_total",0)),_player_passive_perception()):
			return false
	return true

func _update_combat_hud() -> void:
	if not is_instance_valid(hud): return
	var value := "HP %d/%d%s   AC %d" % [
		player_hp,_effective_player_max_hp(),(" +%d" % player_temp_hp if player_temp_hp>0 else ""),_current_player_ac()]
	if auto_attack_enabled: value += "   AUTO"
	if lock_enabled: value += "   LOCK"
	if player_hidden: value += "   HIDDEN"
	if pc_mode:
		var hp_value:int=_effective_player_max_hp()
		# The level-one pool has the same 2-point numeric budget pending the
		# global multi-level mana conversion in the subsequent combat overhaul.
		var mana_max:int=2 if _hero_class in ["Cleric","Wizard"] else 0
		var mana_now:int=CLASS_CASTING.remaining(rest_state,CLASS_CASTING.FIRST_LEVEL_SLOTS) if mana_max>0 else 0
		if testing_branch_room and rest_state.get("resources",{}).get(CLASS_CASTING.FIRST_LEVEL_SLOTS,{}).is_empty():
			mana_now=2
		var primary:int=1 if ACTIONS.available(player_actions,player_conditions,"action") else 0
		var bonus:int=1 if ACTIONS.available(player_actions,player_conditions,"bonus") else 0
		if hud.hp_current!=player_hp or hud.hp_max!=hp_value or hud.mana_current!=mana_now or hud.mana_max!=mana_max or hud.action_count!=primary or hud.bonus_count!=bonus:
			hud.hp_current=player_hp
			hud.hp_max=hp_value
			hud.mana_current=mana_now
			hud.mana_max=mana_max
			hud.action_count=primary
			hud.bonus_count=bonus
			hud.queue_redraw()
	if hud.combat_status != value or hud.combat_notice != combat_notice:
		hud.combat_status = value
		hud.combat_notice = combat_notice
		hud.queue_redraw()

func _physics_process(dt):
	var active:bool=_simulation_active()
	var time_delta:float=world_clock.advance(dt,active)
	if is_instance_valid(enemies):enemies.gameplay_speed=world_clock.speed if active else 0
	if time_delta>0.0:
		var exhaustion:int=REST.advance_survival(rest_state,world_clock.elapsed,CORE.modifier(CHAR_PROFILE.score(player_character,"CON")),rng,false,CONDITIONS.exhaustion_level(player_conditions))
		if exhaustion>0:_gain_survival_exhaustion(exhaustion)
		_clock_save_elapsed+=dt
		_light_update_elapsed+=dt
		if _light_update_elapsed>=0.25:
			_light_update_elapsed=0.0
			_update_world_clock_label()
			_update_world_lighting()
		if _clock_save_elapsed>=5.0:
			_clock_save_elapsed=0.0
			_persist_world_clock()
			_persist_rest_state()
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
	_advance_combat_status(time_delta)
	_shifter_tick(time_delta)
	_advance_extended_cast(time_delta)
	var input_stick := stick
	if pc_mode:
		input_stick = Vector2(float(Input.is_key_pressed(KEY_D))-float(Input.is_key_pressed(KEY_A)),
			float(Input.is_key_pressed(KEY_S))-float(Input.is_key_pressed(KEY_W))).limit_length()
	if player_hp<=0 or is_instance_valid(inventory_panel) or (is_instance_valid(menu_panel) and menu_panel.visible):
		input_stick = Vector2.ZERO
	var direction := Vector3(input_stick.x,0,input_stick.y).rotated(Vector3.UP,camera_yaw if pc_mode else yaw)
	var stick_running := Input.is_key_pressed(KEY_SHIFT) if pc_mode else stick.length() >= RUN_STICK_THRESHOLD
	var is_running := (running or stick_running) and not sneaking and not CONDITIONS.has_condition(player_conditions,"prone")
	var vertical := player.velocity.y
	if player.is_on_floor() and vertical<=0.0:empowered_jump_in_flight=false
	var speed_multiplier := SNEAK_SPEED_FACTOR if sneaking and not CONDITIONS.has_condition(player_conditions,"prone") else 2.0 if is_running else 1.0
	var speed_ft:int=int(player_racial_profile.get("speed_ft",30))-player_speed_penalty_ft
	if class_effect_active("Longstrider"):speed_ft+=10
	var walking_speed:float=float(speed_ft)*FOOT/6.0
	walking_speed*=grease_movement_factor(player.global_position)
	walking_speed*=CONDITIONS.movement_factor(player_conditions,player_actions,CONDITIONS.has_condition(player_conditions,"prone"))
	if is_instance_valid(player_grappled_enemy):
		walking_speed*=ACTIONS.dragged_speed_factor(_player_size(),str(enemies.get_target_stats(player_grappled_enemy).get("size","Medium")))
	if player_stand_left>0.0:walking_speed=0.0
	# Frightened creatures cannot voluntarily approach the particular source.
	if CONDITIONS.has_condition(player_conditions,"frightened") and is_instance_valid(enemies):
		for fear in CONDITIONS.sources(player_conditions,"frightened"):
			var source_id:String=str(fear.get("source",""))
			if not source_id.begins_with("enemy:"):continue
			for mob in enemies.mobs:
				var creature:CharacterBody3D=mob.get("body",null)
				if not is_instance_valid(creature) or str(creature.get_instance_id())!=source_id.trim_prefix("enemy:"):continue
				var towards:Vector3=creature.global_position-player.global_position
				towards.y=0.0
				if direction.dot(towards)>0.0:direction=Vector3.ZERO
	if empowered_jump_in_flight:speed_multiplier*=sqrt(3.0)
	player.velocity.x = direction.x * walking_speed * speed_multiplier
	player.velocity.z = direction.z * walking_speed * speed_multiplier
	player.velocity.y = -0.5 if player.is_on_floor() and vertical <= 0.0 else vertical - 9.8*dt
	var before_step:Vector3=player.global_position
	player.move_and_slide()
	if is_instance_valid(enemies) and time_delta>0.0:
		_footstep_noise_elapsed+=dt
		if direction.length_squared()>0.02 and _footstep_noise_elapsed>=0.7:
			_footstep_noise_elapsed=0.0
			enemies.register_player_noise("sneak" if sneaking else "run" if is_running else "walk")
	if is_instance_valid(enemies):
		enemies.resolve_player_movement(before_step,player.global_position,
			float(player_actions.get("disengage",0.0))>0.0)
	if is_instance_valid(player_grappled_enemy) and is_instance_valid(enemies):
		var gap:Vector3=player.global_position-player_grappled_enemy.global_position
		gap.y=0.0
		if gap.length()>4.5*FOOT:
			player_grappled_enemy.move_and_collide(gap.normalized()*(gap.length()-4.5*FOOT))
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
	var look_at_target := is_instance_valid(locked_target) and lock_enabled
	if look_at_target:
		var facing := locked_target.global_position-player.global_position
		facing.y=0.0
		if facing.length_squared()>0.001:
			player.rotation.y=atan2(facing.x,facing.z)
	elif pc_mode and first_person:
		player.rotation.y = camera_yaw + PI
	elif direction.length() > 0.1:
		player.rotation.y = atan2(direction.x,direction.z)
	if jump_animation_left > 0.0:
		play_imported_animation("jump")
		jump_animation_left = maxf(0.0, jump_animation_left - dt)
	else:
		# The Attack OneShot is filtered to the upper bones; legs continue
		# the current walk/run/sneak/idle animation without interruption.
		play_imported_animation("sneak" if sneaking else "run" if is_running and direction.length() > 0.1 else "walk" if direction.length() > 0.1 else "idle")
	if punch_left>0.0:
		punch_left=maxf(0.0,punch_left-dt)
	# Advance only the attack-overlay lifetime; the AnimationTree itself
	# continues the full locomotion clip on the lower-body bones.
	var visual:Node=player.get_node_or_null("CharacterVisual")
	if visual!=null:
		var layered:=visual.get_node_or_null(LAYERED.NODE_NAME) as AnimationTree
		if layered!=null:LAYERED.step(layered,dt)
	if pc_mode:
		camera.v_offset = 0.0
		camera.h_offset = 0.0
		var cam_eye:=player.position+Vector3.UP*_camera_eye_height()
		var cam_focus:=player.position+Vector3.UP*_camera_third_person_focus_height()
		var orbit := Vector3(0,0,pc_camera_distance).rotated(Vector3.RIGHT,-camera_pitch).rotated(Vector3.UP,camera_yaw)
		# First-person eye height follows the current source model's original
		# head bone. Third-person orbit follows upper torso rather than a fixed
		# human-size appearance setting, preserving distance, pitch and yaw.
		camera.position = cam_eye - Vector3(0,0,0.30).rotated(Vector3.UP,camera_yaw) if first_person else cam_focus + orbit
		camera.rotation = Vector3(-camera_pitch,camera_yaw,0)
	else:
		var pitch := deg_to_rad(camera_angle)
		camera.position = player.position + Vector3(0,20*sin(pitch),20*cos(pitch)).rotated(Vector3.UP,yaw)
		camera.rotation = Vector3(-pitch,yaw,0)
	# Landscape gameplay stays centered, like desktop. The translucent mobile
	# controls occupy only the bottom edge rather than a portrait-height footer.
	if not pc_mode:
		camera.v_offset = 0.0
		camera.h_offset = 0.0
	if class_effect_active("Harmless Tremor"):
		camera.v_offset=0.018*sin(float(class_spell_effects["Harmless Tremor"])*14.0)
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
	player_speed_penalty_ft=0
	if not bool(player_character.get("complete",false)):return
	var equipment=INVENTORY.new()
	player_speed_penalty_ft=ARMOR.heavy_speed_penalty(equipment.equipped_id("Body"),CHAR_PROFILE.score(player_character,"STR"),str(player_character.get("race","")))

func _current_player_ac()->int:
	return player_cached_ac

func _refresh_player_ac()->void:
	player_cached_ac=int(COMBAT.TEST_PLAYER.ac)
	if not bool(player_character.get("complete",false)):return
	var equipment=INVENTORY.new()
	var body_id:String=equipment.equipped_id("Body")
	var defense:int=1 if _fighter_style()=="Defense" and not ARMOR.data(body_id).is_empty() else 0
	player_cached_ac=ARMOR.ac(body_id,equipment.equipped_id("Off Hand")=="shield",
		CHAR_PROFILE.score(player_character,"DEX"),
		equipment.equipped_enhancement("Body"),equipment.equipped_enhancement("Off Hand"),defense)
	if _is_shifter_monk():
		var unarmored:=SHIFTER_MONK.unarmored_ac(player_character.get("scores",{}),body_id,equipment.equipped_id("Off Hand")=="shield")
		if unarmored>=0:player_cached_ac=unarmored
	if class_effect_active("Mage Armor") and ARMOR.data(body_id).is_empty():player_cached_ac+=3
	if class_effect_active("Shield of Faith"):player_cached_ac+=2
	if class_effect_active("Shield"):player_cached_ac+=5
	if is_instance_valid(enemies):enemies.player_ac=player_cached_ac

func _character_sheet_summary()->Dictionary:
	var result:Dictionary={"HP":player_hp,"MaxHP":player_max_hp,"TempHP":player_temp_hp,
		"AC":_current_player_ac(),"Level":1,"Class":_hero_class,
		"Passive Perception":_player_passive_perception(),
		"Hit Dice":"%d/%d d%d" % [REST.available_dice(rest_state,_hero_class),int(rest_state.get("hit_dice",{}).get(_hero_class,1)),REST.hit_die(_hero_class)],
		"Exhaustion":CONDITIONS.exhaustion_level(player_conditions),
		"Race":str(player_character.get("race","")),"Subrace":str(player_character.get("subrace","")),
		"Speed":int(player_racial_profile.get("speed_ft",30))-player_speed_penalty_ft,
		"Proficiency":CORE.proficiency_bonus(1),"Abilities":{},
		"Skills":{},"Saving Throws":{},"Resistances":[],"Features":[],"Proficiencies":[]}
	if not bool(player_character.get("complete",false)):return result
	var skills:Array=CHAR_PROFILE.skills_for(player_character)
	var racial:Dictionary=player_racial_profile
	var features:Array=racial.get("traits",[]).duplicate()
	if INVENTORY.new().equipped_id("Body")==EQUIPMENT_ABILITIES.ROBE_ID:
		features.append("Robe of Wisdom: +2 WIS while equipped (custom)")
	if _hero_class=="Fighter":
		features.append("Fighting Style: "+str(player_character.get("fighting_style","Defense")))
	elif _hero_class=="Wizard":
		features.append("Spellbook")
	elif _hero_class=="Cleric":
		features.append("War Domain")
	elif _is_shifter_monk():
		features.append_array(["Martial Arts","Unarmored Defense","Tamed The Beast Within","Discovery"])
		result["Shifting"]=_shifter_status_text() if bool(shifter_shift.get("active",false)) else "Ready" if int(shifter_shift.get("uses",0))>0 else "Spent"
	result["Background"]=str(player_character.get("background","Soldier"))
	var profs:Array=skills.duplicate()
	for key in ["weapons","armors","tools"]:
		for item in racial.get(key,[]):
			if item not in profs:profs.append(item)
	for key in ["weapons","tools"]:
		for item in player_character.get("choices",{}).get(key,[]):
			if item not in profs:profs.append(item)
	for tool in CHAR_PROFILE.BACKGROUNDS.get(str(player_character.get("background","Soldier")),{}).get("tools",[]):
		if tool not in profs:profs.append(tool)
	for ability in CORE.ABILITIES:
		var score:int=CHAR_PROFILE.score(player_character,ability)
		result["Abilities"][ability]=score
		result["Saving Throws"][ability]=CHAR_PROFILE.saving_throw_bonus(player_character,_hero_class,ability,1)
	for skill in CORE.SKILLS:
		result["Skills"][skill]=CORE.skill_modifier(skill,player_character.scores,skills,1)
	result["Resistances"]=CORE.resistances(str(player_character.race),str(player_character.subrace))
	result["Features"]=features
	if _is_shifter_monk():
		for field in ["Simple weapons","shortswords","Woodcarver's Tools","Herbalism Kit","Common","Sylvan","Strength saving throws","Dexterity saving throws"]:
			if field not in profs:profs.append(field)
	result["Proficiencies"]=profs
	result["Attack"]=_player_attack_profile()
	return result
