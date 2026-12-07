extends Node3D
const REST=preload("res://rest_rules.gd")
const ACT=preload("res://combat_action_rules.gd")
const BAG=preload("res://inventory_data.gd")
var failures:Array[String]=[]
func _ready()->void:
	call_deferred("run")
func check(ok:bool,label:String)->void:
	if not ok:failures.append(label)
func run()->void:
	var w=get_node("Room")
	await get_tree().process_frame
	w.set_process(false)
	w.set_physics_process(false)
	w.enemies.set_physics_process(false)
	w.player_conditions=[]
	w.player_concentration={}
	w.class_spell_effects={}
	w.player_max_hp=20
	w.player_hp=10
	w._hero_class="Paladin"
	w.player_character.merge({"class":"Paladin","race":"Aasimar","complete":true,"level":1,"scores":{"STR":14,"DEX":10,"CON":12,"INT":14,"WIS":12,"CHA":14}},true)
	w.rest_state=REST.new_state("Paladin")
	REST.register_resource(w.rest_state,w.LAY_ON_HANDS,5,"long")
	REST.register_resource(w.rest_state,w.HEALING_HANDS,1,"long")
	REST.register_resource(w.rest_state,w.DIVINE_SENSE,3,"long")
	w.player_actions=ACT.initial()
	w._open_general_abilities()
	var heal_button:Button
	for child in w._abilities_list.get_children():
		if child is Button and child.text.begins_with("Lay on Hands ("):heal_button=child
	check(heal_button!=null and not heal_button.disabled,"general menu healing button")
	heal_button.pressed.emit()
	check(w.player_hp==15 and w.rest_state.resources[w.LAY_ON_HANDS].remaining==0 and w.player_actions.action==6.0,"menu dispatch healing pool and action")
	w._use_general_ability("Healing Hands")
	check(w.player_hp==15 and w.rest_state.resources[w.HEALING_HANDS].remaining==1,"unavailable action spends nothing")
	w.player_actions=ACT.initial()
	w._use_general_ability("Healing Hands")
	check(w.player_hp==16 and w.rest_state.resources[w.HEALING_HANDS].remaining==0,"racial heal single use")
	w.player_actions=ACT.initial()
	w.rest_state.resources[w.LAY_ON_HANDS].remaining=5
	w.apply_player_condition("poisoned","RefactorFixture",60.0)
	w._use_general_ability("Lay on Hands: Neutralize Poison")
	check(not w.CONDITIONS.has_condition(w.player_conditions,"poisoned") and w.rest_state.resources[w.LAY_ON_HANDS].remaining==0,"neutralize poison costs five pool points")
	w.player_actions=ACT.initial()
	w._use_general_ability("Divine Sense")
	check(w.divine_sense_left==12.0 and w.rest_state.resources[w.DIVINE_SENSE].remaining==2,"sense duration and resource")
	var marker=Label3D.new()
	w.add_child(marker)
	w.divine_sense_markers[123]=marker
	w._update_divine_sense(13.0)
	check(w.divine_sense_left==0.0 and w.divine_sense_markers.is_empty() and marker.is_queued_for_deletion(),"sense expiry removes markers")
	w.player_racial_profile={"traits":["darkvision","healing_hands"]}
	w._open_racial_abilities()
	check(w._abilities_list.get_child_count()==4 and w._abilities_list.get_child(1).text=="Darkvision","racial menu rebuild")
	w._abilities_popup.hide()
	w._hero_class="Fighter"
	w.rest_state=REST.new_state("Fighter")
	REST.register_resource(w.rest_state,w.SECOND_WIND_RESOURCE,1,"short")
	w.player_actions=ACT.initial()
	w.player_hp=5
	w._use_general_ability("Second Wind")
	check(w.player_hp>=7 and w.player_hp<=16 and w._second_wind_uses()==0 and w.player_actions.bonus==6.0 and w.player_actions.action==0.0,"second wind bonus action and bounded healing")
	w.player_actions=ACT.initial()
	w._use_general_ability("Dash")
	check(w.player_actions.dash==6.0 and w.player_actions.action==6.0,"general action dispatch")
	w._hero_class="Artificer"
	var bag=BAG.new()
	bag.add_item("mindcrystal_staff")
	bag.add_item("tinker_tools")
	bag.set_slot("Main Hand","mindcrystal_staff")
	w.tinkered_items.clear()
	w.player_actions=ACT.initial()
	w._use_general_ability(w.TINKERING_LIGHT)
	check(w.tinkered_items.size()==1 and is_instance_valid(w.spell_light) and w.player_actions.action==6.0,"tinkering light state and shared lighting")
	w._save_combat_status()
	w.tinkered_items.clear()
	w._load_combat_status()
	check(w.tinkered_items.size()==1 and w.abilities_controller.tinkered_items==w.tinkered_items,"tinkering persistence and single owner")
	w.player_actions=ACT.initial()
	w._use_general_ability(w.TINKERING_LIGHT)
	check(w.tinkered_items.is_empty() and w.spell_light==null,"tinkering toggles off")
	print("ABILITIES_REFACTOR_RESULT failures=",failures)
	get_tree().quit(0 if failures.is_empty() else 1)
