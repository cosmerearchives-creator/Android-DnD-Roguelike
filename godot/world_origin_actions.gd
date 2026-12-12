extends Node
## Extracted world responsibility: origin_actions. Existing gameplay behavior preserved.
var game:Node3D
var shifter_shift:Dictionary={}
var monk_bonus_ready:=false
var shifter_status_icon:Label
var shifter_source_anim:AnimationPlayer
var origin_source_anim:AnimationPlayer
var arena_leather_preview:bool=false
var arena_preview_item:String=""

func _ready()->void:
	game=get_parent()

func _testing_branch_appearance()->Dictionary:
	var preset:Dictionary=game.APPEARANCE.settings()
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

func _origin_visual_id()->String:
	var id=str(game.player_character.get("origin_id",""))
	return id if game.GNOME_STAFF.asset_for_origin(id)!="" else game.SHIFTER_MONK.ID

func _player_asset() -> String:
	return game.GNOME_STAFF.asset_for_origin(_origin_visual_id())

## Shifting belongs to the race, so it works for every class the Shifter can be.
func _is_shifter()->bool:
	return str(game.player_character.get("origin_id",""))==game.SHIFTER_MONK.ID

func _is_shifter_monk()->bool:
	return game._hero_class=="Monk" and str(game.player_character.get("origin_id",""))==game.SHIFTER_MONK.ID

func _is_predefined_origin()->bool:
	return game.GNOME_STAFF.asset_for_origin(str(game.player_character.get("origin_id","")))!=""

func _is_predefined_gnome()->bool:
	return str(game.player_character.get("origin_id",""))=="unknown_gnome" and game._hero_class=="Wizard"

func _original_predefined_attack()->String:
	match _origin_visual_id():
		"unknown_gnome":return "Attack"
		"unknown_shifter":return "Punch_Combo"
		"unknown_aasimar":return "Right_Hand_Sword_Slash"
		"unknown_sea_elf_archer":return "Archery_Shot"
		"unknown_tiefling":return "Axe_Spin_Attack"
		"unknown_sea_elf":return "signature_attack/CannonShot" # Retargeted supplied crossbow clip
	return ""

func _shifter_martial_eligible()->bool:
	if not _is_shifter_monk():return false
	var inv=game.INVENTORY.new()
	var wd:Dictionary=game.WEAPON_STATS.data(inv.equipped_id("Main Hand"))
	return game.SHIFTER_MONK.qualify_martial_arts(inv.equipped_id("Main Hand"),inv.equipped_id("Off Hand"),inv.equipped_id("Body"),wd.get("properties",[]),str(wd.get("category","")))

func _shifter_status_text()->String:
	return "SHIFT %ds | THP %d" % [ceili(float(shifter_shift.get("seconds",0))),int(shifter_shift.get("temp_hp",0))] if bool(shifter_shift.get("active",false)) else ""

func _update_shifter_status()->void:
	if is_instance_valid(shifter_status_icon):
		shifter_status_icon.text="◆ "+_shifter_status_text()
		shifter_status_icon.visible=bool(shifter_shift.get("active",false))

