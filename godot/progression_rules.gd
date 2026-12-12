extends RefCounted
## Leveling (2014 D&D 5e numbers), run the way the game is designed:
## - Missions (bounties, sewers): every run starts at level 1 and earns XP.
## - Hub and Eclipsed Wilds: the character is at the highest level they have
##   reached on a mission. No XP is earned outside missions.
## Each character is tracked separately. Level 3 is the highest so far.
const REST:=preload("res://rest_rules.gd")
const SAVE:="user://progression.cfg"
const THRESHOLDS:=[0,300,900] # XP needed for level 1, 2 and 3 (2014 values)
## Everything gives half of its Monster Manual experience, rounded up
## (a 25 XP kobold gives 13, a 10 XP beetle gives 5, a 50 XP skeleton gives 25).
const XP_PERCENT:=50

static func scaled_xp(amount:int)->int:
	if amount<=0:return 0
	return (amount*XP_PERCENT+99)/100

const FULL_CASTERS:=["Bard","Cleric","Druid","Sorcerer","Wizard"]

static func _read()->ConfigFile:
	var cfg:=ConfigFile.new()
	cfg.load(SAVE)
	return cfg

static func _write(cfg:ConfigFile)->bool:
	if cfg.save(SAVE)==OK:return true
	push_error("Could not save experience")
	return false

## XP earned so far on the current mission.
static func xp(owner:String)->int:
	return int(_read().get_value("run_xp",owner,0))

static func best_level(owner:String)->int:
	return int(_read().get_value("best_level",owner,1))

static func is_mission(game:Node)->bool:
	return (game.bounty_area_mode or game.sewer_mode) and not game.combat_arena_mode and not game.testing_branch_room

## Walking through the portal on a mission: XP starts over, so level 1.
static func start_mission(owner:String)->void:
	var cfg:=_read()
	cfg.set_value("run_xp",owner,0)
	cfg.set_value("entry_level",owner,int(cfg.get_value("applied_level",owner,1)))
	_write(cfg)

## The level the character's saved health belongs to.
static func applied_level(owner:String)->int:
	return int(_read().get_value("applied_level",owner,1))

static func set_applied_level(owner:String,level:int)->void:
	var cfg:=_read()
	cfg.set_value("applied_level",owner,level)
	_write(cfg)

static func entry_level(owner:String)->int:
	return int(_read().get_value("entry_level",owner,1))

## Changing level is not healing: damage already taken stays taken.
static func carry_hp(game:Node,hp:int,from_level:int)->int:
	if hp<=0:return hp
	var then:Dictionary=game.player_character.duplicate()
	then["level"]=from_level
	var gain:int=game.CHAR_PROFILE.level_one_max_hp(game.player_character,game._hero_class)-game.CHAR_PROFILE.level_one_max_hp(then,game._hero_class)
	return clampi(hp+gain,1,game.player_max_hp)

static func level_for(total:int)->int:
	var level:=1
	for i in THRESHOLDS.size():
		if total>=THRESHOLDS[i]:level=i+1
	return level

static func describe(game:Node)->String:
	if not is_mission(game):return "Best mission level: %d" % best_level(game._combat_owner_key())
	var total:=xp(game._combat_owner_key())
	var level:=level_for(total)
	return "%d XP" % total if level>=THRESHOLDS.size() else "%d / %d XP" % [total,THRESHOLDS[level]]

## Call after a character is loaded, before health and resources are worked out.
static func apply(game:Node)->void:
	if game.combat_arena_mode or game.testing_branch_room:return
	var owner:String=game._combat_owner_key()
	game.player_character["level"]=level_for(xp(owner)) if is_mission(game) else best_level(owner)
	preload("res://subclass_choice.gd").apply(game)
	preload("res://spell_loadout.gd").apply(game)

## Limited-use class features for the character's current level and subclass.
static func register_features(game:Node)->void:
	var level:int=int(game.player_character.get("level",1))
	var way:String=str(game.player_character.get("subclass",""))
	preload("res://wizard_school.gd").register(game.rest_state,level,way if game._hero_class=="Wizard" else "")
	preload("res://fighter_features.gd").register(game.rest_state,game._hero_class,level,way)
	preload("res://paladin_oath.gd").register(game.rest_state,game._hero_class,level)
	preload("res://artificer_features.gd").register(game.rest_state,game._hero_class,level,way)
	if game._is_player_fighter():REST.register_resource(game.rest_state,game.SECOND_WIND_RESOURCE,1,"short")
	if bool(game.player_character.get("complete",false)):
		game.CLASS_CASTING.register_resources(game._hero_class,game.player_character.get("scores",{}),game.rest_state,game.player_character)

static func register_shifting(game:Node)->void:
	var id:String=game.SHIFTER_MONK.SHIFT_RESOURCE
	REST.register_resource(game.rest_state,id,1,"short")
	if game.shifter_shift.is_empty():game.shifter_shift=game.SHIFTER_MONK.new_shift_state()
	game.shifter_shift["uses"]=int(game.rest_state.get("resources",{}).get(id,{}).get("remaining",1))

