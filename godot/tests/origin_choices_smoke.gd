extends SceneTree
## Character creation choices for all six origins: class, style, cantrips, spells, and what is saved.
const PROFILE=preload("res://character_profile.gd")
const LOADOUT=preload("res://spell_loadout.gd")
const INVENTORY=preload("res://inventory_data.gd")
const WEAPONS=preload("res://origin_weapons.gd")
var failures:Array[String]=[]
func _initialize()->void:call_deferred("run")
func check(ok:bool,why:String)->void:
	if not ok:failures.append(why);printerr("CHOICE_FAIL ",why)
func shot(name:String)->void:
	if DisplayServer.get_name()=="headless" or OS.get_environment("CHOICE_SHOTS")=="":return
	for i in 8:await process_frame
	root.get_texture().get_image().save_png(OS.get_environment("CHOICE_SHOTS")+"/"+name+".png")
func run()->void:
	root.size=Vector2i(1280,720)
	# Loaded here: the creator needs the autoloads, which are not there yet at preload time.
	var ui:Control=(load("res://origin_character_select.tscn") as PackedScene).instantiate()
	root.add_child(ui)
	current_scene=ui
	for i in 5:await process_frame
	var plans:={0:["Cantrips","Spells"],1:[],2:[],3:["Cantrips","Spells"],4:[],5:["Cantrips","Spells"]}
	for index in 6:
		ui._select(index)
		var id:String=str(ui.ROSTER[index].id)
		var steps:Array=ui._steps()
		check(steps.slice(steps.find("Abilities")+1)==plans[index],"%s steps %s" % [id,steps])
		ui._show_step("Class")
		check(ui.class_row.get_child_count()==2,id+" shows two class places")
		check((ui.class_row.get_child(1) as Button).disabled==(id!="unknown_shifter"),id+" second class")
		if index==0:await shot("class_cleric")
		for guard in 12:
			if ui._is_last_step(ui.current_step) and (ui.current_step not in ["Cantrips","Spells"] or ui._picks_complete()):break
			if ui.current_step in ["Cantrips","Spells"]:
				check(ui.action_button.disabled,"%s cannot skip %s" % [id,ui.current_step])
				var held:String=ui.current_step+ui.spell_phase
				ui._proceed()
				check(ui.current_step+ui.spell_phase==held,id+" stays until the choice is made")
				ui._toggle_pick(str(ui._pick_pool()[0]))
				ui._fill_picks()
				check(str(ui._pick_pool()[0]) in ui._pick_list() and not ui.action_button.disabled,"%s %s filled" % [id,held])
				await shot("%s_%s_%s" % [id,ui.current_step,ui.spell_phase])
				if ui._is_last_step(ui.current_step):break
			ui._proceed()
		check(ui.action_button.text=="Save & Play" and not ui.action_button.disabled,id+" reaches Save & Play: "+ui.action_button.text)
		if index==3:
			check(ui.chosen_wizard_cantrips.size()==3 and ui.chosen_wizard_spells.size()==6 and ui.chosen_prepared.size()==4,"wizard 3 / 6 / 4")
			ui._go_back()
			check(ui.spell_phase=="book" and ui.current_step=="Spells","back returns to the spellbook")
			var dropped:String=ui.chosen_prepared[0]
			ui._toggle_pick(dropped)
			check(dropped not in ui.chosen_prepared,"a spell taken out of the book is no longer prepared")
	# The Shifter can be a Fighter.
	ui._select(4)
	ui._show_step("Class")
	ui._choose_class("Fighter")
	check(ui._class_id()=="Fighter" and ui.style_row.visible,"the Shifter can be a Fighter and picks a style")
	await shot("class_fighter")
	ui._show_step("Features")
	check(ui.spell_card_buttons.has("Second Wind"),"Fighter features listed")
	var save:=ConfigFile.new()
	check(ui.SHIFTER.write(save,ui.ability_scores,"Fighter","Defense"),"Fighter saved")
	save.set_value("hero","generation","choice-test")
	save.save("user://hero.cfg")
	var record:Dictionary=PROFILE.read(save)
	check(record["class"]=="Fighter" and PROFILE.class_choice_valid(record) and record.fighting_style=="Defense","the Fighter record is valid")
	check(PROFILE.level_one_max_hp(record,"Fighter")==11 and PROFILE.skills_for(record).size()==5,"d10 hit die, same five skills")
	ui._select(3)
	check(not ui.SHIFTER.write(ConfigFile.new(),ui.SHIFTER.BASE,"Wizard"),"only the approved classes")
	# Weapon type follows the origin.
	check(WEAPONS.allows("unknown_gnome","mindcrystal_staff") and not WEAPONS.allows("unknown_gnome","azure_starforged_cannon"),"gnome holds staves")
	for id in WEAPONS.ALLOWED:
		for class_id in WEAPONS.CLASSES[id]:
			if class_id=="" or (WEAPONS.ALLOWED[id] as Array).is_empty():continue
			INVENTORY.set_active_character(id,class_id,"","")
			var bag:=INVENTORY.new()
			var usable:=0
			for weapon in ["voidreaver_greatsword","azuremoon_bow","sunforged_scepter","azure_starforged_cannon","mindcrystal_staff"]:
				if bag.compatible(weapon,"Main Hand"):usable+=1
			check(usable==1,"%s as %s can equip exactly its own weapon (%d)" % [id,class_id,usable])
	print("CHOICE_RESULT failures=",failures.size())
	quit(1 if failures.size()>0 else 0)