func _shift_command(name:String)->void:
	if not _is_shifter() or not is_instance_valid(game.player) or game.player_hp<=0:return
	if not _is_shifter_monk() and name not in ["Shifting","End Shifting","Longtooth Bite"]:return
	if name=="End Shifting":
		if bool(shifter_shift.get("active",false)):
			game.SHIFTER_MONK.stop_shifting(shifter_shift)
			game.player_temp_hp=0
			game._show_combat_notice("Shifting ended")
	elif name=="Shifting":
		if not game.ACTIONS.available(game.player_actions,game.player_conditions,"bonus") or int(shifter_shift.get("uses",0))<=0 or int(game.rest_state.get("resources",{}).get(game.SHIFTER_MONK.SHIFT_RESOURCE,{}).get("remaining",0))<=0:
			game._show_combat_notice("Shifting unavailable until rest")
			return
		if game.SHIFTER_MONK.begin_shifting(shifter_shift,game.player_actions,game.player_character.get("scores",{}),int(game.player_character.get("level",1))):
			if not game.REST.spend_resource(game.rest_state,game.SHIFTER_MONK.SHIFT_RESOURCE):
				game.SHIFTER_MONK.stop_shifting(shifter_shift)
				return
			game._persist_rest_state()
			game.player_temp_hp=int(shifter_shift.get("temp_hp",0))
			game._show_combat_notice("Shifting active: %d temporary HP" % game.player_temp_hp)
	elif name in ["Patient Defense","Step of the Wind: Dash","Step of the Wind: Disengage"]:
		if not _ki_ready():return
		game.REST.spend_resource(game.rest_state,KI)
		game._persist_rest_state()
		game.player_actions=game.ACTIONS.spend(game.player_actions,"bonus")
		match name:
			"Patient Defense":
				game.player_actions["dodge"]=game.ACTIONS.ROUND_SECONDS
				game._show_combat_notice("Patient Defense: Dodge for six seconds")
			"Step of the Wind: Dash":
				game.player_actions["dash"]=game.ACTIONS.ROUND_SECONDS
				game._show_combat_notice("Step of the Wind: Dash")
			_:
				game.player_actions["disengage"]=game.ACTIONS.ROUND_SECONDS
				game._show_combat_notice("Step of the Wind: Disengage")
	elif name in ["Shadow Arts: Darkvision","Shadow Arts: Pass without Trace"]:
		if not _ki_ready(2,"action"):return
		spend_ki(2)
		game._spend_primary_action()
		if name=="Shadow Arts: Darkvision":
			monk_effects["darkvision"]=3600.0
			var traits:Array=game.player_racial_profile.get("traits",[])
			if not traits.has("darkvision"):
				traits=traits.duplicate()
				traits.append("darkvision")
				game.player_racial_profile["traits"]=traits
				monk_effects["darkvision_added"]=true
			game._show_combat_notice("Shadow Arts: darkvision for one hour")
		else:
			monk_effects["pass_without_trace"]=3600.0
			game._show_combat_notice("Shadow Arts: Pass without Trace (+10 Stealth) for one hour")
	elif name in ["Shadow Arts: Darkness","Shadow Arts: Silence"]:
		if not _ki_ready(2,"action"):return
		var spell:=name.trim_prefix("Shadow Arts: ")
		spend_ki(2)
		game._spend_primary_action()
		game.start_concentration(spell,600.0)
		var aim:CharacterBody3D=game._selected_enemy((60.0 if spell=="Darkness" else 120.0)*game.FOOT)
		var spot:Vector3=aim.global_position if is_instance_valid(aim) else preload("res://more_spells.gd").ahead(game,30.0) if spell=="Darkness" else game.player.global_position
		preload("res://more_spell_effects.gd").zone(game,spell,spot)
	elif name=="Fangs of the Fire Snake":
		if not _ki_ready(1,"free"):return
		spend_ki(1)
		monk_effects["fire_snake"]=game.ACTIONS.ROUND_SECONDS
		game._show_combat_notice("Fangs of the Fire Snake: +1d10 fire on unarmed strikes")
	elif name=="Fist of Four Thunders":
		if not _ki_ready(2,"action"):return
		spend_ki(2)
		game._spend_primary_action()
		var shaken:=0
		var thunder_total:=0
		var thunder:Dictionary={"damage_dice":2,"damage_sides":8,"damage_bonus":0,"attack_type":"thunder","saving_throw":"CON","save_dc":ki_save_dc(),"half_damage_on_save":true,"melee":false}
		thunder["shared_damage"]=game.COMBAT.damage_roll(game.rng,thunder)
		for mob in game.enemies.mobs.duplicate():
			var victim:CharacterBody3D=mob.body
			if not game.enemies.target_is_alive(victim) or game.enemies.flat_distance(game.player.global_position,victim.global_position)>15.0*game.FOOT:continue
			var struck:Dictionary=game.enemies.damage_target(victim,thunder.duplicate())
			shaken+=1
			thunder_total+=int(struck.get("damage",0))
			if not bool(struck.get("saved",true)) and game.enemies.target_is_alive(victim):
				var away:Vector3=victim.global_position-game.player.global_position
				away.y=0.0
				if away.length_squared()>0.001:victim.move_and_collide(away.normalized()*(10.0*game.FOOT))
		game._reveal_attack_noise()
		game._show_combat_notice("Fist of Four Thunders (DC %d): %d creatures, %d thunder damage" % [ki_save_dc(),shaken,thunder_total])
	elif name=="Water Whip":
		var lash:CharacterBody3D=game._selected_enemy()
		if not is_instance_valid(lash) or game.enemies.flat_distance(game.player.global_position,lash.global_position)>30.0*game.FOOT:
			game._show_combat_notice("Water Whip needs a target within 30 ft")
			return
		if not _ki_ready(2,"action"):return
		spend_ki(2)
		game._spend_primary_action()
		var whip:Dictionary={"damage_dice":3,"damage_sides":10,"damage_bonus":0,"attack_type":"bludgeoning","saving_throw":"DEX","save_dc":ki_save_dc(),"half_damage_on_save":true,"melee":false}
		whip["shared_damage"]=game.COMBAT.damage_roll(game.rng,whip)
		var lashed:Dictionary=game.enemies.damage_target(lash,whip)
		if not bool(lashed.get("saved",true)) and game.enemies.target_is_alive(lash):
			var pull:Vector3=game.player.global_position-lash.global_position
			pull.y=0.0
			var gap:float=pull.length()
			if gap>5.0*game.FOOT:lash.move_and_collide(pull.normalized()*minf(25.0*game.FOOT,gap-5.0*game.FOOT))
			game.enemies.apply_target_condition(lash,"prone","Water Whip")
		game._reveal_attack_noise()
		game._show_combat_notice("Water Whip (DC %d): %d damage" % [ki_save_dc(),int(lashed.get("damage",0))])
	elif name=="Flurry of Blows":
		if not _ki_ready() or not _shifter_martial_eligible() or not monk_bonus_ready:
			game._show_combat_notice("Flurry of Blows unavailable")
			return
		var foe:CharacterBody3D=game._selected_enemy()
		if not is_instance_valid(foe):
			game._show_combat_notice("No target in melee range")
			return
		game.REST.spend_resource(game.rest_state,KI)
		game._persist_rest_state()
		monk_bonus_ready=false
		game.player_actions=game.ACTIONS.spend(game.player_actions,"bonus")
		var level:int=int(game.player_character.get("level",1))
		_play_shifter_source_attack()
		for blow in 2:
			if not is_instance_valid(foe) or not game.enemies.target_is_alive(foe):break
			var hit:bool=game._resolve_player_strike(foe,game.SHIFTER_MONK.attack(game.player_character.get("scores",{}),level,false))
			if hit and level>=3:_open_hand_technique(foe,blow)
	elif name=="Longtooth Bite" and not _is_shifter_monk():
		# Without Martial Arts the fangs are a plain bonus action: 1d6 + Strength.
		if not bool(shifter_shift.get("active",false)):
			game._show_combat_notice("Shift first to bite")
			return
		if not game.ACTIONS.available(game.player_actions,game.player_conditions,"bonus"):
			game._show_combat_notice("Bonus action already used")
			return
		var prey:CharacterBody3D=game._selected_enemy()
		if not is_instance_valid(prey):
			game._show_combat_notice("No target in melee range")
			return
		game.player_actions=game.ACTIONS.spend(game.player_actions,"bonus")
		_play_shifter_source_attack()
		var might:int=game.CORE.modifier(game.CHAR_PROFILE.score(game.player_character,"STR"))
		game._resolve_player_strike(prey,{"attack_bonus":game.CORE.proficiency_bonus(int(game.player_character.get("level",1)))+might,"damage_dice":1,"damage_sides":6,"damage_bonus":might,"attack_type":"piercing","melee":true,"reach_ft":5,"unarmed":true})
	elif name in ["Martial Arts Bonus Strike","Longtooth Bite"]:
		if not _shifter_martial_eligible() or not monk_bonus_ready or not game.ACTIONS.available(game.player_actions,game.player_conditions,"bonus"):
			game._show_combat_notice("Martial Arts bonus action unavailable")
			return
		var shifted=bool(shifter_shift.get("active",false))
		if (name=="Longtooth Bite")!=shifted:
			game._show_combat_notice("Wrong bonus attack for Shifting state")
			return
		monk_bonus_ready=false
		game.player_actions=game.ACTIONS.spend(game.player_actions,"bonus")
		var target:CharacterBody3D=game._selected_enemy()
		if is_instance_valid(target):
			var profile:Dictionary=game.SHIFTER_MONK.attack(game.player_character.get("scores",{}),int(game.player_character.get("level",1)),shifted)
			_play_shifter_source_attack()
			game._resolve_player_strike(target,profile)
		else:
			game._show_combat_notice("No target in melee range")
	game._save_combat_status()
	_update_shifter_status()
	game._update_combat_hud()