## Fit saved Hit Dice and spell points to the level, keeping what was spent.
static func fit_rest_state(state:Dictionary,character_class:String,level:int)->void:
	var dice:Dictionary=state.get("hit_dice",{}).duplicate()
	dice[character_class]=level
	state["hit_dice"]=dice
	var spent:Dictionary=state.get("spent",{}).duplicate()
	spent[character_class]=mini(int(spent.get(character_class,0)),level)
	state["spent"]=spent
	var resources:Dictionary=state.get("resources",{}).duplicate(true)
	if character_class in FULL_CASTERS:_resize(resources,"mana",full_caster_mana(level))
	if character_class=="Paladin":_resize(resources,"lay_on_hands",5*level)
	if character_class=="Artificer":_resize(resources,"mana",paladin_mana(level))
	if character_class in ["Fighter","Rogue"]:_resize(resources,"mana",2)
	state["resources"]=resources
	# Paladins start casting at level 2 with a small mana pool (Divine Smite and spells).
	if character_class=="Paladin" and level>=2:REST.register_resource(state,"mana",paladin_mana(level),"long")
	# Monks gain Ki at level 2: as many points as their level, back after a short or long rest.
	if character_class=="Monk" and level>=2:REST.register_resource(state,"ki",level,"short")
	# Clerics gain Channel Divinity at level 2 (one use per short or long rest).
	if character_class=="Cleric" and level>=2:REST.register_resource(state,"channel_divinity",1,"short")

## Mana follows the number of first-level slots a 2014 caster has: 2, 3, then 4 at level 3
## (spell slots are not used; second-level spells are added separately).
static func full_caster_mana(level:int)->int:
	return 2 if level<2 else 3 if level==2 else 4

## Half casters: 2 at level 2, 3 at level 3.
static func paladin_mana(level:int)->int:
	return 2 if level<=2 else 3

static func _resize(resources:Dictionary,id:String,maximum:int)->void:
	if not resources.has(id):return
	var used:int=int(resources[id].get("max",0))-int(resources[id].get("remaining",0))
	resources[id]["max"]=maximum
	resources[id]["remaining"]=clampi(maximum-used,0,maximum)

static func award(game:Node,full_amount:int)->void:
	var amount:int=scaled_xp(full_amount)
	if amount<=0 or not is_mission(game):return
	var owner:String=game._combat_owner_key()
	var before:=xp(owner)
	var total:=before+amount
	var level:=level_for(total)
	var cfg:=_read()
	cfg.set_value("run_xp",owner,total)
	cfg.set_value("best_level",owner,maxi(level,int(cfg.get_value("best_level",owner,1))))
	if not _write(cfg):return
	if level>level_for(before):
		_level_up(game,level)
		_announce(game,"LEVEL UP!  You are now level %d" % level,4.0)
	else:_announce(game,"+%d XP   (%s)" % [amount,describe(game)],1.8)

static func _level_up(game:Node,level:int)->void:
	var before:int=game.CHAR_PROFILE.level_one_max_hp(game.player_character,game._hero_class)
	game.player_character["level"]=level
	var gain:int=maxi(0,game.CHAR_PROFILE.level_one_max_hp(game.player_character,game._hero_class)-before)
	game.player_max_hp+=gain
	if game.player_hp>0:game.player_hp+=gain
	fit_rest_state(game.rest_state,game._hero_class,level)
	register_features(game)
	set_applied_level(game._combat_owner_key(),level)
	game._persist_rest_state()
	game._save_combat_status()
	game._update_combat_hud()
	# A new tradition or school is picked the moment its level is reached.
	_offer_later(game,4.5)

## Waits while another window has the game paused, so a level-up is never skipped.
static func _offer_later(game:Node,seconds:float)->void:
	game.get_tree().create_timer(seconds).timeout.connect(func():
		if not is_instance_valid(game) or not game.is_inside_tree():return
		if game.get_tree().paused:_offer_later(game,1.0)
		elif game.player_hp>0:preload("res://subclass_choice.gd").offer_if_needed(game,true))

static func _announce(game:Node,text:String,seconds:float)->void:
	var old:=game.get_node_or_null("XpNotice")
	if old!=null:
		# Never let a following kill hide the level-up message.
		if old.get_meta("level_up",false) and not text.begins_with("LEVEL"):return
		old.name="XpNoticeOld"
		old.queue_free()
	var layer:=CanvasLayer.new()
	layer.name="XpNotice"
	layer.layer=20
	layer.set_meta("level_up",text.begins_with("LEVEL"))
	var label:=Label.new()
	label.text=text
	label.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	label.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	label.offset_top=110.0
	label.mouse_filter=Control.MOUSE_FILTER_IGNORE
	label.add_theme_font_size_override("font_size",40 if text.begins_with("LEVEL") else 26)
	label.add_theme_color_override("font_color",Color(1.0,0.86,0.42))
	label.add_theme_color_override("font_outline_color",Color.BLACK)
	label.add_theme_constant_override("outline_size",8)
	layer.add_child(label)
	game.add_child(layer)
	var tween:=layer.create_tween()
	tween.tween_interval(seconds)
	tween.tween_property(label,"modulate:a",0.0,0.4)
	tween.tween_callback(layer.queue_free)
