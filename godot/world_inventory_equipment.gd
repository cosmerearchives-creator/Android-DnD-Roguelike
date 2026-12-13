extends Node
## Inventory/equipment/loot integration; current data/rule/UI helpers remain unchanged.
const COMBAT=preload("res://creature_combat_stats.gd")
var game:Node3D
var inventory_panel: Control
var loot_dialog:Node
var _loot_hud_previous_z:int=0
var _loot_hud_available := false
var player_speed_penalty_ft:=0
var player_cached_ac:=int(COMBAT.TEST_PLAYER.ac)
var _original_player_scores:Dictionary={}

func _ready()->void:
	game=get_parent()

func _provision_gnome_staff()->void:
	# One-time upgrade of pre-existing local Gnome saves, without resetting or
	# changing any player-chosen inventory. New Gnomes already start equipped.
	if not game._is_predefined_gnome():return
	var generation:String=str(game.player_character.get("generation",""))
	if generation.is_empty():return
	var marker=ConfigFile.new()
	var stamp="user://gnome_mindcrystal_grant.cfg"
	if marker.load(stamp)==OK and str(marker.get_value("gnome","generation",""))==generation:return
	var gear=game.INVENTORY.new()
	if gear.count_of(game.GNOME_STAFF.ID)==0 and not gear.add_item(game.GNOME_STAFF.ID):
		push_error("Could not grant original Mindcrystal Staff to existing Gnome save")
		return
	if gear.equipped_id("Main Hand")=="" and not gear.set_slot("Main Hand",game.GNOME_STAFF.ID):
		push_error("Mindcrystal Staff is owned but not equipable")
		return
	marker.set_value("gnome","generation",generation)
	if marker.save(stamp)!=OK:push_error("Mindcrystal Staff grant marker could not be saved")

func _refresh_equipped_abilities(body_id:String)->void:
	if not bool(game.player_character.get("complete",false)):return
	if _original_player_scores.is_empty():
		_original_player_scores=game.player_character.get("scores",{}).duplicate(true)
	game.player_character["scores"]=game.EQUIPMENT_ABILITIES.adjusted_scores(_original_player_scores,body_id)
	# War Priest uses the same WIS modifier. Adjust the maximum without
	# refilling spent uses or permanently modifying hero.cfg.
	if game.CLASS_CASTING.is_caster(game._hero_class) and not game.rest_state.is_empty():
		var old_max:int=int(game.rest_state.get("resources",{}).get(game.CLASS_CASTING.WAR_PRIEST,{}).get("max",0))
		game.CLASS_CASTING.register_resources(game._hero_class,game.player_character.get("scores",{}),game.rest_state,game.player_character)
		var next_max:int=int(game.rest_state.get("resources",{}).get(game.CLASS_CASTING.WAR_PRIEST,{}).get("max",0))
		if next_max!=old_max:game._persist_rest_state()

func _on_equipment_changed(slot: String, item_id: String) -> void:
	if not is_instance_valid(game.player):return
	if slot in ["Main Hand","Off Hand"]:game.offhand_followup_left=0.0
	if slot=="Main Hand" and game.class_effect_active("Light"):
		game.class_spell_effects.erase("Light")
		game._sync_spell_light()
		game._save_combat_status()
	if slot=="Body":
		if not game.ARMOR.data(item_id).is_empty():game.class_spell_effects.erase("Mage Armor")
		_refresh_equipped_abilities(item_id)
		_refresh_player_armor_speed()
	if slot in ["Body","Off Hand"]:_refresh_player_ac()
	if slot in ["Body","Off Hand"] and is_instance_valid(inventory_panel):
		inventory_panel.set_character_summary(_character_sheet_summary())
	if is_instance_valid(game.enemies):game.enemies.player_ac=_current_player_ac()
	var visual=game.player.get_node_or_null("CharacterVisual") as Node3D
	if visual==null:return
	if game._is_predefined_origin():
		# Both originals retain their own 28-bone rigs and source animations.
		# Never attach the unrelated legacy 66/82-bone weapon/armor rig.
		if slot=="Main Hand":game.player_weapon_item=item_id
		if game._is_predefined_gnome() and slot=="Main Hand":
			if not game.GNOME_STAFF.attach(visual,item_id==game.GNOME_STAFF.ID):
				push_error("Original Gnome staff attachment failed")
		elif not game._is_predefined_gnome() and slot in ["Main Hand","Off Hand"]:
			if not preload("res://origin_signature_equipment.gd").attach(visual,game._origin_visual_id(),slot,item_id):
				push_error("Original signature item attachment failed")
		game._update_active_attack_display()
		return
	if slot=="Body":
		game.WEARABLE.apply_item(visual,game.arena_preview_item if game.combat_arena_mode and not game.arena_preview_item.is_empty() else item_id)
	elif slot=="Main Hand":
		game.player_weapon_item=item_id
		game._last_fitted_clip = ""
		game._last_fitted_weapon = ""
		if not game.WEAPONS.attach_visual(visual,item_id,game.INVENTORY.new().equipped_variant("Main Hand"),"Auto",game.INVENTORY.new().equipped_enhancement("Main Hand")):
			push_error("Equipped weapon visual missing or incompatible")
		# Refresh the chosen attack icon after changing equipped weapons.
		game._update_active_attack_display()
		# Preserve the AnimationTree source and immediately select the appropriate
		# original authored clip for the newly equipped weapon.
		var animator=visual.get_node_or_null("SharedHumanoidAnimations") as AnimationPlayer
		var layer=visual.get_node_or_null(game.LAYERED.NODE_NAME) as AnimationTree
		if is_instance_valid(animator) and is_instance_valid(layer):
			var selected_clip=game.WEAPONS.idle_clip(item_id)
			if not animator.has_animation(selected_clip):selected_clip="Idle"
			game.LAYERED.locomote(layer,selected_clip)

