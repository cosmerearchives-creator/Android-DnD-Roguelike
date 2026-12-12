extends RefCounted
## The in-game spell choice window. "learn" fills the places a new level opened
## (what was learned before stays); "prepare" swaps the prepared list.
const FANTASY=preload("res://creator_ui/creator_fantasy_theme.gd")
const LOADOUT=preload("res://spell_loadout.gd")
const SPELLS=preload("res://level_one_spells.gd")
const ICONS=preload("res://spell_icon_registry.gd")
const NODE_NAME:="SpellChoice"
const TITLES:={"cantrips":"Cantrips","book":"Spellbook","known":"Spells known","prepared":"Prepared spells"}

static func offer_if_needed(game:Node)->void:
	if game.get_node_or_null(NODE_NAME)!=null or game.get_node_or_null("SubclassChoice")!=null:return
	if not is_instance_valid(game.player) or game.get_tree().paused or not LOADOUT.needs_choice(game):return
	open(game,"learn")

static func can_prepare(game:Node)->bool:
	return int(LOADOUT.limits(game._hero_class,game.player_character).prepared)>0 and not bool(game.player_character.get("all_spells",false))

static func open(game:Node,mode:String)->void:
	if game.get_node_or_null(NODE_NAME)!=null:return
	var layer:=CanvasLayer.new()
	layer.name=NODE_NAME
	layer.layer=80
	layer.process_mode=Node.PROCESS_MODE_ALWAYS
	layer.add_to_group("modal_ui")
	var mine:=LOADOUT.chosen(game._hero_class,game.player_character)
	layer.set_meta("mode",mode)
	layer.set_meta("picks",mine.duplicate(true))
	layer.set_meta("locked",mine.duplicate(true) if mode=="learn" else {})
	game.add_child(layer)
	var shade:=ColorRect.new()
	shade.color=Color(0.0,0.025,0.04,0.86)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	layer.add_child(shade)
	var center:=CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	layer.add_child(center)
	var card:=PanelContainer.new()
	center.add_child(card)
	var column:=VBoxContainer.new()
	column.add_theme_constant_override("separation",8)
	card.add_child(column)
	var view:Vector2=game.get_viewport().get_visible_rect().size
	var heading:=Label.new()
	heading.text="Prepare your spells" if mode=="prepare" else "Choose your spells"
	heading.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	FANTASY.label(heading,25,"title")
	column.add_child(heading)
	var scroll:=ScrollContainer.new()
	scroll.custom_minimum_size=Vector2(minf(900.0,view.x-60.0),minf(520.0,view.y-230.0))
	scroll.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED
	column.add_child(scroll)
	var stack:=VBoxContainer.new()
	stack.name="Sections"
	stack.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	stack.add_theme_constant_override("separation",8)
	scroll.add_child(stack)
	var about:=Label.new()
	about.name="About"
	about.text="Pick a spell to read what it does."
	about.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	about.custom_minimum_size=Vector2(minf(900.0,view.x-60.0),62)
	FANTASY.label(about,16)
	about.clip_text=true
	column.add_child(about)
	var row:=HBoxContainer.new()
	row.alignment=BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation",24)
	column.add_child(row)
	for entry in [["Fill","Fill the rest for me",fill],["Done","Confirm",confirm]]:
		var button:=Button.new()
		button.name=str(entry[0])
		button.text=str(entry[1])
		button.custom_minimum_size=Vector2(230,44)
		FANTASY.button(button,19,true)
		button.pressed.connect((entry[2] as Callable).bind(game))
		row.add_child(button)
	refresh(game)
	game.get_tree().paused=true
	game._sync_pc_mouse_mode()

static func _sections(game:Node,mode:String)->Array:
	var limit:=LOADOUT.limits(game._hero_class,game.player_character)
	var out:Array=[]
	for key in (["prepared"] if mode=="prepare" else ["cantrips","book","known","prepared"]):
		if int(limit[key])>0:out.append(key)
	return out

static func options(game:Node,key:String,picks:Dictionary)->Array:
	var class_id:String=game._hero_class
	if key=="cantrips":return LOADOUT.cantrip_pool(class_id,game.player_character)
	if key=="prepared" and class_id=="Wizard":return (picks.get("book",[]) as Array).duplicate()
	return LOADOUT.spell_pool(class_id,game.player_character)

static func places(game:Node,key:String,picks:Dictionary)->int:
	return mini(int(LOADOUT.limits(game._hero_class,game.player_character)[key]),options(game,key,picks).size())

