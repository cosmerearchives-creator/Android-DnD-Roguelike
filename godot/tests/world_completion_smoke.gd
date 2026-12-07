extends Node3D
const REST=preload("res://rest_rules.gd")
const ACT=preload("res://combat_action_rules.gd")
const CAST=preload("res://class_spellcasting.gd")
var failures:Array[String]=[]
func _ready()->void:call_deferred("run")
func check(ok:bool,why:String)->void:
	if not ok:failures.append(why)
func run()->void:
	var w=get_node("Room")
	await get_tree().process_frame
	w.set_process(false)
	w.set_physics_process(false)
	w.enemies.set_physics_process(false)
	w._hero_class="Wizard"
	w.player_character.merge({"class":"Wizard","race":"Human","complete":true,"level":1,"scores":{"STR":10,"DEX":14,"CON":12,"INT":16,"WIS":12,"CHA":10}},true)
	var bag=w.INVENTORY.new()
	bag.set_slot("Body","")
	bag.set_slot("Main Hand","")
	bag.set_slot("Off Hand","")
	w.player_conditions=[]
	w.player_actions=ACT.initial()
	w.player_hp=10
	w.player_max_hp=20
	w.rest_state=REST.new_state("Wizard")
	CAST.register_resources("Wizard",w.player_character.scores,w.rest_state,w.player_character)
	w.rest_state["mana_spell_levels"]=[1,2]
	w._open_class_spells()
	var mode:OptionButton=w._abilities_list.get_child(1)
	mode.item_selected.emit(1)
	check(w._spell_slot_mode==1 and w._spell_slot_level("Magic Missile")==2,"slot menu callback")
	w._assign_spell_hotbar(0,"Magic Missile")
	check(w._spell_hotbar[0]=="Magic Missile","spell hotbar assignment")
	w._assign_spell_hotbar(0,"Invalid Spell")
	check(w._spell_hotbar[0]=="Magic Missile","reject invalid hotbar spell")
	w._manual_spell="Magic Missile"
	w._manual_level=1
	check(w._spend_casting_slot("Magic Missile")==1 and w._manual_spell=="" and w._manual_level==0,"manual slot spend and reset")
	w._show_reaction_settings()
	check(w._abilities_list.get_child_count()>2,"reaction settings populated")
	w._save_combat_status()
	w._spell_hotbar[0]=""
	w._spell_slot_mode=0
	w._load_combat_status()
	check(w._spell_hotbar[0]=="Magic Missile" and w._spell_slot_mode==1,"spell preference persistence")
	w.start_concentration("Casting Test")
	w._extended_cast={"name":"Test","detail":"","aim":Vector2.ZERO,"seconds":12.0,"concentration":"Casting Test","combat":true,"cycles":2,"remaining":0.0}
	w.player_actions=ACT.initial()
	w._advance_extended_cast(0.0)
	check(w._extended_cast.cycles==1 and w.player_actions.action==6.0,"extended cast spends one action cycle")
	w._cancel_extended_cast()
	check(w._extended_cast.is_empty() and w.player_concentration.is_empty(),"cast cancellation clears concentration")
	w._abilities_popup.hide()
	w.player_actions=ACT.initial()
	w._spell_slot_mode=0
	w.rest_state.resources[CAST.MANA].remaining=2
	w._begin_ground_spell("Fog Cloud")
	check(w.pending_ground_spell=="Fog Cloud","ground spell enters targeting: "+w.combat_notice)
	w._cancel_ground_spell()
	check(w.pending_ground_spell=="" and w._spell_aim_point==null,"ground targeting cancels")
	check(w._water_area_contains(Vector3.ZERO,Vector3.ZERO,1) and not w._water_area_contains(Vector3.ZERO,Vector3(100,0,100),1),"water area bounds")
	w._cast_fog_cloud(Vector3(40,0,40),1)
	check(w.fog_obscures(Vector3(40,1,35),Vector3(40,1,45)),"fog occludes crossing ray")
	w.end_concentration()
	w._sync_fog_cloud_visual()
	check(not w.fog_obscures(Vector3(40,1,35),Vector3(40,1,45)),"fog ends with concentration")
	check(w.apply_player_condition("poisoned","fixture",2.0),"condition application")
	w._advance_combat_status(3.0)
	check(not w.CONDITIONS.has_condition(w.player_conditions,"poisoned"),"condition expires in status tick")
	w.apply_player_condition("prone","fixture")
	w.player_stand_left=1.0
	w._advance_combat_status(2.0)
	check(not w.CONDITIONS.has_condition(w.player_conditions,"prone"),"standing clears prone")
	w.manual_crouch=true
	w.player_hidden=true
	w._reveal_attack_noise()
	check(not w.player_hidden and w.sneaking,"attack reveal retains manual crouch")
	w.manual_crouch=false
	w._sync_crouch_stance()
	check(not w.sneaking,"manual crouch releases")
	print("WORLD_COMPLETION_RESULT failures=",failures)
	get_tree().quit(0 if failures.is_empty() else 1)
