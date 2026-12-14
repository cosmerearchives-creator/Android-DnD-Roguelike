extends Node3D
signal enemy_defeated(body:CharacterBody3D)
signal xp_earned(amount:int)
const SEWER_ENEMIES=preload("res://sewer_enemies.gd")
var encounter_only:bool=false
## Lightweight roaming enemy population for the first forest.
## Uses the same imported animation clips as the Bestiary.
const FOOT := 0.3048
const RACES = preload("res://race_catalog.gd")
const RACIAL_RULES = preload("res://racial_rules.gd")
const APPEARANCE = preload("res://character_appearance.gd")
const LEATHER_PREVIEW=preload("res://placeholder_leather_armor.gd")
const OUTFITS_PREVIEW=preload("res://placeholder_outfits.gd")
const WEAPONS = preload("res://weapon_catalog.gd")
const SHARED = preload("res://humanoid_shared_animations.gd")
const DEATH = preload("res://humanoid_death_animation.gd")
const LAYERED = preload("res://layered_humanoid_attack.gd")
const COMBAT = preload("res://creature_combat_stats.gd")
const CORE = preload("res://character_rules.gd")
const WEAPON_STATS = preload("res://weapon_stats.gd")
const TRACE = preload("res://world_startup_diagnostics.gd")
const MORE=preload("res://more_spells.gd")
const CONDITIONS = preload("res://condition_rules.gd")
const ACTIONS = preload("res://combat_action_rules.gd")
const LIGHTING = preload("res://world_illumination.gd")
const STEALTH = preload("res://stealth_rules.gd")
const BEETLE = "res://assets/fire_beetle.glb"
const TWIG_BLIGHT = "res://assets/twig_blight.glb"
const BREATHING = preload("res://breathing_idle.gd")
const HOSTILE_MODEL = "res://assets/female_no_race_base.glb"
const FOOTSTEPS=preload("res://footsteps.gd")
const VOICES=preload("res://creature_voices.gd")
const HOSTILE_KIND = "Hostile Adventurer"
const HOSTILE_WEAPON = "scimitar" # only a compatibility default, not the spawn selection
const LOOTABLE_FAMILIES = ["one_handed_slash","one_handed_thrust","one_handed_blunt","two_handed_slash","two_handed_blunt","polearm_thrust","polearm_sweep","flexible"]
const CORPSE_LIMIT_MOBILE := 4
const CORPSE_LIMIT_DESKTOP := 10
const LOOT_RANGE := 2.6
const SPAWNTEST_KINDS := ["Fire Beetle"]
const MAX_ENEMIES := 18
## On phones, how far off a walking creature is still animated.
const MOVING_ANIMATION_RANGE := 45.0
const SPAWN_INTERVAL := 4.0
const STARTING_POPULATION := 9
const INITIAL_SPAWN_INTERVAL := 0.18
# Native GLBs face their mesh's +Z axis, whereas the world movement
# code used to turn them as though their forward axis were -Z.
# Apply the correction only to their *visuals*, not collision bodies.
const VISUAL_FORWARD_OFFSETS := {
	"Hostile Adventurer": PI,
	"Goblin Warrior": PI,
	"Fire Beetle": PI,
	"Twig Blight": PI
}
const MAX_RANGE := 37.0
## How far from where it started an idle monster strolls.
const WANDER_M := 6.0
# Keep enemies and their full behavior; distant visual rigs need not animate.
const MOBILE_ANIMATION_RANGE := 19.0
const MOBILE_ANIMATION_WAKE_RANGE := 22.0
# Distant enemies retain real D&D stats, loot, placements and AI, but phone
# physics/movement updates only once per 4 frames outside visual range.
# Nearby combat runs every physics frame with zero approximation.
const MOBILE_DISTANT_AI_INTERVAL := 4
var mobile_ai_tick := 0
var mobile_visual_range := MOBILE_ANIMATION_RANGE
var mobile_visual_wake_range := MOBILE_ANIMATION_WAKE_RANGE
var mobile_corpse_limit := CORPSE_LIMIT_MOBILE
# Super Performance uses Godot animation callbacks at a lower visual cadence;
# physics, combat rolls, movement and attack timing remain full fidelity.
var mobile_enemy_anim_fps:float = 0.0
const SPAWN_MIN := 14.0
const SPAWN_MAX := 30.0
const SCENERY_COLLISION_LAYER := 4
# After walking head-on into a tree or rock, step around it for this long.
const SCENERY_DETOUR_SECONDS := 0.7
const SCENERY_DETOUR_ANGLE := 1.2217 # 70 degrees
var world_lighting:Node3D
var gameplay_speed:int=1
# Dedicated low-cost combat arena: same combat AI with <=3 supplied humanoids.
var arena_mode:bool=false
var single_enemy_test:bool=false
var player: CharacterBody3D
var player_ac:int=COMBAT.TEST_PLAYER.ac
var player_resistances:Array=[]
var player_conditions:Array=[]
var player_dodging:=false
var player_athletics_bonus:=0
var player_acrobatics_bonus:=0
var player_size:String="Medium"
var on_player_condition:Callable
var on_player_grapple:Callable
var on_player_grapple_ended:Callable
var on_player_shove:Callable
var on_player_opportunity:Callable
var rng := RandomNumberGenerator.new()
var mobs: Array[Dictionary] = []
var corpses: Array[Dictionary] = []
var scenes: Dictionary = {}
var spawn_clock := 0.0
var ai_clock := 0.0
var initial_population := false
var initial_remaining := 0
var initial_index := 0
var initial_timer := 0.0
var starting_scenes: Array[String] = []
var cleared_goblins := 0
var on_kill: Callable
var on_player_hit: Callable
## How the last enemy attack against the player was rolled, for the combat notice.
var last_attack_roll_text:String=""
var attack_events := 0

func configure_phone_quality(settings:Dictionary) -> void:
	mobile_visual_range=float(settings.get("enemy_visual_m",MOBILE_ANIMATION_RANGE))
	mobile_visual_wake_range=mobile_visual_range-2.0
	mobile_corpse_limit=int(settings.get("corpse_limit",CORPSE_LIMIT_MOBILE))
	mobile_enemy_anim_fps=float(settings.get("enemy_anim_fps",0.0))

func _ready() -> void:
	rng.randomize()

func setup(hero: CharacterBody3D) -> void:
	player = hero
	call_deferred("_initial_spawn")

func _initial_spawn() -> void:
	if not is_instance_valid(player): return
	# The previous startup instantiated all nine skinned enemies in one
	# deferred frame. Thread-load the three distinct source scenes, then
	# introduce one mob every few frames without changing total population.
	TRACE.note_event("enemy source requests begin")
	starting_scenes = [BEETLE,TWIG_BLIGHT]
	for path in starting_scenes:
		if scenes.has(path) or not ResourceLoader.exists(path): continue
		if DisplayServer.get_name() == "headless":
			scenes[path] = load(path)
			continue
		var error: Error = ResourceLoader.load_threaded_request(path,"PackedScene",true)
		if error != OK:
			push_warning("Could not background-load enemy %s (code %d)" % [path,error])
	initial_remaining = 1 if single_enemy_test else 3 if arena_mode else STARTING_POPULATION
	initial_index = 0
	initial_timer = INITIAL_SPAWN_INTERVAL
	initial_population = true
	spawn_clock = 0.0

func _startup_assets_ready() -> bool:
	var ready := true
	for path in starting_scenes:
		if scenes.has(path): continue
		var state: ResourceLoader.ThreadLoadStatus = ResourceLoader.load_threaded_get_status(path)
		if state == ResourceLoader.THREAD_LOAD_IN_PROGRESS:
			ready = false
		elif state == ResourceLoader.THREAD_LOAD_LOADED:
			TRACE.note_event("enemy source decode: "+path.get_file())
			scenes[path] = ResourceLoader.load_threaded_get(path)
			TRACE.note_event("enemy source ready: "+path.get_file())
		else:
			# On an unsupported device, retain the existing load behavior.
			scenes[path] = load(path)
	return ready

func _spawn_random() -> void:
	if rng.randf()<0.5:
		_spawn(BEETLE,"Fire Beetle")
	else:
		_spawn(TWIG_BLIGHT,"Twig Blight")

func _bounds(node: Node3D, parent_transform: Transform3D) -> Vector2:
	var t := parent_transform * node.transform
	var low := INF
	var high := -INF
	if node is MeshInstance3D and node.mesh != null:
		var aabb: AABB = (node as MeshInstance3D).get_aabb()
		for i in range(8):
			var y: float = (t * aabb.get_endpoint(i)).y
			low = minf(low,y)
			high = maxf(high,y)
	for child in node.get_children():
		if child is Node3D:
			var b := _bounds(child,t)
			low = minf(low,b.x)
			high = maxf(high,b.y)
	return Vector2(low,high)

# Animated rest-pose bone extents are authoritative for models with
# unrealistically tiny mesh AABBs, such as the imported Fire Beetle.
func _skeletal_bounds(node: Node3D, relative: Transform3D) -> Vector2:
	var transformed := relative * node.transform
	var low := INF
	var high := -INF
	if node is Skeleton3D:
		var skeleton := node as Skeleton3D
		for index in skeleton.get_bone_count():
			var point: Vector3 = transformed * skeleton.get_bone_global_rest(index).origin
			low = minf(low, point.y)
			high = maxf(high, point.y)
	for child in node.get_children():
		if child is Node3D:
			var result := _skeletal_bounds(child, transformed)
			low = minf(low, result.x)
			high = maxf(high, result.y)
	return Vector2(low, high)

func random_hostile_weapon() -> Dictionary:
	# Avoid provisional thrown/ranged mechanics; keep existing combat calculations.
	var choices: Array[String] = []
	for item_id in WEAPONS.catalog().keys():
		var id := str(item_id)
		if WEAPONS.family(id) in LOOTABLE_FAMILIES and not WEAPONS.variants(id).is_empty():
			choices.append(id)
	choices.sort()
	if choices.is_empty(): return {"id":HOSTILE_WEAPON,"variant":0,"enhancement":WEAPON_STATS.roll_enhancement(rng)}
	var id: String = choices[rng.randi_range(0,choices.size()-1)]
	return {"id":id,"variant":rng.randi_range(0,WEAPONS.variants(id).size()-1),"enhancement":WEAPON_STATS.roll_enhancement(rng)}

## The idle stroll: around the spot the monster started at, and back to it after a chase.
func _wander(mob:Dictionary,body:CharacterBody3D)->Vector3:
	if not mob.has("home"):mob["home"]=body.global_position
	var back:Vector3=mob.home-body.global_position
	back.y=0.0
	if back.length()>WANDER_M:return back.normalized()
	var way:Vector3=mob.direction
	if way!=Vector3.ZERO and not _floor_ahead(body,way):
		mob.direction=Vector3.ZERO
		return Vector3.ZERO
	return way

## Strolling never steps off a ledge, a bridge or into a channel.
func _floor_ahead(body:CharacterBody3D,way:Vector3)->bool:
	# The Wilds is open terrain, and has no collision far from the player.
	if world_lighting!=null and world_lighting.get("procedural_expedition_mode")==true:return true
	if not body.is_on_floor():return true
	var at:Vector3=body.global_position+way*0.9
	var query:=PhysicsRayQueryParameters3D.create(at+Vector3.UP,at+Vector3.DOWN,body.collision_mask)
	query.exclude=[body.get_rid()]
	return not body.get_world_3d().direct_space_state.intersect_ray(query).is_empty()

func _detour_if_blocked_by_scenery(mob:Dictionary,body:CharacterBody3D,direction:Vector3,prior:Vector3,intended:float)->void:
	# Enemies walk straight at their goal. Glancing contacts already slide
	# along a trunk; a head-on stop picks a side and walks around it.
	if intended<0.001 or float(mob.get("detour_left",0.0))>0.0:return
	var moved:Vector3=body.global_position-prior
	moved.y=0.0
	if moved.length()>intended*0.35:return
	for i in body.get_slide_collision_count():
		var hit:KinematicCollision3D=body.get_slide_collision(i)
		var other:=hit.get_collider() as CollisionObject3D
		if other==null or (other.collision_layer & SCENERY_COLLISION_LAYER)==0:continue
		var away:Vector3=hit.get_normal()
		away.y=0.0
		var left:Vector3=direction.rotated(Vector3.UP,SCENERY_DETOUR_ANGLE)
		var right:Vector3=direction.rotated(Vector3.UP,-SCENERY_DETOUR_ANGLE)
		var lean:float=left.dot(away)-right.dot(away)
		mob["detour_sign"]=(1.0 if lean>0.0 else -1.0) if absf(lean)>0.05 else (1.0 if rng.randf()<0.5 else -1.0)
		mob["detour_left"]=SCENERY_DETOUR_SECONDS
		return