static func describe(spell:String)->String:
	var row:Dictionary=preload("res://combat_action_catalog.gd").spell_row(spell)
	var level:=SPELLS.spell_level(spell)
	var kind:="%s cantrip" % SPELLS.school(spell) if level==0 else "Level %d %s" % [level,SPELLS.school(spell).to_lower()]
	return "%s (%s). %s" % [spell,kind,str(row.get("description",""))]

static func refresh(game:Node)->void:
	var layer:=game.get_node_or_null(NODE_NAME)
	if layer==null:return
	var picks:Dictionary=layer.get_meta("picks")
	var locked:Dictionary=layer.get_meta("locked")
	var stack:=layer.find_child("Sections",true,false) as VBoxContainer
	for child in stack.get_children():
		stack.remove_child(child)
		child.queue_free()
	var ready:=true
	for key in _sections(game,str(layer.get_meta("mode"))):
		var need:=places(game,key,picks)
		var have:int=(picks.get(key,[]) as Array).size()
		ready=ready and have>=need
		var title:=Label.new()
		title.text="%s   %d / %d" % [TITLES[key],have,need]
		FANTASY.label(title,20)
		stack.add_child(title)
		if key=="known":
			var note:=Label.new()
			note.text="One of these may come from any school; the rest must be %s." % ("enchantment or illusion" if game._hero_class=="Rogue" else "abjuration or evocation")
			FANTASY.label(note,15)
			stack.add_child(note)
		var flow:=HFlowContainer.new()
		flow.add_theme_constant_override("h_separation",6)
		flow.add_theme_constant_override("v_separation",6)
		stack.add_child(flow)
		for spell in options(game,key,picks):
			var button:=Button.new()
			button.name=("%s_%s" % [key,spell]).validate_node_name().replace(" ","_")
			button.text=str(spell)+("  (2)" if SPELLS.spell_level(str(spell))==2 else "")
			button.icon=ICONS.texture_for(str(spell))
			button.add_theme_constant_override("icon_max_width",24)
			button.toggle_mode=true
			button.button_pressed=spell in picks.get(key,[])
			button.custom_minimum_size.y=38
			FANTASY.button(button,16)
			button.modulate=Color(1.0,0.92,0.62) if button.button_pressed else Color(0.8,0.8,0.8)
			button.disabled=spell in locked.get(key,[])
			button.pressed.connect(toggle.bind(game,key,str(spell)))
			button.mouse_entered.connect(_say.bind(layer,str(spell)))
			flow.add_child(button)
	(layer.find_child("Done",true,false) as Button).disabled=not ready

static func _say(layer:Node,spell:String)->void:
	(layer.find_child("About",true,false) as Label).text=describe(spell)

static func toggle(game:Node,key:String,spell:String)->void:
	var layer:=game.get_node_or_null(NODE_NAME)
	if layer==null:return
	_say(layer,spell)
	var picks:Dictionary=layer.get_meta("picks")
	var list:Array=picks.get(key,[])
	if spell in (layer.get_meta("locked") as Dictionary).get(key,[]):return
	if spell in list:
		list.erase(spell)
		# A spell taken back out of the book cannot stay prepared.
		if key=="book":(picks.get("prepared",[]) as Array).erase(spell)
	elif list.size()<places(game,key,picks):
		list.append(spell)
		if key=="known" and LOADOUT.fit_known(game._hero_class,list,options(game,key,picks)).size()<list.size():
			list.erase(spell)
			(layer.find_child("About",true,false) as Label).text="Only one spell may come from outside your archetype's schools."
	picks[key]=list
	refresh.call_deferred(game)

static func fill(game:Node)->void:
	var layer:=game.get_node_or_null(NODE_NAME)
	if layer==null:return
	var picks:Dictionary=layer.get_meta("picks")
	var record:Dictionary=game.player_character.duplicate()
	record["spell_picks"]=picks.duplicate(true)
	layer.set_meta("picks",LOADOUT.resolve(game._hero_class,record))
	refresh.call_deferred(game)

static func confirm(game:Node)->void:
	var layer:=game.get_node_or_null(NODE_NAME)
	if layer==null:return
	LOADOUT.store(game,layer.get_meta("picks"))
	layer.remove_from_group("modal_ui")
	game.remove_child(layer)
	layer.queue_free()
	game.get_tree().paused=false
	game._sync_pc_mouse_mode()
	game._show_combat_notice("Spells ready")
	game._save_combat_status()
	game._update_combat_hud()