func _inventory_closed() -> void:
	game.get_tree().paused = false
	if is_instance_valid(inventory_panel):
		inventory_panel.queue_free()
		inventory_panel = null
	_show_fps_overlay(true)
	if is_instance_valid(game.hud):
		game.hud.visible = true
		game.hud.set_process_input(true)
		# The inventory releases shared item-preview viewports on close.
		# Rebuild the HUD weapon preview from its original source GLB.
		game.hud.set_primary_action("","")
		game._update_active_attack_display()
	game._sync_pc_mouse_mode()

# Combat arena is intentionally disposable. Never replace the character's
# forest HP, spell/rest usage or running clock in the shared user:// saves.

## The FPS box shares the top-right corner with the inventory's close button.
func _show_fps_overlay(shown:bool)->void:
	if is_instance_valid(game.performance_diagnostics):
		game.performance_diagnostics.visible=shown

func toggle_inventory(tab: String = "") -> void:
	if is_instance_valid(inventory_panel) and tab != "":
		inventory_panel._select_tab(tab)
		return
	if is_instance_valid(inventory_panel):
		_inventory_closed()
		return
	if is_instance_valid(game.menu_panel): game.menu_panel.hide()
	game.stick = Vector2.ZERO
	game.hud.set_process_input(false)
	game.hud.visible = false
	_show_fps_overlay(false)
	var overlay:Control=preload("res://minimal_inventory_screen.tscn").instantiate()
	overlay.process_mode = Node.PROCESS_MODE_ALWAYS
	overlay.testing_branch_room=game.testing_branch_room
	inventory_panel = overlay
	game.hud.get_parent().add_child(overlay)
	overlay.set_hud_state(game.hud)
	overlay.equipment_changed.connect(_on_equipment_changed)
	# Drinking closes the bag so the result can be seen.
	overlay.use_requested.connect(func(id:String):
		_inventory_closed()
		if not preload("res://healing_potions.gd").drink(game,id):game._show_combat_notice("You can't drink that now"))
	# Resolve the current hub hero, never the stale hero.cfg snapshot.
	overlay.set_model(str(game.player_character.get("origin_id",game._origin_visual_id())))
	overlay.set_goblin_kills(game.quest_goblin_kills)
	overlay.set_character_summary(_character_sheet_summary())
	# Phones and PC share the same unlocked Actions / Bonus Actions list.
	overlay.set_action_data(game._action_definitions(),str(game.action_preferences.owner),game.active_combat_action)
	overlay.action_selected.connect(func(id:String):
		game.action_preferences=game.ACTION_PREFERENCES.new(game.action_preferences.owner)
		game._select_combat_action(id))
	overlay.shortcut_assigned.connect(func(_id:String,_digit:int):
		game.action_preferences=game.ACTION_PREFERENCES.new(game.action_preferences.owner)
		game._update_active_attack_display())
	overlay.casting_mode_changed.connect(func(_id:String,_mode:String):
		game.action_preferences=game.ACTION_PREFERENCES.new(game.action_preferences.owner)
		game._update_active_attack_display())
	if tab != "": overlay._select_tab(tab)
	overlay.closed.connect(_inventory_closed)
	game._sync_pc_mouse_mode()
	game.get_tree().paused = true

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
	game.hud.get_parent().add_child(panel)
	loot_dialog=panel
	_loot_hud_previous_z=game.hud.z_index
	# The mockup preserves the clock and the four-action HUD over black.
	game.hud.z_index=10
	game.hud.set_process_input(false)
	panel.closed.connect(func():panel.hide())
	panel.take_all.connect(func():
		# Transfer only verified real drops, retaining the corpse on failure.
		if not is_instance_valid(corpse) or game.enemies.corpse_weapon(corpse).is_empty():
			panel.set_error("This corpse is no longer available")
			return
		var gear=game.INVENTORY.new()
		if not game.bounty_area_mode and not gear.add_item(weapon_id,int(item.get("variant",0)),int(item.get("enhancement",0))):
			panel.set_error("Inventory could not store the weapon")
			return
		if game.enemies.claim_corpse_weapon(corpse):
			if game.bounty_area_mode:
				preload("res://hub_essence_bank.gd").record_portal_loot(weapon_id)
				if component_id!="":preload("res://hub_essence_bank.gd").record_portal_loot(component_id)
			elif component_id!="":gear.add_item(component_id)
			game._show_combat_notice("Looted "+str(gear.detail(weapon_id).get("name",weapon_id)))
			panel.hide()
		else:
			# Existing transfer path saves weapon before consuming corpse.
			# Claim should be stable while the world is paused.
			panel.set_error("Could not claim the corpse; check inventory"))
	panel.visibility_changed.connect(func():
		if panel.visible:return
		if loot_dialog==panel:loot_dialog=null
		game.hud.z_index=_loot_hud_previous_z
		game.hud.set_process_input(true)
		game.get_tree().paused=false
		panel.queue_free()
		game._sync_pc_mouse_mode())
	game.get_tree().paused=true
	game._sync_pc_mouse_mode()