func _spawn(path: String, kind: String) -> void:
	if mobs.size() >= (1 if single_enemy_test else 3 if arena_mode else MAX_ENEMIES) or not is_instance_valid(player): return
	if not scenes.has(path):
		if not ResourceLoader.exists(path):
			push_warning("Missing enemy resource: " + path)
			return
		scenes[path] = load(path)
	var scene: PackedScene = scenes[path]
	if scene == null: return
	var body := CharacterBody3D.new()
	body.name = "Enemy_" + kind.replace(" ","_")
	body.collision_layer = 2
	# Layer 3 (value 4) holds Eclipsed Wilds trees and rocks.
	body.collision_mask = 1 | SCENERY_COLLISION_LAYER
	# Spawn out of sight from the start, inside the 110m forest floor,
	# and separated from existing enemy bodies.
	var spawn_point := Vector3.ZERO
	var found := false
	for attempt in range(28):
		var angle := rng.randf_range(0.0,TAU)
		var distance := rng.randf_range(7.0,10.0) if arena_mode else rng.randf_range(SPAWN_MIN,SPAWN_MAX)
		spawn_point = player.global_position + (Vector3(0,0,-9.0) if single_enemy_test else Vector3(cos(angle),0,sin(angle))*distance)
		spawn_point.y = 0.0
		if absf(spawn_point.x) > (17.0 if arena_mode else 93.0) or absf(spawn_point.z) > (17.0 if arena_mode else 93.0):
			continue
		var open := true
		for mob in mobs:
			var other: CharacterBody3D = mob.body
			if is_instance_valid(other) and other.global_position.distance_to(spawn_point) < (4.0 if arena_mode else 7.5):
				open = false
				break
		if open:
			found = true
			break
	if not found:
		body.free()
		return
	TRACE.note_event("enemy instantiation begin: %s (%d alive)" % [kind,mobs.size()])
	body.position = spawn_point
	add_child(body)
	var mesh := scene.instantiate() as Node3D
	mesh.name = "CharacterVisual"
	body.add_child(mesh)
	mesh.rotation.y = VISUAL_FORWARD_OFFSETS.get(kind, 0.0)
	# Keep the exact supplied female player model/skeleton and all original maps.
	# Only race-driven appearance/scale is randomized per newly spawned enemy.
	var race_name: String=""
	var subrace_name: String=""
	var race_roll:Dictionary={}
	if kind==HOSTILE_KIND:
		var all_races:Array=RACES.races()
		race_name=str(all_races[rng.randi_range(0,all_races.size()-1)])
		var subraces:Array=RACES.subraces(race_name)
		subrace_name=str(subraces[rng.randi_range(0,subraces.size()-1)]) if not subraces.is_empty() else ""
		race_roll=RACES.roll(race_name,subrace_name,rng)
		if race_roll.is_empty():
			push_error("Race profile missing: "+race_name+"/"+subrace_name)
			body.queue_free()
			return
		var appearance:Dictionary=APPEARANCE.settings().duplicate(true)
		appearance["race"]=race_name
		appearance["subrace"]=subrace_name
		appearance["gender"]="Female"
		APPEARANCE.select_ears(appearance,int(race_roll["ears"]))
		for key in ["height_scale","frame_scale","weight_scale","skin_color","skin_slot","head_family","fur_enabled","fur_color"]:
			appearance[key]=race_roll[key]
		APPEARANCE.select_hair(appearance,rng.randi_range(0,APPEARANCE.HAIR.size()-1))
		APPEARANCE.select_beard(appearance,rng.randi_range(0,APPEARANCE.BEARDS.size()-1))
		APPEARANCE.apply(mesh,appearance)
		# Arena enemies rotate through visual-fitting samples. Their existing
		# creature stat blocks/AC remain unmodified; only the cosmetic test
		# attachments change. Actual player-equipped armor uses normal rules.
		if arena_mode and not single_enemy_test:
			var sample:String=["leather_armor","chain_shirt","chain_mail"][mobs.size()%3]
			var compatible:bool=LEATHER_PREVIEW.apply(mesh,sample) if sample=="leather_armor" else OUTFITS_PREVIEW.apply(mesh,sample)
			if not compatible:
				body.queue_free()
				push_error("STOP: enemy skeleton cannot accept original bone-attached armor sample "+sample)
				return
	var bounds := _skeletal_bounds(mesh,Transform3D.IDENTITY) if kind == "Fire Beetle" else _bounds(mesh,Transform3D.IDENTITY)
	var desired_height := 0.52 if kind == "Fire Beetle" else 1.15 if kind == "Twig Blight" else 1.727*float(race_roll["height_scale"]) if kind==HOSTILE_KIND else 1.22
	var minimum_span := 0.0000001 if kind == "Fire Beetle" else 0.01
	if is_finite(bounds.x) and is_finite(bounds.y) and bounds.y > bounds.x + minimum_span:
		mesh.scale *= desired_height/(bounds.y-bounds.x)
		mesh.position.y = -bounds.x*mesh.scale.y
		if kind==HOSTILE_KIND:
			mesh.scale.x*=float(race_roll["frame_scale"])
			mesh.scale.z*=float(race_roll["weight_scale"])
	var shape := CollisionShape3D.new()
	var capsule := CapsuleShape3D.new()
	capsule.radius = 0.23 if kind == "Fire Beetle" else 0.3*maxf(float(race_roll["frame_scale"]),float(race_roll["weight_scale"])) if kind==HOSTILE_KIND else 0.25
	capsule.height = maxf(desired_height,capsule.radius*2.05)
	shape.shape = capsule
	shape.position.y = capsule.height*0.5
	body.add_child(shape)
	if kind == "Fire Beetle":
		var glow := OmniLight3D.new()
		glow.light_color = Color("#ffc45a")
		glow.light_energy = 0.42
		glow.omni_range = 6.1 # 10 feet bright + 10 feet dim, visual approximation.
		glow.shadow_enabled = false
		glow.position.y = 0.3
		body.add_child(glow)
	if kind in SPAWNTEST_KINDS:
		body.add_to_group("spawntest")
		var tag := Label3D.new()
		tag.name = "SpawnTestTag"
		tag.text = "SPAWNTEST"
		tag.font_size = 44
		tag.pixel_size = 0.004
		tag.outline_size = 8
		tag.modulate = Color("#ffe27a")
		tag.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		tag.no_depth_test = true
		tag.position.y = desired_height + 0.22
		body.add_child(tag)
	var animator: AnimationPlayer = _animator(mesh) if kind == "Fire Beetle" else SHARED.attach(mesh,true,kind==HOSTILE_KIND)
	# Its supplied idle is a single still pose.
	if kind=="Twig Blight":BREATHING.install(animator,mesh.find_child("Skeleton3D",true,false) as Skeleton3D,"Idle")
	var layered:AnimationTree=null
	var carried:Dictionary = random_hostile_weapon() if kind==HOSTILE_KIND else {}
	if kind==HOSTILE_KIND:
		if not is_instance_valid(animator) or not WEAPONS.attach_animations(mesh,animator):
			body.queue_free()
			push_error("STOP: Hostile Adventurer supplied skeleton or clip map incompatible")
			return
		if not WEAPONS.attach_visual(mesh,str(carried.id),int(carried.variant),"Auto",int(carried.get("enhancement",0))):
			body.queue_free()
			push_error("Hostile Adventurer weapon attachment missing")
			return
		layered=LAYERED.attach(mesh,animator,"Movement_WalkMale_01_Standard",WEAPONS.attack_clip(str(carried.id)))
		if layered==null:
			body.queue_free()
			push_error("Hostile Adventurer could not reuse original layered animation")
			return
	elif kind=="Goblin Warrior" and is_instance_valid(animator):
		layered=LAYERED.attach(mesh,animator,"Movement_WalkMale_01_Standard","Axe_Spin_Attack")
		if layered==null:push_error("Goblin Warrior's original supplied skeleton/clip is incompatible with layered attack")
	var stats: Dictionary = COMBAT.get_monster(kind)
	if kind==HOSTILE_KIND:
		var weapon_id:String=str(carried.get("id",HOSTILE_WEAPON))
		var rule:Dictionary=WEAPON_STATS.data(weapon_id)
		# Bandit template: STR 11, DEX 12; trained adventurer has +2 proficiency.
		var ability:int=1 if (rule.properties as Array).has("finesse") else 0
		var profile:Dictionary=WEAPON_STATS.attack_profile(weapon_id,ability,2,true,int(carried.get("enhancement",0)))
		if not profile.is_empty():
			stats.merge(profile,true)
	if stats.is_empty():
		push_error("Unregistered enemy combat stats: " + kind)
		body.queue_free()
		return
	if kind==HOSTILE_KIND:
		# Character-based humanoids use racial walking speed; creature monsters keep their stat block.
		stats["speed_ft"]=int(RACIAL_RULES.profile(race_name,subrace_name).get("speed_ft",stats.speed_ft))
		stats["size"]=str(RACIAL_RULES.profile(race_name,subrace_name).get("size","Medium"))
	mobs.append({
		"body":body, "animator":animator, "layered":layered, "kind":kind,
		"race":race_name, "subrace":subrace_name,
		"racial_profile":RACIAL_RULES.profile(race_name,subrace_name) if kind==HOSTILE_KIND else {},
		"gender":"Female",
		"head_family":str(race_roll.get("head_family","")),
		"fur_enabled":bool(race_roll.get("fur_enabled",false)),
		"fur_color":race_roll.get("fur_color",Color.WHITE),
		"weapon":str(carried.get("id","")),
		"weapon_variant":int(carried.get("variant",0)),
		"weapon_enhancement":int(carried.get("enhancement",0)),
		"spawntest":kind in SPAWNTEST_KINDS,
		"stats":stats, "hp":int(stats.hp), "max_hp":int(stats.hp),
		"conditions":[],"actions":ACTIONS.initial(),"standing_left":0.0,"concentration":{},
		"base_max_hp":int(stats.hp),
		"grappling_player":false,
		"provoked":false, "attack_cooldown":rng.randf_range(0.4,1.1),
		"hidden":false,"stealth_total":-1,"spotted_by_player":false,
		"player_detected":false,"awareness":"unaware",
		"awareness_timer":0.0,"last_known":Vector3.ZERO,
		"search_cooldown":0.0,
		"attack_anim":0.0,
		"visual_rest_position":mesh.position,
		"mobile_anim_sleeping":false,
		"mobile_anim_elapsed":0.0,
		"last_anim_state":"",
		"direction":Vector3.ZERO,"timer":rng.randf_range(0.2,2.0),
		"speed":float(stats.speed_ft)*FOOT/6.0*rng.randf_range(0.9,1.0),
	})
	_set_anim(mobs.back(), "idle")
	TRACE.note_event("enemy instantiation complete: %s (%d alive)" % [kind,mobs.size()])

func _animator(node: Node) -> AnimationPlayer:
	if node is AnimationPlayer: return node as AnimationPlayer
	for child in node.get_children():
		var result := _animator(child)
		if result != null: return result
	return null

