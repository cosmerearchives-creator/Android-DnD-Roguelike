extends Node3D
const BAG=preload("res://inventory_data.gd")
const REST=preload("res://rest_rules.gd")
const CAST=preload("res://class_spellcasting.gd")
var failures:Array[String]=[]
func _ready()->void:
	process_mode=Node.PROCESS_MODE_ALWAYS
	call_deferred("run")
func check(value:bool,reason:String)->void:
	if not value:failures.append(reason)
func run()->void:
	var world=get_node("Room")
	await get_tree().process_frame
	world.set_process(false)
	world.set_physics_process(false)
	world.enemies.set_physics_process(false)
	world._hero_class="Cleric"
	# The shared six-character inventory requires an explicit owner/class context.
	BAG.set_active_character("inventory_refactor_cleric","Cleric","Human","")
	world.player_character.merge({"origin_id":"unknown_shifter","class":"Cleric","race":"Human","subrace":"","complete":true,"level":1,"scores":{"STR":10,"DEX":14,"CON":12,"INT":10,"WIS":14,"CHA":10},"choices":{},"background":"Acolyte"},true)
	world._original_player_scores=world.player_character.scores.duplicate(true)
	world.rest_state=REST.new_state("Cleric")
	CAST.register_resources("Cleric",world.player_character.scores,world.rest_state,world.player_character)
	REST.spend_resource(world.rest_state,CAST.WAR_PRIEST)
	var visual:Node3D=world.player.get_node("CharacterVisual")
	var rig:Skeleton3D=visual.find_child("Skeleton3D",true,false)
	var bone_count:int=rig.get_bone_count()
	var meshes:Dictionary={}
	for mesh in visual.find_children("*","MeshInstance3D",true,false):meshes[mesh]=mesh.mesh
	var bag=BAG.new()
	for id in ["scale_mail","shield","chain_mail","robe_of_wisdom","mindcrystal_staff"]:
		if bag.count_of(id)==0:check(bag.add_item(id),"catalog item available "+id)
	check(bag.set_slot("Body","scale_mail") and bag.set_slot("Off Hand","shield"),"equip armor and shield")
	world._on_equipment_changed("Body","scale_mail")
	world._on_equipment_changed("Off Hand","shield")
	check(world._current_player_ac()==18 and world.enemies.player_ac==18,"armor/shield AC synchronized")
	check(world.inventory_equipment.player_cached_ac==world.player_cached_ac,"single equipment cache owner")
	bag=BAG.new()
	check(bag.set_slot("Body","chain_mail"),"equip chain mail")
	world._on_equipment_changed("Body","chain_mail")
	check(world.player_speed_penalty_ft==10,"heavy armor strength speed penalty")
	bag=BAG.new()
	check(bag.set_slot("Body","robe_of_wisdom"),"equip wisdom robe")
	world._on_equipment_changed("Body","robe_of_wisdom")
	check(world.player_character.scores.WIS==16 and world.player_speed_penalty_ft==0,"equipment ability and speed effects")
	check(CAST.remaining(world.rest_state,CAST.WAR_PRIEST)==1,"equipment does not refill spent class uses")
	for mesh in meshes:check(mesh.mesh==meshes[mesh],"generic equipment keeps source appearance")
	check(rig.get_bone_count()==bone_count,"original rig unchanged")
	world.toggle_inventory()
	check(get_tree().paused and not world.hud.visible and world.inventory_panel==world.inventory_equipment.inventory_panel,"inventory opens and pauses with one owner")
	var overlay=world.inventory_panel
	world.toggle_inventory("Quest")
	check(world.inventory_panel==overlay,"tab switch reuses inventory")
	var sheet:Dictionary=world._character_sheet_summary()
	check(sheet.Abilities.WIS==16 and sheet.AC==14,"character sheet reflects gear")
	world.inventory_panel._set_main_view("Actions")
	world.inventory_panel.actions_panel._choose("Dodge")
	check(world.active_combat_action=="Dodge" and world.hud.primary_action=="Dodge","action selection signal after extraction")
	world._inventory_closed()
	check(world.inventory_panel==null and not get_tree().paused and world.hud.visible,"inventory closes and restores HUD")
	await get_tree().process_frame
	bag=BAG.new()
	bag.set_slot("Body","")
	world._on_equipment_changed("Body","")
	check(world.player_character.scores.WIS==14,"unequip restores base scores")
	check(BAG.new().equipped_id("Off Hand")=="shield","equipment persisted")
	# A catalog-backed corpse fixture exercises the real transfer/claim path.
	var corpse:=Node3D.new()
	world.enemies.add_child(corpse)
	corpse.position=world.player.position+Vector3.RIGHT
	var data:Dictionary={"body":corpse,"kind":"Dropped Weapon","weapon":"mindcrystal_staff","variant":0,"enhancement":0,"component":"holy_water","looted":false}
	world.enemies.corpses.append(data)
	var before:int=BAG.new().count_of("mindcrystal_staff")
	var water_before:int=BAG.new().count_of("holy_water")
	world._search_nearest_corpse()
	var panel=world.loot_dialog
	check(panel!=null and panel.name=="CorpseLootScreen" and get_tree().paused,"desktop loot modal")
	panel.closed.emit()
	check(world.loot_dialog==null and not get_tree().paused and BAG.new().count_of("mindcrystal_staff")==before,"loot cancel transfers nothing")
	await get_tree().process_frame
	world._search_nearest_corpse()
	world.loot_dialog.take_all.emit()
	check(world.loot_dialog==null and not get_tree().paused,"loot confirm closes and resumes")
	check(BAG.new().count_of("mindcrystal_staff")==before+1 and BAG.new().count_of("holy_water")==water_before+1,"actual loot transfers once")
	world._search_nearest_corpse()
	check(world.loot_dialog==null,"claimed corpse cannot duplicate loot")
	await get_tree().process_frame
	world.pc_mode=false
	data.looted=false
	data.component=""
	world._search_nearest_corpse()
	var dialog:ConfirmationDialog=world.loot_dialog
	check(dialog!=null and get_tree().paused,"mobile loot confirmation retained")
	dialog.confirmed.emit()
	dialog.hide()
	check(world.loot_dialog==null and not get_tree().paused and BAG.new().count_of("mindcrystal_staff")==before+2,"mobile transfer and cleanup")
	print("INVENTORY_EQUIPMENT_REFACTOR_RESULT failures=",failures)
	get_tree().quit(0 if failures.is_empty() else 1)