const KI:="ki"

var monk_effects:Dictionary={}

func _ki_ready(cost:int=1,action_cost:String="bonus")->bool:
	if not _is_shifter_monk() or int(game.player_character.get("level",1))<2 or game.player_hp<=0:return false
	if game.CLASS_CASTING.remaining(game.rest_state,KI)<cost or not game.ACTIONS.available(game.player_actions,game.player_conditions,action_cost):
		game._show_combat_notice("Not enough ki, or no %s action" % action_cost)
		return false
	return true

func spend_ki(points:int)->void:
	for i in points:game.REST.spend_resource(game.rest_state,KI)
	game._persist_rest_state()

## Timed monk effects (Shadow Arts, Fangs of the Fire Snake).
func _monk_tick(delta:float)->void:
	for key in monk_effects.keys():
		if key=="darkvision_added":continue
		monk_effects[key]=float(monk_effects[key])-delta
		if float(monk_effects[key])<=0.0:
			monk_effects.erase(key)
			if key=="darkvision" and bool(monk_effects.get("darkvision_added",false)):
				var traits:Array=(game.player_racial_profile.get("traits",[]) as Array).duplicate()
				traits.erase("darkvision")
				game.player_racial_profile["traits"]=traits
				monk_effects.erase("darkvision_added")