func _set_anim(mob: Dictionary, state: String) -> void:
	if mob.has("sewer_clips"):
		SEWER_ENEMIES.animate(mob,state)
		return
	if bool(mob.get("native_bounty",false)):
		preload("res://bounty_goblin_actor.gd").animate(mob,state)
		return
	var anim: AnimationPlayer = mob.animator
	if not is_instance_valid(anim): return
	# The physics loop can request the same animation sixty times a second.
	# Preserve attack one-shots but avoid repeated fit/profile and tree writes.
	if state != "attack" and str(mob.get("last_anim_state","")) == state: return
	mob.last_anim_state = state
	var kind: String = mob.kind
	var wanted := ""
	if state == "attack":
		wanted = WEAPONS.attack_clip(str(mob.get("weapon",HOSTILE_WEAPON))) if kind==HOSTILE_KIND else "Attack_Claw_01_BackSwipe" if kind == "Twig Blight" else "Axe_Spin_Attack" if kind == "Goblin Warrior" else "Walk"
	elif state == "walk":
		wanted = "Walk" if kind == "Fire Beetle" else "Movement_WalkMale_01_Standard"
	else:
		wanted = WEAPONS.idle_clip(str(mob.get("weapon",HOSTILE_WEAPON))) if kind==HOSTILE_KIND else "Walk" if kind == "Fire Beetle" else "Idle"
	if not anim.has_animation(wanted):
		for clip in anim.get_animation_list():
			if clip.to_lower().contains(state):
				wanted = clip
				break
	if not anim.has_animation(wanted): return
	# Per-variant fitting and clip speed applies to hostile player-model NPCs.
	# Only the authored playback changes; attack timers and 2014 rules remain intact.
	var fit_rate:float=1.0
	if kind==HOSTILE_KIND:
		WEAPONS.apply_fit(mob.body,wanted)
		fit_rate=WEAPONS.animation_rate(mob.body,str(mob.get("weapon",HOSTILE_WEAPON)),wanted)
	var layered:AnimationTree=mob.get("layered",null) as AnimationTree
	if is_instance_valid(layered):
		if state=="attack":
			var interval:float=maxf(0.1,float((mob.get("stats",{}) as Dictionary).get("attack_interval",1.5)))
			var playback_rate:float=maxf(1.0,anim.get_animation(wanted).length/interval)
			LAYERED.attack(layered,wanted,playback_rate*fit_rate)
		else:
			LAYERED.locomote(layered,wanted,fit_rate)
		return
	if state=="attack" or anim.current_animation != wanted or not anim.is_playing():
		var resource := anim.get_animation(wanted)
		resource.loop_mode = Animation.LOOP_NONE if state == "attack" and kind != "Fire Beetle" else Animation.LOOP_LINEAR
		# Play every authored attack frame, but fit longer clips into the
		# unchanged creature attack interval (1.5s for current enemies).
		# Without this, waiting for 2.5s clips would silently slow D&D combat.
		var playback_rate:=1.0
		if state=="attack" and kind!="Fire Beetle":
			var stats:Dictionary=mob.get("stats",{})
			var interval:float=maxf(0.1,float(stats.get("attack_interval",1.5)))
			playback_rate=maxf(1.0,resource.length/interval)
		anim.play(wanted,-1.0,playback_rate*fit_rate)

func _is_visual_attack_playing(mob:Dictionary) -> bool:
	var layered:AnimationTree=mob.get("layered",null) as AnimationTree
	if is_instance_valid(layered):return LAYERED.is_attacking(layered)
	if str(mob.kind)=="Fire Beetle":
		return float(mob.attack_anim)>0.0
	var anim:AnimationPlayer=mob.animator
	if not is_instance_valid(anim) or not anim.is_playing():return false
	var state:String=anim.current_animation
	if mob.has("sewer_clips"):return state==str(mob.sewer_clips.attack) or state==str(mob.sewer_clips.get("throw","-"))
	if bool(mob.get("native_bounty",false)):return state=="Triple_Combo_Attack"
	return state.begins_with("Attack_") or state=="Axe_Spin_Attack"

func flat_distance(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x-b.x, a.z-b.z).length()

func nearest_target(origin: Vector3, max_distance: float) -> CharacterBody3D:
	var closest: CharacterBody3D = null
	var closest_distance := max_distance
	for mob in mobs:
		var enemy: CharacterBody3D = mob.body
		if not is_instance_valid(enemy) or int(mob.hp) <= 0: continue
		var distance := flat_distance(origin, enemy.global_position)
		if distance < closest_distance:
			closest = enemy
			closest_distance = distance
	return closest

func target_is_alive(target: CharacterBody3D) -> bool:
	if not is_instance_valid(target): return false
	for mob in mobs:
		if mob.body == target and int(mob.hp) > 0:
			return true
	return false

func get_target_stats(target: CharacterBody3D) -> Dictionary:
	if not is_instance_valid(target): return {}
	for mob in mobs:
		if mob.body == target:
			return {"kind":str(mob.kind),"hp":int(mob.hp),
				"max_hp":int(mob.max_hp),"ac":int(mob.stats.ac),
				"size":str(mob.stats.get("size","Medium")),
				"conditions":CONDITIONS.summary(mob.get("conditions",[]))}
	return {}

func mob_for_target(target:CharacterBody3D)->Dictionary:
	for mob in mobs:
		if mob.get("body",null)==target:return mob
	return {}

func mob_passive_perception(mob:Dictionary,hearing:bool=false)->int:
	var stats:Dictionary=mob.get("stats",{})
	var racial:Dictionary=mob.get("racial_profile",{})
	var proficient:bool=(racial.get("skills",[]) as Array).has("Perception")
	var body:CharacterBody3D=mob.get("body",null)
	var light_penalty:bool=false
	if not hearing and is_instance_valid(body) and is_instance_valid(world_lighting) and is_instance_valid(player):
		var distance_ft:float=flat_distance(body.global_position,player.global_position)/FOOT
		light_penalty=LIGHTING.perception_disadvantage(
			world_lighting._light_at(player.global_position),distance_ft,racial)
	return STEALTH.passive(int(stats.get("wisdom",10)),proficient,false,light_penalty)

func mob_raw_can_see_player(mob:Dictionary)->bool:
	if bool(mob.get("training_dummy",false)):return false
	if not is_instance_valid(world_lighting) or not is_instance_valid(player):return true
	if not world_lighting._faerie_fire_marks(player) and CONDITIONS.has_condition(player_conditions,"invisible"):return false
	var body:CharacterBody3D=mob.get("body",null)
	if not is_instance_valid(body):return false
	var distance_ft:float=flat_distance(body.global_position,player.global_position)/FOOT
	var senses_ft:float=float(mob.get("stats",{}).get("blindsight_ft",0.0))
	if senses_ft<distance_ft:
		if CONDITIONS.has_condition(mob.get("conditions",[]),"blinded"):return false
		if world_lighting.fog_obscures(body.global_position+Vector3.UP,player.global_position+Vector3.UP):return false
		if MORE.darkness_blocks(world_lighting,body.global_position+Vector3.UP,player.global_position+Vector3.UP):return false
	var local_light:int=world_lighting._light_at(player.global_position)
	if world_lighting._faerie_fire_marks(player):local_light=maxi(local_light,LIGHTING.DIM)
	return LIGHTING.senses_visible(local_light,
		distance_ft,mob.get("racial_profile",{}),mob.get("stats",{}),
		world_lighting._line_blocked(body,player))

func mob_can_see_player(mob:Dictionary)->bool:
	if not mob_raw_can_see_player(mob):return false
	if not is_instance_valid(world_lighting) or not bool(world_lighting.player_hidden):
		return true
	if bool(mob.get("player_detected",false)):return true
	var body:CharacterBody3D=mob.get("body",null)
	if is_instance_valid(body):
		var distance_ft:float=flat_distance(body.global_position,player.global_position)/FOOT
		if float(mob.get("stats",{}).get("blindsight_ft",0.0))>=distance_ft and distance_ft>0.0:
			mob["player_detected"]=true
			return true
	var light:int=world_lighting._light_at(player.global_position)
	var cover:bool=world_lighting._cover_at(player.global_position)=="canopy"
	var traits:Array=world_lighting.player_racial_profile.get("traits",[])
	if not STEALTH.can_hide(true,light,cover,traits.has("mask_of_the_wild")):
		mob["player_detected"]=true
		return true
	if STEALTH.notice_hidden(int(world_lighting.player_stealth_total),mob_passive_perception(mob)):
		mob["player_detected"]=true
		return true
	return false

func player_hides()->void:
	for mob in mobs:
		mob["player_detected"]=false
		if str(mob.get("awareness",""))=="detected":
			mob["awareness"]="searching"
			mob["awareness_timer"]=STEALTH.AWARENESS_SECONDS

func register_player_noise(kind:String)->void:
	if not is_instance_valid(player):return
	if is_instance_valid(world_lighting) and MORE.silenced(world_lighting,player.global_position):return
	for mob in mobs:
		if bool(mob.get("training_dummy",false)):continue
		if int(mob.get("hp",0))<=0:continue
		var body:CharacterBody3D=mob.get("body",null)
		if not is_instance_valid(body):continue
		var distance_ft:float=flat_distance(body.global_position,player.global_position)/FOOT
		if mob.has("pacified") or (is_instance_valid(world_lighting) and MORE.silenced(world_lighting,body.global_position)):continue
		var blocked:bool=is_instance_valid(world_lighting) and world_lighting._line_blocked(body,player)
		var deaf:bool=CONDITIONS.has_condition(mob.get("conditions",[]),"deafened")
		if not STEALTH.sound_heard(kind,distance_ft,blocked,deaf):continue
		if is_instance_valid(world_lighting) and bool(world_lighting.player_hidden):
			if not STEALTH.sound_reveals_hidden(kind,int(world_lighting.player_stealth_total),
					mob_passive_perception(mob,true)):continue
		mob["last_known"]=player.global_position
		mob["awareness"]=STEALTH.next_awareness(str(mob.get("awareness","unaware")),false,true)
		mob["awareness_timer"]=STEALTH.AWARENESS_SECONDS

func register_spell_noise(point:Vector3)->void:
	for mob in mobs:
		if bool(mob.get("training_dummy",false)):continue
		var body:CharacterBody3D=mob.body
		if not target_is_alive(body) or not STEALTH.sound_heard("booming_voice",flat_distance(body.global_position,point)/FOOT,false,CONDITIONS.has_condition(mob.get("conditions",[]),"deafened")):continue
		mob["last_known"]=point
		mob["awareness"]=STEALTH.next_awareness(str(mob.get("awareness","unaware")),false,true)
		mob["awareness_timer"]=STEALTH.AWARENESS_SECONDS

func mob_hide(mob:Dictionary)->bool:
	# Future NPC actions reuse the same roll and action cost. No auto-hide in sight.
	var body:CharacterBody3D=mob.get("body",null)
	if not is_instance_valid(body) or not is_instance_valid(world_lighting):return false
	if world_lighting._player_can_see(body):return false
	if not ACTIONS.available(mob.get("actions",{}),mob.get("conditions",[])):return false
	var score:int=int(mob.get("stats",{}).get("dexterity",10))
	var proficiency:bool=(mob.get("racial_profile",{}).get("skills",[]) as Array).has("Stealth")
	var bonus:int=CORE.modifier(score)+(CORE.proficiency_bonus(1) if proficiency else 0)
	var roll:Dictionary=STEALTH.hide(rng,bonus,false,str(mob.get("race",""))=="Halfling")
	mob["stealth_total"]=int(roll.total)
	mob["hidden"]=true
	mob["spotted_by_player"]=false
	mob["actions"]=ACTIONS.spend(mob.get("actions",{}))
	return true

func damage_target(target: CharacterBody3D, attack_stats: Dictionary) -> Dictionary:
	var result:Dictionary=_damage_target_inner(target,attack_stats)
	if is_instance_valid(player):preload("res://combat_sound.gd").outcome(player,result,attack_stats)
	return result

## A blow from a friendly creature: a plain attack roll and damage, without the player's own
## conditions, range or class features.
func ally_strike(target:CharacterBody3D,profile:Dictionary)->int:
	for index in mobs.size():
		var mob:Dictionary=mobs[index]
		if mob.body!=target or int(mob.hp)<=0:continue
		mob["provoked"]=true
		var roll:Dictionary=COMBAT.attack_roll(rng,int(profile.attack_bonus),int(mob.stats.ac))
		if not bool(roll.hit):return 0
		var damage:int=COMBAT.damage_roll(rng,profile,bool(roll.critical))
		mob["hp"]=maxi(0,int(mob.hp)-damage)
		if damage>0:
			mob["conditions"]=CONDITIONS.remove_condition(mob.get("conditions",[]),"unconscious","Sleep")
			MORE.on_damaged(self,mob)
		if int(mob.hp)==0:_defeat_index(index)
		return damage
	return 0