func _search_nearest_corpse() -> void:
	if not is_instance_valid(game.enemies) or not is_instance_valid(game.player):return
	if is_instance_valid(loot_dialog):return
	var corpse:Node3D=game.enemies.nearest_corpse(game.player.global_position)
	if not is_instance_valid(corpse):
		game._show_combat_notice("No searchable corpse nearby")
		return
	var item:Dictionary=game.enemies.corpse_weapon(corpse)
	if item.is_empty():return
	if game.pc_mode:
		_open_pc_corpse_loot(corpse,item)
		return
	# Android keeps its existing compact loot confirmation and controls.
	var id=str(item.id)
	var details:Dictionary=game.INVENTORY.new().detail(id)
	var item_name=str(details.get("name",id))+(" +%d" % int(item.get("enhancement",0)) if int(item.get("enhancement",0))>0 else "")
	var component=str(item.get("component",""))
	if component!="":
		item_name+=" and "+str(game.INVENTORY.new().detail(component).get("name",component))
	var dialog=ConfirmationDialog.new()
	dialog.name="CorpseLootDialog"
	dialog.title="Search Corpse"
	dialog.dialog_text="Found: %s\nTake the loot?" % item_name
	dialog.ok_button_text="Take Loot"
	dialog.process_mode=Node.PROCESS_MODE_ALWAYS
	game.add_child(dialog)
	loot_dialog=dialog
	dialog.confirmed.connect(func():
		# Save first; consume the corpse's loot only on successful transfer.
		var gear=game.INVENTORY.new()
		if game.bounty_area_mode or gear.add_item(id,int(item.variant),int(item.get("enhancement",0))):
			if game.enemies.claim_corpse_weapon(corpse):
				if game.bounty_area_mode:
					preload("res://hub_essence_bank.gd").record_portal_loot(id)
					if component!="":preload("res://hub_essence_bank.gd").record_portal_loot(component)
				elif component!="":gear.add_item(component)
				game._show_combat_notice("Looted " + item_name)
		else:
			game._show_combat_notice("Inventory could not store the weapon")
	)
	dialog.visibility_changed.connect(func():
		if not dialog.visible:
			game.get_tree().paused=false
			if loot_dialog==dialog:loot_dialog=null
			dialog.queue_free()
			game._sync_pc_mouse_mode()
	)
	dialog.popup_centered(Vector2i(440,200))
	game.get_tree().paused=true
	game._sync_pc_mouse_mode()

func _refresh_player_armor_speed()->void:
	player_speed_penalty_ft=0
	if not bool(game.player_character.get("complete",false)):return
	var equipment=game.INVENTORY.new()
	player_speed_penalty_ft=game.ARMOR.heavy_speed_penalty(equipment.equipped_id("Body"),game.CHAR_PROFILE.score(game.player_character,"STR"),str(game.player_character.get("race","")))

func _current_player_ac()->int:
	return player_cached_ac

