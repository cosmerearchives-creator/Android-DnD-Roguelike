extends RefCounted
## Subclass choices the player makes in the game (the origin characters whose
## subclass is fixed by their origin never see this). The pick is saved per
## character in the progression file.
const FANTASY=preload("res://creator_ui/creator_fantasy_theme.gd")
const PROGRESSION=preload("res://progression_rules.gd")
## class -> {level the choice opens, title, choices [[name, text]]}
const WIZARD=preload("res://wizard_school.gd")
const OATH=preload("res://paladin_oath.gd")
const ARTIFICER=preload("res://artificer_features.gd")
const FIGHTER=preload("res://fighter_features.gd")
const ROGUE_OPTIONS:=[
	["Assassin","Assassinate: advantage on a creature that has not noticed you, and any hit on it is a critical hit."],
	["Thief","Second-Story Work: a longer running jump (Dexterity modifier in feet). Fast Hands has nothing to speed up yet, because using items costs no action here."],
	["Arcane Trickster","Spellcasting with Intelligence: two mana, two Wizard cantrips and three 1st-level Wizard spells of your choice, at least two of them enchantment or illusion. Mage Hand Legerdemain is not built."]]
const OPTIONS:={
	"Rogue":{"level":3,"title":"Choose your Roguish Archetype","choices":ROGUE_OPTIONS,"skip_origins":["unknown_sea_elf_archer"]},
	"Fighter":{"level":3,"title":"Choose your Martial Archetype","choices":FIGHTER.ARCHETYPES},
	"Artificer":{"level":3,"title":"Choose your Artificer Specialist","choices":ARTIFICER.SPECIALISTS,"skip_origins":["unknown_sea_elf"]},
	"Paladin":{"level":3,"title":"Swear your Sacred Oath","choices":OATH.OATHS,"skip_origins":["unknown_aasimar"]},
	"Wizard":{"level":2,"title":"Choose your Arcane Tradition","choices":WIZARD.SCHOOLS},
	"Monk":{"level":3,"title":"Choose your Monastic Tradition","choices":[
		["Way of the Open Hand","Master of martial arts. Flurry of Blows hits can knock foes prone or push them away."],
		["Way of Shadow","Stealth and shadow. Spend 2 ki for Darkness, Darkvision, Pass without Trace or Silence, and learn the Minor Illusion cantrip."],
		["Way of the Four Elements","Bend the elements with ki. Learn one elemental discipline now."]]},
}
const DISCIPLINES:=[
	["Fangs of the Fire Snake","1 ki: your unarmed strikes this turn deal an extra 1d10 fire damage."],
	["Fist of Four Thunders","2 ki: a thunderous wave, 2d8 thunder damage in 15 ft (Constitution save for half), pushing foes 10 ft."],
	["Water Whip","2 ki: lash a foe within 30 ft for 3d10 bludgeoning (Dexterity save for half) and drag it to you, knocked prone."]]

static func stored(owner:String,key:String="subclass")->String:
	var cfg:=ConfigFile.new()
	cfg.load(PROGRESSION.SAVE)
	return str(cfg.get_value("choices_"+key,owner,""))

static func store(owner:String,key:String,value:String)->void:
	var cfg:=ConfigFile.new()
	cfg.load(PROGRESSION.SAVE)
	cfg.set_value("choices_"+key,owner,value)
	cfg.save(PROGRESSION.SAVE)

## Put a saved choice onto the character (called when the character loads).
static func apply(game:Node)->void:
	if not OPTIONS.has(game._hero_class):return
	var owner:String=game._combat_owner_key()
	var way:=stored(owner)
	if way!="":game.player_character["subclass"]=way
	var discipline:=stored(owner,"discipline")
	if discipline!="":game.player_character["discipline"]=discipline

static func needs_choice(game:Node)->bool:
	var rule:Dictionary=OPTIONS.get(game._hero_class,{})
	if rule.is_empty() or int(game.player_character.get("level",1))<int(rule.level):return false
	if str(game.player_character.get("origin_id","")) in rule.get("skip_origins",[]):return false
	if str(game.player_character.get("subclass",""))=="":return true
	return game.player_character.subclass=="Way of the Four Elements" and str(game.player_character.get("discipline",""))==""

static func offer_if_needed(game:Node,leveled:bool=false)->void:
	if game.get_node_or_null("SubclassChoice")!=null:return
	var lessons:=load("res://level_up.gd")
	if lessons.has_screen(game):
		# The six origins level up on the character screen; the small windows below are
		# only for characters from the older creator.
		if is_instance_valid(game.player) and not game.get_tree().paused and lessons.needed(game,leveled):lessons.open(game)
		return
	if not needs_choice(game):
		# With the subclass settled, pick the spells the new level opened.
		preload("res://spell_picker.gd").offer_if_needed(game)
		return
	if not is_instance_valid(game.player) or game.get_tree().paused:return
	var picking_discipline:bool=str(game.player_character.get("subclass",""))=="Way of the Four Elements"
	var layer:=CanvasLayer.new()
	layer.name="SubclassChoice"
	layer.layer=80
	layer.process_mode=Node.PROCESS_MODE_ALWAYS
	game.add_child(layer)
	var shade:=ColorRect.new()
	shade.color=Color(0.0,0.025,0.04,0.82)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	layer.add_child(shade)
	var center:=CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	layer.add_child(center)
	var card:=PanelContainer.new()
	card.custom_minimum_size=Vector2(620.0,0.0)
	center.add_child(card)
	var scroll:=ScrollContainer.new()
	scroll.custom_minimum_size=Vector2(600.0,mini(640,int(game.get_viewport().get_visible_rect().size.y)-120))
	scroll.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED
	card.add_child(scroll)
	var stack:=VBoxContainer.new()
	stack.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	stack.add_theme_constant_override("separation",12)
	scroll.add_child(stack)
	var heading:=Label.new()
	heading.text="Choose your elemental discipline" if picking_discipline else str(OPTIONS[game._hero_class].title)
	FANTASY.label(heading,25,"title")
	stack.add_child(heading)
	var rows:Array=DISCIPLINES if picking_discipline else OPTIONS[game._hero_class].choices
	for row in rows:
		var pick:=Button.new()
		pick.text=str(row[0])
		pick.custom_minimum_size.y=44
		FANTASY.button(pick,20,true)
		stack.add_child(pick)
		var about:=Label.new()
		about.text=str(row[1])
		about.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
		FANTASY.label(about,17)
		about.clip_text=false
		stack.add_child(about)
		pick.pressed.connect(choose.bind(game,str(row[0]),picking_discipline))
	game.get_tree().paused=true
	game._sync_pc_mouse_mode()

static func choose(game:Node,name:String,discipline:bool=false)->void:
	var owner:String=game._combat_owner_key()
	if discipline:
		store(owner,"discipline",name)
		game.player_character["discipline"]=name
	else:
		store(owner,"subclass",name)
		game.player_character["subclass"]=name
		PROGRESSION.register_features(game)
	var layer:=game.get_node_or_null("SubclassChoice")
	if layer!=null:
		game.remove_child(layer)
		layer.queue_free()
	load("res://level_up.gd").close(game)
	game.get_tree().paused=false
	game._sync_pc_mouse_mode()
	game._show_combat_notice("%s chosen" % name)
	game._save_combat_status()
	game._update_combat_hud()
	# The next choice (a Four Elements discipline) follows straight away.
	offer_if_needed(game)