func _damage_target_inner(target: CharacterBody3D, attack_stats: Dictionary) -> Dictionary:
	var outcome := {"valid":false, "hit":false, "damage":0, "defeated":false}
	if not target_is_alive(target): return outcome
	for index in mobs.size():
		var mob: Dictionary = mobs[index]
		if mob.body != target: continue
		outcome.valid = true
		outcome.kind = str(mob.kind)
		if str(attack_stats.get("attack_type",""))=="thunder" and is_instance_valid(world_lighting) and MORE.silenced(world_lighting,target.global_position):
			return outcome # nothing inside Silence can be hurt by thunder
		var caught_off_guard:bool=bool(attack_stats.get("assassinate",false)) and not bool(mob.get("provoked",false)) and str(mob.get("awareness",""))!="detected"
		mob.provoked = not bool(mob.get("training_dummy",false))
		var attacker_status:Array=attack_stats.get("conditions",[])
		var defender_status:Array=mob.get("conditions",[])
		var distance_ft:float=flat_distance(player.global_position,target.global_position)/FOOT
		var modifiers:Dictionary=CONDITIONS.attack_modifiers(attacker_status,defender_status,distance_ft,
			world_lighting._player_can_see(target) if is_instance_valid(world_lighting) else not CONDITIONS.has_condition(defender_status,"invisible"),
			mob_can_see_player(mob),bool(attack_stats.get("melee",true)),
			float((mob.get("actions",{}) as Dictionary).get("dodge",0.0))>0.0)
		var roll:Dictionary
		var sneak_attack:=false
		var save:String=str(attack_stats.get("saving_throw",""))
		if bool(attack_stats.get("automatic_hit",false)):
			roll={"hit":true,"critical":false}
		elif save!="":
			var saved:=_mob_saves_against_spell(mob,save,int(attack_stats.save_dc))
			outcome["saved"]=saved
			roll={"hit":not saved or bool(attack_stats.get("half_damage_on_save",false)),"critical":false}
		else:
			var guided:bool=float(mob.get("guiding_bolt_left",0.0))>0.0
			if guided:mob.erase("guiding_bolt_left")
			var advantage:bool=bool(attack_stats.get("advantage",false)) or bool(modifiers.advantage) or guided or caught_off_guard
			var disadvantage:bool=bool(attack_stats.get("disadvantage",false)) or bool(modifiers.disadvantage)
			sneak_attack=bool(attack_stats.get("rogue_sneak_attack",false)) and advantage and not disadvantage
			if int(attack_stats.get("forced_roll",0))>0:
				# A Portent die stands in for the d20.
				var fixed:int=int(attack_stats.forced_roll)
				roll={"natural":fixed,"total":fixed+int(attack_stats.attack_bonus),"first":fixed,"second":0}
				roll["hit"]=fixed==20 or (fixed!=1 and int(roll.total)>=int(mob.stats.ac))
				roll["critical"]=fixed==20
			else:
				roll=COMBAT.attack_roll_with_advantage(rng,int(attack_stats.attack_bonus),int(mob.stats.ac),
					advantage,disadvantage,bool(attack_stats.get("halfling_lucky",false)))
			roll["critical"]=bool(roll.critical) or (bool(roll.hit) and (bool(modifiers.auto_critical) or caught_off_guard or int(roll.natural)>=int(attack_stats.get("crit_on",21))))
			if caught_off_guard:outcome["assassinate"]=true
			outcome["roll_text"]="rolled %d%+d=%d" % [int(roll.natural),int(roll.total)-int(roll.natural),int(roll.total)]
		outcome.hit = bool(roll.hit)
		outcome.critical = bool(roll.critical)
		if bool(roll.hit):
			var raw_damage:int=int(attack_stats.shared_damage) if attack_stats.has("shared_damage") else COMBAT.damage_roll(rng,attack_stats,bool(roll.critical))
			if sneak_attack:
				raw_damage+=COMBAT.damage_roll(rng,{"damage_dice":maxi(1,int(attack_stats.get("sneak_dice",1))),"damage_sides":6},bool(roll.critical))
				outcome["sneak_attack"]=true
			if bool(outcome.get("saved",false)):raw_damage=int(raw_damage/2)
			var defending_race:Dictionary=mob.get("racial_profile",{})
			var resist:Array=CORE.resistances(str(defending_race.get("race","")),str(defending_race.get("subrace","")))
			var damage:int=CORE.apply_damage(raw_damage,str(attack_stats.get("attack_type","")),resist)
			if bool(attack_stats.get("fire_snake",false)):
				var scorch:=COMBAT.damage_roll(rng,{"damage_dice":1,"damage_sides":10},bool(roll.critical))
				damage+=CORE.apply_damage(scorch,"fire",resist)
			if bool(attack_stats.get("divine_favor",false)):
				var radiant:=COMBAT.damage_roll(rng,{"damage_dice":1,"damage_sides":4},bool(roll.critical))
				damage+=CORE.apply_damage(radiant,"radiant",resist)
			if bool(attack_stats.get("divine_smite",false)):
				# 2d8 radiant, +1d8 against undead and fiends; dice double on a critical hit.
				var smite_dice:int=2+(1 if str(mob.get("stats",{}).get("creature_type","")) in ["undead","fiend"] else 0)
				var smite:=COMBAT.damage_roll(rng,{"damage_dice":smite_dice,"damage_sides":8},bool(roll.critical))
				damage+=CORE.apply_damage(smite,"radiant",resist)
				outcome["smite"]=true
			# Extra damage of other types: [dice, sides, type, flat amount]. Dice double on a critical hit.
			for extra in attack_stats.get("bonus_damage",[]):
				var added:int=int(extra[3]) if (extra as Array).size()>3 else 0
				if int(extra[0])>0:added+=COMBAT.damage_roll(rng,{"damage_dice":int(extra[0]),"damage_sides":int(extra[1])},bool(roll.critical))
				damage+=CORE.apply_damage(added,str(extra[2]),resist)
			if CONDITIONS.all_damage_resistant(defender_status):damage=int(damage/2)
			mob.hp = maxi(0, int(mob.hp)-damage)
			if damage>0:mob["conditions"]=CONDITIONS.remove_condition(defender_status,"unconscious","Sleep")
			if damage>0:
				mob["conditions"]=CONDITIONS.remove_condition(mob.get("conditions",[]),"incapacitated","Hypnotic Gaze")
				mob["conditions"]=CONDITIONS.remove_condition(mob.get("conditions",[]),"charmed","Hypnotic Gaze")
				MORE.on_damaged(self,mob)
			# Turn Undead ends as soon as the turned creature takes damage.
			if damage>0 and mob.has("turned_left"):
				mob.erase("turned_left")
				mob.erase("command_left")
				mob.erase("command_active")
			outcome.damage = damage
			outcome.remaining_hp = int(mob.hp)
			outcome.defeated = int(mob.hp) == 0
			if bool(mob.get("training_dummy",false)):
				target.react_to_hit(player.global_position,damage)
				if outcome.defeated:
					mob.hp=int(mob.max_hp)
					mob["conditions"]=[]
					outcome.remaining_hp=int(mob.hp)
					outcome.defeated=false
					outcome["practice_reset"]=true
				return outcome
			if outcome.defeated:
				_defeat_index(index)
			else:
				match str(attack_stats.get("spell","")):
					"Chill Touch":
						mob["chill_no_healing_left"]=ACTIONS.ROUND_SECONDS
						if str(mob.get("stats",{}).get("creature_type",""))=="undead":
							mob["chill_undead_left"]=2.0*ACTIONS.ROUND_SECONDS
					"Guiding Bolt":mob["guiding_bolt_left"]=2.0*ACTIONS.ROUND_SECONDS
					"Ray of Frost":mob["frost_slow_left"]=ACTIONS.ROUND_SECONDS
					"Shocking Grasp":
						var actions:Dictionary=mob.get("actions",{})
						actions["reaction"]=maxf(float(actions.get("reaction",0.0)),ACTIONS.ROUND_SECONDS)
						mob["actions"]=actions
					"Ray of Sickness":
						if not _mob_saves_against_spell(mob,"CON",int(attack_stats.save_dc)):
							apply_target_condition(target,"poisoned","Ray of Sickness",2.0*ACTIONS.ROUND_SECONDS)
		return outcome
	return outcome

## Channel Divinity: Turn Undead. Each undead that sees or hears the cleric within 30 ft
## makes a Wisdom save; on a failure it is turned for 1 minute or until it takes damage.
## A turned creature runs from the cleric, cannot attack and takes no reactions.
const TURN_SECONDS:=60.0
func turn_undead(radius_ft:float,dc:int)->Dictionary:
	return scare(radius_ft,dc,["undead"])

## Channel Divinity fear: every creature of the given types (any when empty) within the
## radius makes a Wisdom save or flees for a minute. Damage ends it. `only` limits it to one creature.
func scare(radius_ft:float,dc:int,types:Array=[],only:CharacterBody3D=null)->Dictionary:
	var result:={"undead":0,"turned":0}
	for mob in mobs:
		var body:CharacterBody3D=mob.get("body",null)
		if not is_instance_valid(body) or int(mob.get("hp",0))<=0:continue
		if only!=null and body!=only:continue
		if not types.is_empty() and str(mob.get("stats",{}).get("creature_type","")) not in types:continue
		if flat_distance(body.global_position,player.global_position)>radius_ft*FOOT:continue
		result.undead+=1
		if _mob_saves_against_spell(mob,"WIS",dc):continue
		mob["turned_left"]=true
		mob["command_active"]="Flee"
		mob["command_left"]=TURN_SECONDS
		mob.erase("command_pending")
		result.turned+=1
	return result

func command_target(target:CharacterBody3D,command:String,dc:int)->bool:
	var mob:=mob_for_target(target)
	if mob.is_empty():return false
	# The authored forest has Common-speaking adventurers and goblins.
	# Beasts and plants do not understand this command.
	if str(mob.kind) not in ["Goblin Warrior",HOSTILE_KIND]:return false
	if _mob_saves_against_spell(mob,"WIS",dc):return false
	mob["command_pending"]=command
	return true

func heal_target(target:CharacterBody3D,amount:int)->int:
	var mob:=mob_for_target(target)
	if mob.is_empty() or not target_is_alive(target) or mob.has("chill_no_healing_left"):return 0
	var restored:=mini(maxi(amount,0),maxi(0,int(mob.stats.hp)-int(mob.hp)))
	mob["hp"]=int(mob.hp)+restored
	return restored

func _begin_mob_command(mob:Dictionary)->void:
	if not mob.has("command_pending") or not ACTIONS.available(mob.get("actions",{}),mob.get("conditions",[])):return
	var command:=str(mob.command_pending)
	mob.erase("command_pending")
	mob["command_active"]=command
	mob["command_left"]=ACTIONS.ROUND_SECONDS
	mob["actions"]=ACTIONS.spend(mob.get("actions",{}))
	if command=="Grovel":
		apply_target_condition(mob.body,"prone","Command")
	elif command=="Drop":
		_drop_command_weapon(mob)

func _drop_command_weapon(mob:Dictionary)->void:
	var weapon:=str(mob.get("weapon",""))
	if weapon=="":return
	var marker:=Node3D.new()
	marker.name="DroppedWeapon"
	add_child(marker)
	marker.global_position=(mob.body as Node3D).global_position
	var hint:=Label3D.new()
	hint.name="CorpseLootHint"
	hint.text="DROPPED WEAPON"
	hint.position.y=0.35
	hint.billboard=BaseMaterial3D.BILLBOARD_ENABLED
	marker.add_child(hint)
	corpses.append({"kind":"Dropped Weapon","body":marker,"weapon":weapon,"variant":int(mob.get("weapon_variant",0)),"enhancement":int(mob.get("weapon_enhancement",0)),"looted":false})
	var visual:=mob.body.find_child(WEAPONS.ATTACHMENT_NAME,true,false) as Node3D
	if is_instance_valid(visual):visual.hide()
	mob["weapon"]=""
	mob["weapon_enhancement"]=0
	var strength:=CORE.modifier(int(mob.stats.get("strength",10)))
	mob.stats["attack_bonus"]=strength+2
	mob.stats["damage_dice"]=0
	mob.stats["damage_bonus"]=1+strength
	mob.stats["attack_type"]="bludgeoning"
	mob.stats["attack_label"]="Unarmed strike"
	mob.stats["reach_ft"]=5

func advance_spell_timers(mob:Dictionary,dt:float)->void:
	for effect in ["guiding_bolt_left","frost_slow_left","gust_left","chill_no_healing_left","chill_undead_left","command_left"]:
		if mob.has(effect):
			var left:=float(mob[effect])-dt
			if left<=0.0:mob.erase(effect)
			else:mob[effect]=left

