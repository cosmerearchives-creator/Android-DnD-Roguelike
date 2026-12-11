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
	if not _is_shifter_monk() or not is_instance_valid(game.player) or game.player_hp<=0:return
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
			var profile:Dictionary=game.SHIFTER_MONK.attack(game.player_character.get("scores",{}),1,shifted)
			_play_shifter_source_attack()
			game._resolve_player_strike(target,profile)
		else:
			game._show_combat_notice("No target in melee range")
	game._save_combat_status()
	_update_shifter_status()
	game._update_combat_hud()

func _shifter_tick(delta:float)->void:
	if not _is_shifter_monk():return
	var was_active=bool(shifter_shift.get("active",false))
	if was_active:
		game.SHIFTER_MONK.tick_shifting(shifter_shift,delta)
		if not bool(shifter_shift.get("active",false)):
			game.player_temp_hp=0
			game._show_combat_notice("Shifting expired")
		else:game.player_temp_hp=int(shifter_shift.get("temp_hp",0))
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