## Ki save DC: 8 + proficiency bonus + Wisdom modifier.
func ki_save_dc()->int:
	var level:int=int(game.player_character.get("level",1))
	return 8+game.CORE.proficiency_bonus(level)+game.CORE.modifier(int(game.player_character.get("scores",{}).get("WIS",10)))

## Way of the Open Hand, level 3: each Flurry of Blows hit can add one effect. The first
## blow tries to knock the target prone (Dexterity save); the second tries to push it
## 15 ft away (Strength save).
func _open_hand_technique(target:CharacterBody3D,blow:int)->void:
	if not game.enemies.target_is_alive(target):return
	var mob:Dictionary=game.enemies.mob_for_target(target)
	if mob.is_empty():return
	if str(game.player_character.get("subclass",""))!="Way of the Open Hand":return
	if blow==0:
		if not game.enemies._mob_saves_against_spell(mob,"DEX",ki_save_dc()):
			game.enemies.apply_target_condition(target,"prone","Open Hand")
			game._show_combat_notice("Open Hand Technique: knocked prone")
	else:
		if not game.enemies._mob_saves_against_spell(mob,"STR",ki_save_dc()):
			var away:Vector3=target.global_position-game.player.global_position
			away.y=0.0
			if away.length_squared()>0.001:target.move_and_collide(away.normalized()*(15.0*game.FOOT))
			game._show_combat_notice("Open Hand Technique: pushed 15 ft")

func _shifter_tick(delta:float)->void:
	if not _is_shifter():return
	if _is_shifter_monk():_monk_tick(delta)
	var was_active=bool(shifter_shift.get("active",false))
	if was_active:
		game.SHIFTER_MONK.tick_shifting(shifter_shift,delta)
		if not bool(shifter_shift.get("active",false)):
			game.player_temp_hp=0
			game._show_combat_notice("Shifting expired")
		else:game.player_temp_hp=int(shifter_shift.get("temp_hp",0))
	_update_shifter_status()

func _play_shifter_source_attack()->void:
	if not _is_shifter():return
	if not is_instance_valid(shifter_source_anim):return
	# Source model, source rig and source clip are all from one user-supplied GLB.
	if shifter_source_anim.has_animation("Punch_Combo"):
		shifter_source_anim.play("Punch_Combo")

func _toggle_arena_leather_preview()->void:
	_toggle_arena_outfit_preview("leather_armor")

func _toggle_arena_outfit_preview(item_id:String)->void:
	if not game.combat_arena_mode or not is_instance_valid(game.player):return
	arena_preview_item="" if arena_preview_item==item_id else item_id
	arena_leather_preview=arena_preview_item=="leather_armor"
	var visual:Node3D=game.player.get_node_or_null("CharacterVisual") as Node3D
	if visual!=null:
		var original:String=game.INVENTORY.new().equipped_id("Body")
		game.WEARABLE.apply_item(visual,original if arena_preview_item.is_empty() else arena_preview_item)
	game._show_combat_notice("Outfit preview: "+(arena_preview_item if not arena_preview_item.is_empty() else "disabled")+" (visual only, no stats)")

func _grant_arena_outfits()->void:
	if not game.combat_arena_mode or not is_instance_valid(game.player):return
	var inventory=game.INVENTORY.new()
	var given:int=0
	for item_id in ["leather_armor","chain_shirt","chain_mail","robe_of_wisdom"]:
		if inventory.count_of(item_id)==0 and inventory.add_item(item_id):given+=1
	game._show_combat_notice("Outfit test items in inventory: %d added. Equip to activate stats." % given)