func _mob_saves_against_spell(mob:Dictionary,ability:String,dc:int)->bool:
	var racial:Dictionary=mob.get("racial_profile",{})
	var mods:=CONDITIONS.saving_throw_modifiers(mob.get("conditions",[]),ability,str(racial.get("race","")),str(racial.get("subrace","")),["magic"])
	if bool(mods.auto_fail):return false
	return int(CORE.roll_d20(rng,_mob_spell_save_bonus(mob,ability)-_bane_penalty(mob),bool(mods.advantage),bool(mods.disadvantage) or (ability=="STR" and _shrunk(mob))).total)>=dc

func _bane_penalty(mob:Dictionary)->int:
	return world_lighting.bane_penalty(mob.body) if is_instance_valid(world_lighting) else 0

func _mob_spell_save_bonus(mob:Dictionary,ability:String)->int:
	var stats:Dictionary=mob.get("stats",{})
	var saves:Dictionary=stats.get("saving_throws",{})
	var field:String={"STR":"strength","DEX":"dexterity","CON":"constitution","INT":"intelligence","WIS":"wisdom","CHA":"charisma"}.get(ability,"")
	return int(saves.get(ability,CORE.modifier(int(stats.get(field,10)))))

func _defeat_index(index: int) -> void:
	var mob: Dictionary = mobs[index]
	if bool(mob.get("grappling_player",false)) and on_player_grapple_ended.is_valid():
		on_player_grapple_ended.call(mob.body)
	if str(mob.kind) in ["Goblin Warrior",HOSTILE_KIND]:
		cleared_goblins += 1
		if on_kill.is_valid(): on_kill.call(cleared_goblins)
	var body: CharacterBody3D = mob.body
	mobs.remove_at(index)
	xp_earned.emit(int((mob.get("stats",{}) as Dictionary).get("xp",0)))
	if is_instance_valid(body):enemy_defeated.emit(body)
	if not is_instance_valid(body):return
	if str(mob.kind)!=HOSTILE_KIND or str(mob.get("weapon",""))=="":
		body.queue_free()
		return
	# A corpse has no AI or active animation and does not obstruct movement.
	body.collision_layer=0
	body.collision_mask=0
	body.velocity=Vector3.ZERO
	var animation:AnimationPlayer=mob.get("animator",null) as AnimationPlayer
	if is_instance_valid(animation):animation.stop()
	var layer:AnimationTree=mob.get("layered",null) as AnimationTree
	if is_instance_valid(layer):layer.active=false
	var visual:=body.get_node_or_null("CharacterVisual") as Node3D
	if is_instance_valid(visual):
		visual.visible=true
		if not DEATH.play(visual):
			visual.rotation.z=1.3
			visual.position.y+=0.45
	var hint:=Label3D.new()
	hint.name="CorpseLootHint"
	hint.text="SEARCH CORPSE"
	hint.font_size=38
	hint.pixel_size=0.0036
	hint.billboard=BaseMaterial3D.BILLBOARD_ENABLED
	hint.position=Vector3(0,0.9,0)
	body.add_child(hint)
	var component_roll:=rng.randi_range(1,100)
	var component:="spell_diamond" if component_roll<=6 else "holy_water" if component_roll<=26 else ""
	corpses.append({"kind":str(mob.kind),"component":component,"body":body,"weapon":str(mob.get("weapon","")),"variant":int(mob.get("weapon_variant",0)),"enhancement":int(mob.get("weapon_enhancement",0)),"looted":false})
	var limit:=mobile_corpse_limit if OS.has_feature("android") or OS.get_environment("FOH_TEST_MOBILE_STARTUP")=="1" else CORPSE_LIMIT_DESKTOP
	while corpses.size()>limit:
		var oldest:Dictionary=corpses.pop_front()
		var old:Node3D=oldest.get("body",null)
		if is_instance_valid(old):old.queue_free()

func nearest_corpse(origin:Vector3,max_distance:float=LOOT_RANGE) -> Node3D:
	var selected:Node3D=null
	var nearest:=max_distance
	for corpse in corpses:
		if bool(corpse.get("looted",false)):continue
		var body:Node3D=corpse.get("body",null)
		if not is_instance_valid(body):continue
		var distance:=flat_distance(origin,body.global_position)
		if distance<nearest:
			nearest=distance
			selected=body
	return selected

func corpse_weapon(body:Node3D) -> Dictionary:
	if not is_instance_valid(body):return {}
	for corpse in corpses:
		if corpse.get("body",null)==body and not bool(corpse.get("looted",false)):
			return {"id":str(corpse.weapon),"variant":int(corpse.variant),"enhancement":int(corpse.get("enhancement",0)),"component":str(corpse.get("component","")),"kind":str(corpse.get("kind","Corpse"))}
	return {}

func claim_corpse_weapon(body:Node3D) -> bool:
	if not is_instance_valid(body):return false
	for corpse in corpses:
		if corpse.get("body",null)!=body or bool(corpse.get("looted",false)):continue
		corpse.looted=true
		var hint:=body.get_node_or_null("CorpseLootHint") as Label3D
		if is_instance_valid(hint):hint.text="SEARCHED"
		var weapon:=body.find_child(WEAPONS.ATTACHMENT_NAME,true,false)
		if is_instance_valid(weapon):weapon.hide()
		return true
	return false

func _mob_for(target:CharacterBody3D)->Dictionary:
	for mob in mobs:
		if mob.get("body",null)==target:
			return mob
	return {}

func _mob_athletics(mob:Dictionary)->int:
	var stats:Dictionary=mob.get("stats",{})
	return int(stats.get("athletics_bonus",CORE.modifier(int(stats.get("strength",10)))))

func _mob_acrobatics(mob:Dictionary)->int:
	var stats:Dictionary=mob.get("stats",{})
	return int(stats.get("acrobatics_bonus",CORE.modifier(int(stats.get("dexterity",10)))))

func apply_target_condition(target:CharacterBody3D,id:String,source:String="",
		duration:float=-1.0,save_ability:String="",save_dc:int=0)->bool:
	var mob:Dictionary=_mob_for(target)
	if bool(mob.get("training_dummy",false)):return false
	if mob.is_empty() or not CONDITIONS.valid_condition(id):
		return false
	mob["conditions"]=CONDITIONS.add_condition(mob.get("conditions",[]),
		id,source,duration,save_ability,save_dc)
	return true

func clear_target_condition(target:CharacterBody3D,id:String,source:String="")->void:
	var mob:Dictionary=_mob_for(target)
	if mob.is_empty():
		return
	mob["conditions"]=CONDITIONS.remove_condition(mob.get("conditions",[]),id,source)

## Enhance Ability and Enlarge give the player advantage on these checks.
func _player_check_advantage(ability:String)->bool:
	return is_instance_valid(world_lighting) and MORE.check_advantage(world_lighting,ability)

## Reduced creatures have disadvantage on Strength checks and saves.
func _shrunk(mob:Dictionary)->bool:
	return bool(mob.get("reduced",false))

func player_grapple(target:CharacterBody3D,attacker_size:String,free_hand:bool,
		athletics_bonus:int)->bool:
	var mob:Dictionary=_mob_for(target)
	if bool(mob.get("training_dummy",false)):return false
	if mob.is_empty() or not is_instance_valid(player):
		return false
	var distance:float=flat_distance(player.global_position,target.global_position)
	if not ACTIONS.grapple_allowed(attacker_size,str(mob.stats.get("size","Medium")),
			free_hand,distance<=5.0*FOOT):
		return false
	var defending:int=maxi(_mob_athletics(mob),_mob_acrobatics(mob))
	var contest:Dictionary=ACTIONS.opposed(rng,athletics_bonus,defending,
		_player_check_advantage("STR"),CONDITIONS.check_disadvantage(player_conditions),
		false,_shrunk(mob) or CONDITIONS.check_disadvantage(mob.get("conditions",[])))
	if bool(contest.success):
		apply_target_condition(target,"grappled","player")
	return bool(contest.success)

func clear_grapple_from_player(target:CharacterBody3D)->void:
	clear_target_condition(target,"grappled","player")

func player_shove(target:CharacterBody3D,attacker_size:String,athletics_bonus:int,
		knock_prone:bool=false)->bool:
	var mob:Dictionary=_mob_for(target)
	if bool(mob.get("training_dummy",false)):return false
	if mob.is_empty() or not is_instance_valid(player):
		return false
	var distance:float=flat_distance(player.global_position,target.global_position)
	if not ACTIONS.shove_allowed(attacker_size,str(mob.stats.get("size","Medium")),
			distance<=5.0*FOOT):
		return false
	var defender:int=maxi(_mob_athletics(mob),_mob_acrobatics(mob))
	var roll:Dictionary=ACTIONS.opposed(rng,athletics_bonus,defender,
		_player_check_advantage("STR"),CONDITIONS.check_disadvantage(player_conditions),
		false,_shrunk(mob) or CONDITIONS.check_disadvantage(mob.get("conditions",[])))
	if not bool(roll.success):
		return false
	if knock_prone:
		apply_target_condition(target,"prone","player shove")
	else:
		var away:Vector3=target.global_position-player.global_position
		away.y=0.0
		if away.length_squared()>0.001:
			target.move_and_collide(away.normalized()*5.0*FOOT)
	return true

func player_escape_grapple(attacker:CharacterBody3D,escape_bonus:int)->bool:
	var mob:Dictionary=_mob_for(attacker)
	if mob.is_empty() or not bool(mob.get("grappling_player",false)):
		return false
	var roll:Dictionary=ACTIONS.opposed(rng,escape_bonus,_mob_athletics(mob),
		_player_check_advantage("STR" if player_athletics_bonus>=player_acrobatics_bonus else "DEX"),CONDITIONS.check_disadvantage(player_conditions),
		false,_shrunk(mob) or CONDITIONS.check_disadvantage(mob.get("conditions",[])))
	if bool(roll.success):
		mob["grappling_player"]=false
	return bool(roll.success)

func _enemy_grapple(mob:Dictionary)->bool:
	if not ACTIONS.grapple_allowed(str(mob.stats.get("size","Medium")),
			player_size,true,flat_distance(mob.body.global_position,player.global_position)<=5.0*FOOT):
		return false
	if _sanctuary_blocks(mob,"action"):return true
	var roll:Dictionary=ACTIONS.opposed(rng,_mob_athletics(mob),
		maxi(player_athletics_bonus,player_acrobatics_bonus),
		false,_shrunk(mob) or CONDITIONS.check_disadvantage(mob.get("conditions",[])),
		_player_check_advantage("STR" if player_athletics_bonus>=player_acrobatics_bonus else "DEX"),CONDITIONS.check_disadvantage(player_conditions))
	mob["attack_cooldown"]=ACTIONS.ROUND_SECONDS
	if bool(roll.success):
		mob["grappling_player"]=true
		if on_player_grapple.is_valid():
			on_player_grapple.call(mob.body)
		if on_player_condition.is_valid():
			on_player_condition.call("grappled","enemy:%d" % (mob.body as CharacterBody3D).get_instance_id())
	return true

func _enemy_shove(mob:Dictionary)->bool:
	if not ACTIONS.shove_allowed(str(mob.stats.get("size","Medium")),
			player_size,flat_distance(mob.body.global_position,player.global_position)<=5.0*FOOT):
		return false
	if _sanctuary_blocks(mob,"action"):return true
	var roll:Dictionary=ACTIONS.opposed(rng,_mob_athletics(mob),
		maxi(player_athletics_bonus,player_acrobatics_bonus),
		false,_shrunk(mob) or CONDITIONS.check_disadvantage(mob.get("conditions",[])),
		_player_check_advantage("STR" if player_athletics_bonus>=player_acrobatics_bonus else "DEX"),CONDITIONS.check_disadvantage(player_conditions))
	mob["attack_cooldown"]=ACTIONS.ROUND_SECONDS
	if bool(roll.success):
		if on_player_condition.is_valid():
			on_player_condition.call("prone","enemy shove")
	return true