func _refresh_player_ac()->void:
	player_cached_ac=int(COMBAT.TEST_PLAYER.ac)
	if not bool(game.player_character.get("complete",false)):return
	var equipment=game.INVENTORY.new()
	var body_id:String=equipment.equipped_id("Body")
	var defense:int=1 if game._fighter_style()=="Defense" and not game.ARMOR.data(body_id).is_empty() else 0
	player_cached_ac=game.ARMOR.ac(body_id,equipment.equipped_id("Off Hand") in ["shield","sunforged_aegis"],
		game.CHAR_PROFILE.score(game.player_character,"DEX"),
		equipment.equipped_enhancement("Body"),equipment.equipped_enhancement("Off Hand"),defense)
	if game._is_shifter_monk():
		var unarmored=game.SHIFTER_MONK.unarmored_ac(game.player_character.get("scores",{}),body_id,equipment.equipped_id("Off Hand") in ["shield","sunforged_aegis"])
		if unarmored>=0:player_cached_ac=unarmored
	if game.class_effect_active("Mage Armor") and game.ARMOR.data(body_id).is_empty():player_cached_ac+=3
	if game.class_effect_active("Shield of Faith"):player_cached_ac+=2
	if game.class_effect_active("Shield"):player_cached_ac+=5
	player_cached_ac+=preload("res://artificer_features.gd").ac_bonus(game)
	if is_instance_valid(game.enemies):game.enemies.player_ac=player_cached_ac

func _character_sheet_summary()->Dictionary:
	var result:Dictionary={"HP":game.player_hp,"MaxHP":game.player_max_hp,"TempHP":game.player_temp_hp,
		"AC":_current_player_ac(),"Level":int(game.player_character.get("level",1)),"Class":game._hero_class,
		"XP":preload("res://progression_rules.gd").describe(game),
		"Passive Perception":game._player_passive_perception(),
		"Hit Dice":"%d/%d d%d" % [game.REST.available_dice(game.rest_state,game._hero_class),int(game.rest_state.get("hit_dice",{}).get(game._hero_class,1)),game.REST.hit_die(game._hero_class)],
		"Exhaustion":game.CONDITIONS.exhaustion_level(game.player_conditions),
		"Race":str(game.player_character.get("race","")),"Subrace":str(game.player_character.get("subrace","")),
		"Speed":int(game.player_racial_profile.get("speed_ft",30))-player_speed_penalty_ft,
		"Proficiency":game.CORE.proficiency_bonus(1),"Abilities":{},
		"Skills":{},"Saving Throws":{},"Resistances":[],"Features":[],"Proficiencies":[]}
	if not bool(game.player_character.get("complete",false)):return result
	var skills:Array=game.CHAR_PROFILE.skills_for(game.player_character)
	var racial:Dictionary=game.player_racial_profile
	var features:Array=racial.get("traits",[]).duplicate()
	if game.INVENTORY.new().equipped_id("Body")==game.EQUIPMENT_ABILITIES.ROBE_ID:
		features.append("Robe of Wisdom: +2 WIS while equipped (custom)")
	if game._hero_class=="Fighter":
		features.append("Fighting Style: "+str(game.player_character.get("fighting_style","Defense")))
	elif game._hero_class=="Wizard":
		features.append("Spellbook")
	elif game._hero_class=="Cleric":
		features.append("War Domain")
	elif game._is_shifter_monk():
		features.append_array(["Martial Arts","Unarmored Defense"])
	if game._is_shifter():
		features.append_array(["Tamed The Beast Within","Discovery"])
		result["Shifting"]=game._shifter_status_text() if bool(game.shifter_shift.get("active",false)) else "Ready" if int(game.shifter_shift.get("uses",0))>0 else "Spent"
	result["Background"]=str(game.player_character.get("background","Soldier"))
	var profs:Array=skills.duplicate()
	for key in ["weapons","armors","tools"]:
		for item in racial.get(key,[]):
			if item not in profs:profs.append(item)
	for key in ["weapons","tools"]:
		for item in game.player_character.get("choices",{}).get(key,[]):
			if item not in profs:profs.append(item)
	for tool in game.CHAR_PROFILE.BACKGROUNDS.get(str(game.player_character.get("background","Soldier")),{}).get("tools",[]):
		if tool not in profs:profs.append(tool)
	for ability in game.CORE.ABILITIES:
		var score:int=game.CHAR_PROFILE.score(game.player_character,ability)
		result["Abilities"][ability]=score
		result["Saving Throws"][ability]=game.CHAR_PROFILE.saving_throw_bonus(game.player_character,game._hero_class,ability,1)
	for skill in game.CORE.SKILLS:
		result["Skills"][skill]=game.CORE.skill_modifier(skill,game.player_character.scores,skills,1)
	result["Resistances"]=game.CORE.resistances(str(game.player_character.race),str(game.player_character.subrace))
	result["Features"]=features
	if game._is_shifter():
		var trained:Array=["Simple weapons","shortswords","Strength saving throws","Dexterity saving throws"] if game._is_shifter_monk() else ["Simple weapons","martial weapons","all armor","shields","Strength saving throws","Constitution saving throws"]
		for field in trained+["Woodcarver's Tools","Herbalism Kit","Common","Sylvan"]:
			if field not in profs:profs.append(field)
	result["Proficiencies"]=profs
	result["Attack"]=game._player_attack_profile()
	return result
