extends Node
## Owns rest state, recovery UI/lifecycle and supplies; uses existing rule helpers.
const REST=preload("res://rest_rules.gd")
const PICKER=preload("res://spell_picker.gd")
var game:Node3D
var rest_state:Dictionary={}
var _rest_popup:PopupPanel
var _rest_details:Label
var _rest_hit_dice:Button
var _rest_arcane_recovery:Button
var _short_rest_in_progress:=false
## Rope Trick hides a short rest, and the recovery that follows it, from nearby enemies.
var _rope_rest:=false
## Spells may be prepared again after a long rest, and any time in the hub.
var _prepare_ready:=false
var _rest_prepare_button:Button

func _ready()->void:
	game=get_parent()

func _persist_rest_state()->void:
	if not game.combat_arena_mode:REST.save_state(game._combat_owner_key(),rest_state)

func _gain_survival_exhaustion(levels:int)->void:
	game.player_conditions=game.CONDITIONS.add_exhaustion(game.player_conditions,levels,"survival")
	if game.CONDITIONS.exhaustion_level(game.player_conditions)>=6:game.player_hp=0
	game.player_hp=mini(game.player_hp,game._effective_player_max_hp())
	game._refresh_condition_icons()
	game._update_combat_hud()
	game._save_combat_status()

func _build_rest_menu(layer:CanvasLayer)->void:
	_rest_popup=PopupPanel.new()
	_rest_popup.name="RestMenu"
	layer.add_child(_rest_popup)
	var container=VBoxContainer.new()
	container.custom_minimum_size=Vector2(350,0)
	_rest_popup.add_child(container)
	var heading=Label.new()
	heading.text="Rest and Recovery"
	heading.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	container.add_child(heading)
	_rest_details=Label.new()
	_rest_details.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	container.add_child(_rest_details)
	for entry in [["Short Rest (1 hour)","short"],["Long Rest (8 hours)","long"],["Elven Trance (4 hours)","trance"]]:
		var b=Button.new()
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
	_rest_prepare_button=Button.new()
	_rest_prepare_button.name="PrepareSpells"
	_rest_prepare_button.text="Prepare Spells"
	_rest_prepare_button.pressed.connect(_show_rest_preparation)
	container.add_child(_rest_prepare_button)
	for entry in [["Eat ration","eat"],["Drink from waterskin","drink"]]:
		var b=Button.new()
		b.name="Rest_"+str(entry[1])
		b.text=str(entry[0])
		b.pressed.connect(_consume_rest_supply.bind(str(entry[1])))
		container.add_child(b)
	var close=Button.new()
	close.text="Close"
	close.pressed.connect(func():_rest_popup.hide())
	container.add_child(close)
	_rest_popup.popup_hide.connect(game._sync_pc_mouse_mode)

func _rest_safe(hidden:bool=false)->bool:
	if not is_instance_valid(game.player) or game.player_hp<1:return false
	if game.CONDITIONS.has_condition(game.player_conditions,"incapacitated") or game.CONDITIONS.has_condition(game.player_conditions,"unconscious"):return false
	if hidden:return true
	if is_instance_valid(game.enemies) and game.enemies.nearest_target(game.player.global_position,game.REST_DANGER_RADIUS_METERS)!=null:return false
	return true

func _refresh_rest_menu(message:String="")->void:
	if not is_instance_valid(_rest_details):return
	var available:int=REST.available_dice(rest_state,game._hero_class)
	_rest_details.text="%s\nHP %d/%d | Hit Dice %d/%d (d%d) | Exhaustion %d\nFood %.1f lb | Water %.1f gal\n%s" % [
		game.world_clock.formatted(),game.player_hp,game._effective_player_max_hp(),available,
		int(rest_state.get("hit_dice",{}).get(game._hero_class,1)),REST.hit_die(game._hero_class),
		game.CONDITIONS.exhaustion_level(game.player_conditions),float(rest_state.get("food",0.0)),
		float(rest_state.get("water",0.0)),message]
	_rest_hit_dice.disabled=not _short_rest_in_progress or available<=0 or game.player_hp>=game._effective_player_max_hp()
	_rest_arcane_recovery.visible=game._hero_class=="Wizard" and bool(game.player_character.get("complete",false))
	_rest_arcane_recovery.disabled=not _short_rest_in_progress or not game.CLASS_CASTING.can_recover_arcane_slot(rest_state,game.world_clock.elapsed)
	_rest_prepare_button.visible=PICKER.can_prepare(game)
	_rest_prepare_button.disabled=not _can_prepare()
	_rest_prepare_button.text="Prepare Spells" if _can_prepare() else "Prepare Spells (after a long rest)"
	var trance:Button=_rest_popup.find_child("Rest_trance",true,false)
	trance.visible=REST.can_trance(str(game.player_character.get("race","")),str(game.player_character.get("subrace","")))
	var food:Button=_rest_popup.find_child("Rest_eat",true,false)
	food.disabled=game.INVENTORY.new().count_of("ration")<1
	var drink:Button=_rest_popup.find_child("Rest_drink",true,false)
	drink.disabled=game.INVENTORY.new().count_of("waterskin")<1 or float(rest_state.get("water_storage",0.5))<=0.0