func _mob_repeat_save(row:Dictionary,mob:Dictionary)->bool:
	var ability:String=str(row.get("save_ability",""))
	var field:Dictionary={"STR":"strength","DEX":"dexterity","CON":"constitution",
		"INT":"intelligence","WIS":"wisdom","CHA":"charisma"}
	if not field.has(ability):
		return false
	var stats:Dictionary=mob.get("stats",{})
	var race:String=str(mob.get("race",""))
	var subrace:String=str(mob.get("subrace",""))
	var modifiers:Dictionary=CONDITIONS.saving_throw_modifiers(
		mob.get("conditions",[]),ability,race,subrace,row.get("tags",[]))
	if bool(modifiers.auto_fail):
		return false
	var score:int=int(stats.get(str(field[ability]),10))
	var roll:Dictionary=CORE.roll_d20(rng,CORE.modifier(score)-_bane_penalty(mob),
		bool(modifiers.advantage),bool(modifiers.disadvantage),race=="Halfling")
	return int(roll.total)>=int(row.get("save_dc",0))

func _enemy_reaction_attack(mob:Dictionary)->void:
	if bool(mob.get("training_dummy",false)):return
	if not ACTIONS.available(mob.get("actions",{}),mob.get("conditions",[]),"reaction"):
		return
	if CONDITIONS.has_condition(mob.get("conditions",[]),"blinded") or CONDITIONS.has_condition(player_conditions,"invisible"):
		return
	if mob.has("pacified") or _sanctuary_blocks(mob,"reaction"):return
	var stats:Dictionary=mob.stats
	var modifiers:Dictionary=CONDITIONS.attack_modifiers(
		mob.get("conditions",[]),player_conditions,
		flat_distance(mob.body.global_position,player.global_position)/FOOT,
		true,not CONDITIONS.has_condition(mob.get("conditions",[]),"invisible"),true,player_dodging)
	var disadvantage:bool=bool(modifiers.disadvantage) or _protection_disadvantage(mob) or mob.has("chill_undead_left") or _blurred(mob)
	if is_instance_valid(world_lighting) and world_lighting.try_warding_flare(mob.body,disadvantage,"blinded" in stats.get("condition_immunities",[])):
		disadvantage=true
	var roll:Dictionary=COMBAT.attack_roll_with_advantage(rng,int(stats.attack_bonus)-_bane_penalty(mob),player_ac,
		bool(modifiers.advantage) or (is_instance_valid(world_lighting) and world_lighting._faerie_fire_marks(player) and mob_can_see_player(mob)),disadvantage)
	if is_instance_valid(world_lighting) and world_lighting.try_shield_reaction(roll):
		roll["hit"]=false
	var critical:bool=bool(roll.critical) or (bool(roll.hit) and bool(modifiers.auto_critical))
	if _struck_copy(mob,int(roll.total)):roll["hit"]=false
	var damage:int=CORE.apply_damage(MORE.enemy_damage(rng,mob,COMBAT.damage_roll(rng,stats,critical),false),
		str(stats.get("attack_type","")),player_resistances) if bool(roll.hit) else 0
	if bool(roll.hit) and _player_resists_weapon_damage(stats):
		damage=int(damage/2)
	mob["actions"]=ACTIONS.spend(mob.get("actions",{}),"reaction")
	attack_events+=1
	_set_anim(mob,"attack")
	if on_player_hit.is_valid():
		on_player_hit.call(str(mob.kind),bool(roll.hit),damage,
			str(stats.attack_label)+" (opportunity)",(mob.body as CharacterBody3D).global_position)

func resolve_player_movement(before:Vector3,after:Vector3,disengaged:bool)->void:
	if disengaged or not is_instance_valid(player):
		return
	for mob in mobs:
		var body:CharacterBody3D=mob.get("body",null)
		if not is_instance_valid(body) or int(mob.get("hp",0))<=0:
			continue
		if mob.has("turned_left"):continue # a turned creature takes no reactions
		var reach:float=float(mob.stats.get("reach_ft",5))*FOOT
		if flat_distance(before,body.global_position)<=reach and flat_distance(after,body.global_position)>reach:
			_enemy_reaction_attack(mob)
			# A single opponent can use only one reaction every six seconds.

func _player_resists_weapon_damage(stats:Dictionary)->bool:
	return CONDITIONS.all_damage_resistant(player_conditions) or (is_instance_valid(world_lighting) and world_lighting.class_effect_active("Blade Ward") and str(stats.get("attack_type","")) in ["bludgeoning","piercing","slashing"])

func _protection_disadvantage(mob:Dictionary)->bool:
	return is_instance_valid(world_lighting) and world_lighting.protected_from_creature(mob)

func _blurred(mob:Dictionary)->bool:
	return is_instance_valid(world_lighting) and MORE.blurred(world_lighting,mob)

## Mirror Image: an attack aimed at a copy never reaches the player, and may break the copy.
func _struck_copy(mob:Dictionary,total:int)->bool:
	if not is_instance_valid(world_lighting) or not MORE.strikes_copy(world_lighting,mob):return false
	if total>=MORE.copy_ac(world_lighting):MORE.break_copy(world_lighting)
	return true

func _sanctuary_blocks(mob:Dictionary,cost:String)->bool:
	if not is_instance_valid(world_lighting) or not world_lighting.class_effect_active("Sanctuary"):return false
	var dc:int=world_lighting.CLASS_CASTING.save_dc(world_lighting._hero_class,world_lighting.player_character.get("scores",{}))
	if _mob_saves_against_spell(mob,"WIS",dc):return false
	mob["actions"]=ACTIONS.spend(mob.get("actions",{}),cost)
	if cost=="action":mob["attack_cooldown"]=ACTIONS.ROUND_SECONDS
	return true

## Another creature able to act within 5 feet of the player.
func _ally_beside_player(attacker:Dictionary)->bool:
	for other in mobs:
		if other.get("body",null)==attacker.get("body",null) or bool(other.get("training_dummy",false)):continue
		var body:CharacterBody3D=other.get("body",null)
		if not is_instance_valid(body) or int(other.get("hp",0))<=0:continue
		if flat_distance(body.global_position,player.global_position)<=5.0*FOOT+0.3 and CONDITIONS.can_act(other.get("conditions",[])):
			return true
	return false

## 2014 PHB: a ranged attack roll has disadvantage while a hostile creature that
## can see the attacker and is able to act stands within 5 feet of it. Archers and
## spellcasters mark their attacks with stats.ranged_attack. (The player's own
## ranged weapon and spell attacks follow the same rule in world_player_combat.gd.)
func _ranged_attack_pressed(mob:Dictionary)->bool:
	if not bool(mob.get("stats",{}).get("ranged_attack",false)):return false
	if not is_instance_valid(player) or not is_instance_valid(mob.get("body",null)):return false
	if flat_distance(mob.body.global_position,player.global_position)>5.0*FOOT:return false
	if not CONDITIONS.can_act(player_conditions):return false
	return not is_instance_valid(world_lighting) or world_lighting._player_can_see(mob.body)

## The throw: the creature winds up, the boulder leaves its hands partway through the
## animation, flies to the player, and the hit (or miss) lands when it arrives.
const THROW_RELEASE:=0.62
const BOULDER_SPEED:=16.0
const ARROW_SPEED:=32.0
var pending_throws:Array=[]

func _start_throw(mob:Dictionary,hit:bool,damage:int,label:String)->void:
	_set_anim(mob,"throw")
	var seconds:float=float(mob.stats.get("throw_seconds",SEWER_ENEMIES.THROW_SECONDS))
	mob.attack_anim=seconds
	if bool(mob.get("hidden",false)):
		mob["hidden"]=false
		mob["spotted_by_player"]=true
	pending_throws.append({"mob":mob,"wait":seconds*THROW_RELEASE,"hit":hit,"damage":damage,"label":label,"rock":null})

func _update_throws(delta:float)->void:
	for index in range(pending_throws.size()-1,-1,-1):
		var throw:Dictionary=pending_throws[index]
		var mob:Dictionary=throw.mob
		var body:Node3D=mob.get("body",null) as Node3D
		if not is_instance_valid(body) or int(mob.hp)<=0 or not is_instance_valid(player):
			if is_instance_valid(throw.rock):(throw.rock as Node).queue_free()
			pending_throws.remove_at(index)
			continue
		if throw.rock==null:
			throw.wait=float(throw.wait)-delta*float(gameplay_speed)
			if float(throw.wait)>0.0:continue
			var rock:=MeshInstance3D.new()
			var arrow:bool=str(mob.stats.get("thrown_projectile",""))=="arrow"
			var material:=StandardMaterial3D.new()
			if arrow:
				var shaft:=CylinderMesh.new()
				shaft.top_radius=0.015
				shaft.bottom_radius=0.015
				shaft.height=0.9
				rock.mesh=shaft
				material.albedo_color=Color(0.55,0.42,0.28)
			else:
				var ball:=SphereMesh.new()
				ball.radius=0.32
				ball.height=0.64
				rock.mesh=ball
				material.albedo_color=Color(0.42,0.38,0.33)
			material.roughness=1.0
			rock.material_override=material
			add_child(rock)
			rock.global_position=body.global_position+Vector3(0.0,1.3 if arrow else 2.4,0.0)-body.global_transform.basis.z*0.2
			throw["arrow"]=arrow
			throw.rock=rock
			continue
		var rock_node:Node3D=throw.rock
		var target:Vector3=player.global_position+Vector3(0.0,1.0,0.0)
		var to_target:Vector3=target-rock_node.global_position
		var flying_arrow:bool=bool(throw.get("arrow",false))
		var step:float=(ARROW_SPEED if flying_arrow else BOULDER_SPEED)*delta*float(gameplay_speed)
		if flying_arrow:
			if to_target.length()>0.01:
				# The shaft's long axis (Y) points along the flight.
				rock_node.global_transform.basis=Basis(Quaternion(Vector3.UP,to_target.normalized()))
		else:
			rock_node.rotate_x(delta*6.0)
		if to_target.length()<=maxf(step,0.5):
			rock_node.queue_free()
			pending_throws.remove_at(index)
			if on_player_hit.is_valid():
				on_player_hit.call(str(mob.kind),bool(throw.hit),int(throw.damage),str(throw.label),body.global_position)
		else:
			rock_node.global_position+=to_target.normalized()*step

## Companions the player has conjured (cannon, steel defender). Each is a Node3D with `hp`, `ac`
## and `take_hit(damage)`. A hostile creature that finds one nearer than the player fights it instead.
var decoys:Array=[]

func _nearest_decoy(from:Vector3,max_distance:float)->Node3D:
	var best:Node3D=null
	var best_distance:=max_distance
	for decoy in decoys:
		if not is_instance_valid(decoy) or int(decoy.hp)<=0:continue
		var d:float=flat_distance(from,decoy.global_position)
		if d<best_distance:
			best=decoy
			best_distance=d
	return best

func _decoy_engaged(mob:Dictionary,player_distance:float)->bool:
	var body:CharacterBody3D=mob.body
	var decoy:=_nearest_decoy(body.global_position,player_distance)
	if decoy==null:return false
	var stats:Dictionary=mob.stats
	var toward:Vector3=decoy.global_position-body.global_position
	toward.y=0.0
	var distance:float=toward.length()
	var thrown:bool=bool(stats.get("thrown_attack",false))
	var reach:float=float(stats.reach_ft)*FOOT*0.90
	var in_range:bool=distance<=reach or (thrown and distance<=float(stats.thrown_range_ft)*FOOT)
	mob["decoy_dir"]=Vector3.ZERO if in_range else toward.normalized()
	mob["decoy_face"]=toward.normalized()
	if in_range and float(mob.attack_cooldown)<=0.0 and ACTIONS.available(mob.get("actions",{}),mob.get("conditions",[])) and CONDITIONS.can_act(mob.get("conditions",[])):
		var attack:Dictionary=stats
		if thrown and distance>reach:
			attack=stats.duplicate()
			attack["damage_dice"]=int(stats.thrown_dice)
			attack["damage_sides"]=int(stats.thrown_sides)
			attack["damage_bonus"]=int(stats.thrown_bonus)
		var roll:Dictionary=COMBAT.attack_roll_with_advantage(rng,int(stats.attack_bonus)-_bane_penalty(mob),int(decoy.ac))
		var damage:int=COMBAT.damage_roll(rng,attack,bool(roll.critical)) if bool(roll.hit) else 0
		mob.attack_cooldown=ACTIONS.ROUND_SECONDS
		mob["actions"]=ACTIONS.spend(mob.get("actions",{}))
		attack_events+=1
		_set_anim(mob,"attack")
		decoy.take_hit(damage,str(mob.kind),bool(roll.hit))
	return true

func _enemy_attack(mob: Dictionary) -> void:
	if bool(mob.get("training_dummy",false)):return
	if not CONDITIONS.can_act(mob.get("conditions",[])) or mob.has("pacified"):return
	if _sanctuary_blocks(mob,"action"):return
	for charm in CONDITIONS.sources(mob.get("conditions",[]),"charmed"):
		if str(charm.get("source",""))=="player":return
	var stats: Dictionary = mob.stats
	# A creature with a thrown attack hurls it when the player is beyond reach.
	var throw_ft:float=flat_distance(mob.body.global_position,player.global_position)/FOOT
	var thrown:bool=bool(stats.get("thrown_attack",false)) and throw_ft>float(stats.reach_ft)*0.9
	var damage_stats:Dictionary=stats
	if thrown:
		damage_stats=stats.duplicate()
		damage_stats["damage_dice"]=int(stats.thrown_dice)
		damage_stats["damage_sides"]=int(stats.thrown_sides)
		damage_stats["damage_bonus"]=int(stats.thrown_bonus)
		damage_stats["attack_type"]="bludgeoning"
	var racial:Dictionary=mob.get("racial_profile",{})
	var modifiers:Dictionary=CONDITIONS.attack_modifiers(mob.get("conditions",[]),player_conditions,
		flat_distance(mob.body.global_position,player.global_position)/FOOT,
		mob_can_see_player(mob),
		world_lighting._player_can_see(mob.body) if is_instance_valid(world_lighting) else not CONDITIONS.has_condition(mob.get("conditions",[]),"invisible"),true,player_dodging)
	var vision_penalty:bool=false
	if is_instance_valid(world_lighting):
		var distance_ft:float=flat_distance(mob.body.global_position,player.global_position)/FOOT
		vision_penalty=LIGHTING.sunlight_disadvantage(racial,world_lighting._sunlight_at(mob.body.global_position),world_lighting._sunlight_at(player.global_position))
	var disadvantage:bool=bool(modifiers.disadvantage) or vision_penalty or _protection_disadvantage(mob) or mob.has("chill_undead_left") or _blurred(mob) or _ranged_attack_pressed(mob) or (thrown and throw_ft>float(stats.thrown_range_ft))
	if is_instance_valid(world_lighting) and world_lighting.try_warding_flare(mob.body,disadvantage,"blinded" in stats.get("condition_immunities",[])):
		disadvantage=true
	var roll:Dictionary=COMBAT.attack_roll_with_advantage(rng,int(stats.attack_bonus)-_bane_penalty(mob),player_ac,
		bool(modifiers.advantage) or (bool(stats.get("pack_tactics",false)) and _ally_beside_player(mob)) or (is_instance_valid(world_lighting) and world_lighting._faerie_fire_marks(player) and mob_can_see_player(mob)),disadvantage,str(racial.get("race",""))=="Halfling")
	last_attack_roll_text="rolled %d%+d=%d vs AC %d" % [int(roll.natural),int(roll.total)-int(roll.natural),int(roll.total),player_ac]
	if is_instance_valid(world_lighting) and world_lighting.try_shield_reaction(roll):
		roll["hit"]=false
		last_attack_roll_text+=" (Shield)"
	if _struck_copy(mob,int(roll.total)):
		roll["hit"]=false
		roll["critical"]=false
		last_attack_roll_text+=" (aimed at a copy)"
	roll["critical"]=bool(roll.critical) or (bool(roll.hit) and bool(modifiers.auto_critical))
	var hit: bool = bool(roll.hit)
	var rolled:int=COMBAT.damage_roll(rng, damage_stats, bool(roll.critical)) if hit else 0
	# 2014 Martial Advantage: extra dice once a turn with an ally beside the target.
	if hit and int(stats.get("martial_advantage_dice",0))>0 and _ally_beside_player(mob):
		for die in int(stats.martial_advantage_dice)*(2 if bool(roll.critical) else 1):rolled+=rng.randi_range(1,6)
	rolled=MORE.enemy_damage(rng,mob,rolled,thrown or bool(stats.get("ranged_attack",false)))
	var damage:int=CORE.apply_damage(rolled,str(damage_stats.get("attack_type","")),player_resistances) if hit else 0
	if hit and _player_resists_weapon_damage(stats):damage=int(damage/2)
	mob.attack_cooldown = ACTIONS.ROUND_SECONDS
	mob["actions"]=ACTIONS.spend(mob.get("actions",{}))
	attack_events += 1
	if thrown:
		_start_throw(mob,hit,damage,str(stats.get("thrown_label","Boulder")))
		return
	_set_anim(mob, "attack")
	var animator:AnimationPlayer=mob.animator
	# Reserve 0.48 s solely for the Beetle's authored physical lunge.
	# Every other creature plays its complete imported attack clip.
	var layered:AnimationTree=mob.get("layered",null) as AnimationTree
	mob.attack_anim=float(stats.attack_interval) if is_instance_valid(layered) else 0.48 if str(mob.kind)=="Fire Beetle" else 0.0
	if not is_instance_valid(layered) and str(mob.kind)!="Fire Beetle" and is_instance_valid(animator):
		var clip_name:String=animator.current_animation
		if animator.has_animation(clip_name):
			# The clip is sped up to fit the original attack interval; use its
			# actual playback duration, not its unscaled source length.
			var rate:float=maxf(absf(animator.get_playing_speed()),0.01)
			mob.attack_anim=maxf(animator.get_animation(clip_name).length/rate,0.01)
	if bool(mob.get("hidden",false)):
		mob["hidden"]=false
		mob["spotted_by_player"]=true
	if on_player_hit.is_valid():
		on_player_hit.call(str(mob.kind), hit, damage, str(stats.attack_label),(mob.body as CharacterBody3D).global_position)

# Separate scheduling from movement so the spawn-distance regression checks
# initial positions, not positions after one or more AI movement ticks.
func _advance_initial_spawn(delta: float) -> void:
	if initial_remaining <= 0: return
	initial_timer -= delta
	if initial_timer > 0.0 or not _startup_assets_ready(): return
	if arena_mode:
		_spawn(TWIG_BLIGHT,"Twig Blight")
	elif initial_index == 0:
		_spawn(BEETLE,"Fire Beetle")
	elif initial_index == 1:
		_spawn(TWIG_BLIGHT,"Twig Blight")
	else:
		_spawn_random()
	initial_index += 1
	initial_remaining -= 1
	initial_timer = INITIAL_SPAWN_INTERVAL
	if initial_remaining == 0:
		spawn_clock = 0.0