func _can_prepare()->bool:
	return _prepare_ready or game.hub_mode

func _open_rest_menu()->void:
	_short_rest_in_progress=false
	_rope_rest=false
	_refresh_rest_menu()
	_rest_popup.popup_centered()
	game._sync_pc_mouse_mode()

func _begin_rest(kind:String)->void:
	var hidden:bool=kind=="short" and game.class_effect_active("Rope Trick")
	if not _rest_safe(hidden):
		_refresh_rest_menu("Cannot rest: enemies, danger, incapacity or 0 HP.")
		return
	var trance:bool=kind=="trance"
	if trance and not REST.can_trance(str(game.player_character.get("race","")),str(game.player_character.get("subrace",""))):
		_refresh_rest_menu("Trance unavailable for this race.")
		return
	var long_rest:bool=kind!="short"
	if long_rest and not REST.can_long_rest(rest_state,game.world_clock.elapsed):
		_refresh_rest_menu("Long rest recovery is available once per 24 game hours.")
		return
	if long_rest and not trance and game.INVENTORY.new().count_of("bedroll")<1:
		_refresh_rest_menu("A bedroll or bed is required for a long rest.")
		return
	_short_rest_in_progress=false
	_rope_rest=hidden
	var duration:float=REST.SHORT_SECONDS if not long_rest else REST.TRANCE_SECONDS if trance else REST.LONG_SECONDS
	var nourished:bool=float(rest_state.get("food",0.0))>=1.0 and float(rest_state.get("water",0.0))>=1.0
	game.advance_wait(duration)
	var report:String=""
	if long_rest:
		var result:Dictionary=REST.finish_long(rest_state,game.world_clock.elapsed,nourished,duration)
		if bool(result.get("recover_exhaustion",false)):
			game.player_conditions=game.CONDITIONS.recover_exhaustion(game.player_conditions)
		game.player_hp=game._effective_player_max_hp()
		preload("res://wizard_school.gd").on_long_rest(game)
		_prepare_ready=true
		report="%s complete. HP restored; %d Hit Dice recovered." % ["Trance" if trance else "Long rest",int(result.get("hit_dice",0))]
	else:
		REST.finish_short(rest_state)
		_short_rest_in_progress=true
		report="Short rest complete. Spend individual Hit Dice below."
	if game._is_shifter():
		game.shifter_shift["uses"]=int(rest_state.get("resources",{}).get(game.SHIFTER_MONK.SHIFT_RESOURCE,{}).get("remaining",1))
		game._update_shifter_status()
	game._save_combat_status()
	_persist_rest_state()
	game._refresh_condition_icons()
	game._update_combat_hud()
	_refresh_rest_menu(report)

## A short rest given by an event: its recovery and Hit Dice, with no time passing.
func grant_short_rest(message:String)->void:
	REST.finish_short(rest_state)
	_short_rest_in_progress=true
	_rope_rest=true
	if game._is_shifter():
		game.shifter_shift["uses"]=int(rest_state.get("resources",{}).get(game.SHIFTER_MONK.SHIFT_RESOURCE,{}).get("remaining",1))
		game._update_shifter_status()
	game._save_combat_status()
	_persist_rest_state()
	game._update_combat_hud()
	_refresh_rest_menu(message)
	_rest_popup.popup_centered()
	game._sync_pc_mouse_mode()

func _show_rest_preparation()->void:
	if not PICKER.can_prepare(game) or not _can_prepare():
		_refresh_rest_menu("Spells can be prepared again after a long rest.")
		return
	_prepare_ready=false
	_rest_popup.hide()
	PICKER.open(game,"prepare")

func _use_arcane_recovery()->void:
	if game._hero_class!="Wizard" or not _short_rest_in_progress or not _rest_safe(_rope_rest):return
	if not game.CLASS_CASTING.recover_arcane_slot(rest_state,game.world_clock.elapsed):return
	_persist_rest_state()
	_refresh_rest_menu("Arcane Recovery restored 1 mana.")

func _spend_rest_hit_die()->void:
	if not _short_rest_in_progress:return
	var result:Dictionary=REST.spend_die(rest_state,game._hero_class,game.CORE.modifier(game.CHAR_PROFILE.score(game.player_character,"CON")),game.player_hp,game._effective_player_max_hp(),game.rng)
	if bool(result.get("success",false)):
		game.player_hp=int(result.get("hp",game.player_hp))
		_refresh_rest_menu("Rolled %d + CON: %d healing (%d HP restored)." % [int(result.roll),int(result.rolled_healing),int(result.healing)])
		_persist_rest_state()
		game._update_combat_hud()

func _consume_rest_supply(kind:String)->void:
	var bag=game.INVENTORY.new()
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