func _physics_process(delta: float) -> void:
	if not initial_population or not is_instance_valid(player): return
	# Continue staged spawning under loading overlay; suspend combat, patrol and
	# physics decisions whenever gameplay/menu/focus is paused.
	if is_instance_valid(world_lighting) and world_lighting._simulation_blocked():return
	ai_clock += delta*float(gameplay_speed)
	_update_throws(delta)
	var phone:bool=OS.has_feature("android") or OS.get_environment("FOH_TEST_MOBILE_STARTUP")=="1"
	if phone:mobile_ai_tick+=1
	if initial_remaining > 0:
		_advance_initial_spawn(delta)
	else:
		spawn_clock += delta*float(gameplay_speed)
		if spawn_clock >= SPAWN_INTERVAL:
			spawn_clock = 0.0
			if not encounter_only and not single_enemy_test and mobs.size() < (3 if arena_mode else MAX_ENEMIES):
				_spawn_random()
	for index in range(mobs.size()-1,-1,-1):
		var mob: Dictionary = mobs[index]
		var body: CharacterBody3D = mob.body
		if not is_instance_valid(body):
			mobs.remove_at(index)
			continue
		var distance := flat_distance(body.global_position,player.global_position)
		# Sleep only distant rendering/animation, never D&D combat or motion.
		if OS.has_feature("android") or OS.get_environment("FOH_TEST_MOBILE_STARTUP") == "1":
			var sleeping: bool = bool(mob.get("mobile_anim_sleeping",false))
			var should_sleep: bool = distance > (mobile_visual_wake_range if sleeping else mobile_visual_range)
			# A creature on the move keeps its walk within sight, or it slides.
			if should_sleep and distance<=MOVING_ANIMATION_RANGE and Vector2(body.velocity.x,body.velocity.z).length_squared()>0.01:
				should_sleep=false
			# Always clear legacy visual sleep hiding, even when a creature
			# was already sleeping before this frame. Only animation is throttled.
			var visual := body.get_node_or_null("CharacterVisual") as Node3D
			if is_instance_valid(visual) and not visual.visible:visual.visible=true
			if sleeping != should_sleep:
				mob.mobile_anim_sleeping = should_sleep
				var track := mob.get("layered",null) as AnimationTree
				if is_instance_valid(track): track.active = not should_sleep
				var animation := mob.get("animator",null) as AnimationPlayer
				if is_instance_valid(animation):
					if should_sleep: animation.pause()
					elif not is_instance_valid(track): animation.play()
				if not should_sleep: mob.last_anim_state = ""
		var should_sleep:bool=bool(mob.get("mobile_anim_sleeping",false))
		# Limit only low-priority idle/walking animation evaluation. Attacks
		# remain continuous at the original rate near combat, and time advances
		# by the accumulated delta when the visual is updated again.
		if phone and mobile_enemy_anim_fps>0.0 and not should_sleep:
			var anim_tree:AnimationTree=mob.get("layered",null) as AnimationTree
			var idle_visual:bool=not bool((mob.get("stats",{}) as Dictionary).get("aggressive",false)) or distance>3.5
			var attack_active:bool=float(mob.get("attack_anim",0.0))>0.0
			if is_instance_valid(anim_tree) and idle_visual and not attack_active:
				# Throttle the tree itself rather than leaving it active at 60Hz.
				# MANUAL mode means Godot cannot evaluate it between our updates.
				anim_tree.process_callback=AnimationTree.ANIMATION_PROCESS_MANUAL
				mob.mobile_anim_elapsed=float(mob.get("mobile_anim_elapsed",0.0))+delta
				if float(mob.mobile_anim_elapsed)>=1.0/mobile_enemy_anim_fps:
					anim_tree.advance(float(mob.mobile_anim_elapsed))
					mob.mobile_anim_elapsed=0.0
			elif is_instance_valid(anim_tree):
				if anim_tree.process_callback==AnimationTree.ANIMATION_PROCESS_MANUAL:
					anim_tree.advance(float(mob.get("mobile_anim_elapsed",0.0)))
					mob.mobile_anim_elapsed=0.0
					anim_tree.process_callback=AnimationTree.ANIMATION_PROCESS_IDLE
		if distance > MAX_RANGE and not bool(mob.get("native_bounty",false)) and not mob.has("stays"):
			body.queue_free()
			mobs.remove_at(index)
			continue
		# Throttle only distant phone enemies, never enemies in combat reach,
		# and never alter total population or their authored race/weapon meshes.
		# Timers and motion are advanced by the accumulated real timestep.
		var tick_delta:float=delta
		if phone and bool(mob.mobile_anim_sleeping):
			mob["mobile_ai_accumulated"]=float(mob.get("mobile_ai_accumulated",0.0))+delta
			if mobile_ai_tick%MOBILE_DISTANT_AI_INTERVAL!=0:
				continue
			tick_delta=float(mob.mobile_ai_accumulated)
			mob.mobile_ai_accumulated=0.0
		elif mob.has("mobile_ai_accumulated"):
			tick_delta+=float(mob.mobile_ai_accumulated)
			mob.mobile_ai_accumulated=0.0
		if is_instance_valid(world_lighting):
			if not mob.has("step_from"):VOICES.prepare(str(mob.kind))
			FOOTSTEPS.moved(world_lighting,mob,body.global_position,str(mob.kind))
		mob.attack_cooldown = maxf(0.0, float(mob.attack_cooldown)-tick_delta*float(gameplay_speed))
		advance_spell_timers(mob,tick_delta*float(gameplay_speed))
		mob["conditions"]=CONDITIONS.advance(mob.get("conditions",[]),tick_delta*float(gameplay_speed))
		mob["conditions"]=CONDITIONS.resolve_repeat_saves(mob.conditions,tick_delta*float(gameplay_speed),_mob_repeat_save.bind(mob))
		mob["actions"]=ACTIONS.tick(mob.get("actions",{}),tick_delta*float(gameplay_speed))
		_begin_mob_command(mob)
		if bool(mob.get("grappling_player",false)) and distance>5.0*FOOT:
			mob["grappling_player"]=false
			if on_player_grapple_ended.is_valid():on_player_grapple_ended.call(body)
		mob.attack_anim = maxf(0.0, float(mob.attack_anim)-tick_delta)
		# Keep the upper-body strike's visual lifetime synchronized with the
		# existing combat interval; lower-body locomotion never stops.
		var motion_layer:AnimationTree=mob.get("layered",null) as AnimationTree
		if is_instance_valid(motion_layer):LAYERED.step(motion_layer,tick_delta)
		mob.timer = float(mob.timer)-tick_delta*float(gameplay_speed)
		if float(mob.timer)<=0.0:
			mob.timer = rng.randf_range(1.5,4.0)
			var move_angle := rng.randf_range(0.0,TAU)
			mob.direction = Vector3(cos(move_angle),0,sin(move_angle)) if rng.randf()>0.5 else Vector3.ZERO
		var stats: Dictionary = mob.stats
		var hostile:bool=(bool(stats.aggressive) or bool(mob.provoked)) and distance<=float(stats.notice_m)
		# A ranged hit pulls only the struck bounty guard; untouched guards stay put.
		if bool(mob.get("native_bounty",false)) and bool(mob.provoked):hostile=true
		var contact:bool=mob_can_see_player(mob) if is_instance_valid(world_lighting) else true
		if hostile:hostile=contact
		if mob.has("pacified"):
			# Charmed or calmed: it neither attacks nor hunts for the player.
			hostile=false
			mob["awareness"]="unaware"
			mob["awareness_timer"]=0.0
		mob["awareness_timer"]=maxf(0.0,float(mob.get("awareness_timer",0.0))-tick_delta*float(gameplay_speed))
		mob["search_cooldown"]=maxf(0.0,float(mob.get("search_cooldown",0.0))-tick_delta*float(gameplay_speed))
		if hostile:
			if not bool(mob.get("noticed_player",false)):
				mob["noticed_player"]=true
				if is_instance_valid(world_lighting):FOOTSTEPS.noticed(world_lighting,str(mob.kind),body.global_position)
			mob["awareness"]="detected"
			mob["last_known"]=player.global_position
			mob["awareness_timer"]=STEALTH.AWARENESS_SECONDS
		elif str(mob.get("awareness",""))=="detected":
			mob["awareness"]="searching"
		if float(mob.awareness_timer)<=0.0 and not hostile:
			mob["awareness"]="unaware"
			mob["noticed_player"]=false
		var direction: Vector3 = _wander(mob,body)
		mob.erase("decoy_face")
		var command:=str(mob.get("command_active","")) if mob.has("command_left") else ""
		if command!="":
			var approach:=player.global_position-body.global_position
			approach.y=0.0
			direction=Vector3.ZERO
			if command=="Approach" and distance>5.0*FOOT:direction=approach.normalized()
			if command=="Flee":direction=-approach.normalized()
		elif (hostile or (bool(mob.provoked) and not mob.has("pacified"))) and _decoy_engaged(mob,distance if hostile else float(stats.notice_m)):
			# A companion or ally is nearer than the player, or the only one in reach.
			direction=mob.get("decoy_dir",Vector3.ZERO)
		elif hostile:
			direction = player.global_position-body.global_position
			direction.y=0.0
			direction = direction.normalized()
			if bool(stats.get("thrown_attack",false)) and distance>float(stats.reach_ft)*FOOT*0.90 and distance<=float(stats.thrown_long_range_ft)*FOOT:
				# A thrower plants its feet and hurls boulders; it only closes in when you are close.
				# Beyond normal range between throws it walks closer; inside it, it holds still.
				if distance<=float(stats.thrown_range_ft)*FOOT or float(mob.get("attack_anim",0.0))>0.0:direction=Vector3.ZERO
				if float(mob.attack_cooldown)<=0.0 and ACTIONS.available(mob.get("actions",{}),mob.get("conditions",[])):
					direction=Vector3.ZERO
					_enemy_attack(mob)
			elif distance <= float(stats.reach_ft)*FOOT*0.90:
				direction=Vector3.ZERO
				if float(mob.attack_cooldown)<=0.0 and ACTIONS.available(mob.get("actions",{}),mob.get("conditions",[])):
					# NPCs use the same six-second action budget as player characters.
					if str(mob.kind)==HOSTILE_KIND and not bool(mob.get("grappling_player",false)) and rng.randf()<0.10:
						if not _enemy_grapple(mob):_enemy_attack(mob)
					elif str(mob.kind)==HOSTILE_KIND and rng.randf()<0.06:
						if not _enemy_shove(mob):_enemy_attack(mob)
					else:_enemy_attack(mob)
		elif str(mob.get("awareness","")) in ["suspicious","searching"]:
			var investigate:Vector3=mob.get("last_known",body.global_position)-body.global_position
			investigate.y=0.0
			direction=investigate.normalized() if investigate.length()>1.3 else Vector3.ZERO
			if investigate.length()<=5.0 and float(mob.search_cooldown)<=0.0 and ACTIONS.available(mob.get("actions",{}),mob.get("conditions",[])):
				mob["awareness"]="searching"
				mob["actions"]=ACTIONS.spend(mob.get("actions",{}))
				mob["search_cooldown"]=ACTIONS.ROUND_SECONDS
				var die:Dictionary=STEALTH.perception(rng,CORE.modifier(int(stats.get("wisdom",10))),
					false,false,str(mob.get("race",""))=="Halfling")
				if mob_raw_can_see_player(mob) and is_instance_valid(world_lighting) and bool(world_lighting.player_hidden) and STEALTH.notice_hidden(int(world_lighting.player_stealth_total),int(die.total)):
					mob["player_detected"]=true
					mob["awareness"]="detected"
		if str(mob.get("awareness",""))=="searching" and not bool(mob.get("hidden",false)) and distance<10.0 and float(mob.get("search_cooldown",0.0))<=0.0 and rng.randf()<0.04:
			mob_hide(mob)
		var condition_state:Array=mob.get("conditions",[])
		var npc_actions:Dictionary=mob.get("actions",{})
		if CONDITIONS.has_condition(condition_state,"frightened"):
			for fear in CONDITIONS.sources(condition_state,"frightened"):
				if str(fear.get("source",""))=="player" and direction.dot(player.global_position-body.global_position)>0.0:
					direction=Vector3.ZERO
		var walking_factor:float=CONDITIONS.movement_factor(condition_state,npc_actions,CONDITIONS.has_condition(condition_state,"prone"))
		if is_instance_valid(world_lighting):walking_factor*=world_lighting.grease_movement_factor(body.global_position)
		if float(mob.get("frost_slow_left",0.0))>0.0:
			var speed_ft:=float(mob.get("stats",{}).get("speed_ft",30))
			walking_factor*=maxf(0.0,speed_ft-10.0)/maxf(1.0,speed_ft)
		# Moving closer against a Gust of Wind costs double.
		if mob.has("gust_left") and direction.dot(player.global_position-body.global_position)>0.0:walking_factor*=0.5
		if command=="Flee" and not mob.has("turned_left"):walking_factor*=2.0
		if command=="Grovel":walking_factor=0.0
		if command!="Grovel" and CONDITIONS.has_condition(condition_state,"prone") and walking_factor>0.0:
			if float(mob.get("standing_left",0.0))<=0.0:mob["standing_left"]=3.0
		if float(mob.get("standing_left",0.0))>0.0:
			mob["standing_left"]=maxf(0.0,float(mob.standing_left)-tick_delta*float(gameplay_speed))
			walking_factor=0.0
			if float(mob.standing_left)<=0.0:mob["conditions"]=CONDITIONS.remove_condition(condition_state,"prone")
		var detour_left:float=float(mob.get("detour_left",0.0))
		if detour_left>0.0 and direction.length_squared()>0.01:
			mob["detour_left"]=detour_left-tick_delta
			direction=direction.rotated(Vector3.UP,float(mob.get("detour_sign",1.0))*SCENERY_DETOUR_ANGLE)
		body.velocity.x = direction.x*float(mob.speed)*walking_factor
		body.velocity.z = direction.z*float(mob.speed)*walking_factor
		body.velocity.y = -0.5 if body.is_on_floor() else body.velocity.y-9.8*tick_delta
		var prior_position:Vector3=body.global_position
		body.move_and_slide()
		if mob.has("stays"):
			# Far from the player the Wilds has no ground collision yet.
			var ground:float=preload("res://procedural_expedition_data.gd").height_at(body.global_position.x,body.global_position.z)
			if world_lighting!=null and world_lighting.get("procedural_expedition_mode")==true and body.global_position.y<ground:
				body.global_position.y=ground
				body.velocity.y=0.0
		_detour_if_blocked_by_scenery(mob,body,direction,prior_position,float(mob.speed)*walking_factor*tick_delta)
		if on_player_opportunity.is_valid() and not CONDITIONS.has_condition(mob.get("conditions",[]),"invisible") and float((mob.get("actions",{}) as Dictionary).get("disengage",0.0))<=0.0:
			var player_reach:float=5.0*FOOT
			if flat_distance(prior_position,player.global_position)<=player_reach and flat_distance(body.global_position,player.global_position)>player_reach:
				on_player_opportunity.call(body)
		var facing: Vector3 = direction
		if mob.has("decoy_face") and facing.length_squared()<0.05:facing=mob.decoy_face
		if hostile and facing.length_squared()<0.05:
			facing=player.global_position-body.global_position
			facing.y=0.0
		if facing.length_squared()>0.05:
			body.rotation.y=atan2(-facing.x,-facing.z)
		if str(mob.kind) == "Fire Beetle":
			# No native Bite clip exists; a short physical lunge clearly marks
			# its attack without modifying its 27-bone skeleton or Walk clip.
			var beetle_visual := body.get_node_or_null("CharacterVisual") as Node3D
			if beetle_visual != null:
				var phase := (0.48-float(mob.attack_anim))/0.48
				var distance_lunge := 0.15*sin(clampf(phase,0.0,1.0)*PI) if float(mob.attack_anim)>0.0 else 0.0
				beetle_visual.position = mob.visual_rest_position + Vector3(0,0,-distance_lunge)
		# Layered humanoids always update locomotion, including while their
		# upper-body one-shot is active; other enemies retain the old rule.
		var layered:AnimationTree=mob.get("layered",null) as AnimationTree
		if not bool(mob.get("mobile_anim_sleeping",false)) and (is_instance_valid(layered) or (float(mob.attack_anim)<=0.0 and not _is_visual_attack_playing(mob))):
			_set_anim(mob,"walk" if direction.length_squared()>0.05 else "idle")

# Backward-compatible manual attack entrypoint, now doing real hit and damage
# rolls rather than instantly deleting a creature on every button press.
func defeat_nearest(range_meters: float) -> bool:
	if not is_instance_valid(player): return false
	var nearest := nearest_target(player.global_position, range_meters)
	if nearest == null: return false
	var result := damage_target(nearest, COMBAT.TEST_PLAYER)
	return bool(result.get("defeated",false))

func register_training_targets(targets:Node3D,hero:CharacterBody3D)->void:
	player=hero
	for body in targets.get_children():
		if not body is CharacterBody3D or not body.has_method("react_to_hit"):continue
		if not mob_for_target(body).is_empty():continue
		var stats:Dictionary={"ac":10,"hp":100,"size":"Medium","creature_type":"object","strength":10,"dexterity":10,"constitution":10,"intelligence":1,"wisdom":1,"charisma":1,"speed_ft":0,"notice_m":0.0,"aggressive":false,"xp":0}
		mobs.append({"body":body,"kind":"Training Dummy","training_dummy":true,"stats":stats,"hp":100,"max_hp":100,"base_max_hp":100,
			"conditions":[],"actions":ACTIONS.initial(),"concentration":{},"racial_profile":{},"race":"","subrace":"","weapon":"",
			"provoked":false,"awareness":"unaware","hidden":false,"player_detected":false,"spotted_by_player":true,
			"grappling_player":false,"animator":null,"layered":null,"attack_anim":0.0})
