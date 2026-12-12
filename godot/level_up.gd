extends RefCounted
## Leveling up opens the character screen for the character who leveled, over the paused game.
## It shows what the level gives, then asks for anything that has to be chosen.
const PROGRESSION=preload("res://progression_rules.gd")
const LOADOUT=preload("res://spell_loadout.gd")
const SUBCLASS=preload("res://subclass_choice.gd")
const ORIGINS=preload("res://origin_weapons.gd")
const NODE_NAME:="LevelUp"
const SCREEN:="res://origin_character_select.tscn"
const GAINS:={
	"Cleric":{2:["Channel Divinity once per rest: Turn Undead, and Radiance of the Dawn for the Light Domain","3 mana"],3:["2nd-level spells","4 mana"]},
	"Paladin":{2:["Spellcasting with 2 mana","Divine Smite: 2d8 extra radiant damage on a hit"],3:["Your sacred oath, with its Channel Divinity and oath spells","3 mana"]},
	"Rogue":{2:["Cunning Action: Dash, Disengage or Hide as a bonus action"],3:["Your roguish archetype","Sneak Attack grows to 2d6"]},
	"Wizard":{2:["Your arcane tradition","Two more spells for your spellbook","3 mana"],3:["2nd-level spells","Two more spells for your spellbook","4 mana"]},
	"Monk":{2:["Ki: 2 points, for Flurry of Blows, Patient Defense and Step of the Wind","Unarmored Movement: 10 feet faster"],3:["Your monastic tradition","Deflect Missiles","3 ki"]},
	"Fighter":{2:["Action Surge: one extra action, once per rest"],3:["Your martial archetype"]},
	"Artificer":{2:["Infusions: up to two at once"],3:["Your artificer specialist","3 mana"]}}

## The highest level this character has already been through the level-up screen for.
static func seen(owner:String)->int:
	var cfg:=ConfigFile.new()
	cfg.load(PROGRESSION.SAVE)
	return int(cfg.get_value("level_seen",owner,1))

static func _tracked(owner:String)->bool:
	var cfg:=ConfigFile.new()
	cfg.load(PROGRESSION.SAVE)
	return cfg.has_section_key("level_seen",owner)

static func mark_seen(owner:String,level:int)->void:
	var cfg:=ConfigFile.new()
	cfg.load(PROGRESSION.SAVE)
	cfg.set_value("level_seen",owner,maxi(level,int(cfg.get_value("level_seen",owner,1))))
	cfg.save(PROGRESSION.SAVE)

## Starting over at level 1: every choice is undone, the experience stays.
static func forget_choices(owner:String)->void:
	var cfg:=ConfigFile.new()
	cfg.load(PROGRESSION.SAVE)
	for section in ["choices_subclass","choices_discipline",LOADOUT.SECTION]:
		if cfg.has_section_key(section,owner):cfg.erase_section_key(section,owner)
	cfg.set_value("level_seen",owner,1)
	cfg.save(PROGRESSION.SAVE)

static func has_screen(game:Node)->bool:
	return ORIGINS.CLASSES.has(str(game.player_character.get("origin_id","")))

## `leveled`: a level was gained this moment. Otherwise (entering the hub or a mission) the
## screen only opens for a choice that is still open, or for levels regained after starting over.
static func needed(game:Node,leveled:bool=false)->bool:
	if game.combat_arena_mode or game.testing_branch_room:return false
	var owner:String=game._combat_owner_key()
	if (leveled or _tracked(owner)) and int(game.player_character.get("level",1))>seen(owner):return true
	return SUBCLASS.needs_choice(game) or LOADOUT.needs_choice(game)

static func is_open(game:Node)->bool:
	return game.get_node_or_null(NODE_NAME)!=null

static func open(game:Node)->Control:
	if is_open(game):return null
	var layer:=CanvasLayer.new()
	layer.name=NODE_NAME
	layer.layer=80
	layer.process_mode=Node.PROCESS_MODE_ALWAYS
	layer.add_to_group("modal_ui")
	var screen:Control=(load(SCREEN) as PackedScene).instantiate()
	screen.request={"id":str(game.player_character.origin_id),"mode":"levelup"}
	screen.game=game
	layer.add_child(screen)
	game.add_child(layer)
	game.stick=Vector2.ZERO
	game.get_tree().paused=true
	game._sync_pc_mouse_mode()
	return screen

static func close(game:Node)->void:
	var layer:=game.get_node_or_null(NODE_NAME)
	if layer==null:return
	layer.remove_from_group("modal_ui")
	game.remove_child(layer)
	layer.queue_free()

## Puts the choices into play and returns to the game.
static func finish(game:Node,way:String,discipline:String,picks:Dictionary)->void:
	var owner:String=game._combat_owner_key()
	if way!="":
		SUBCLASS.store(owner,"subclass",way)
		game.player_character["subclass"]=way
	if discipline!="":
		SUBCLASS.store(owner,"discipline",discipline)
		game.player_character["discipline"]=discipline
	PROGRESSION.register_features(game)
	if not picks.is_empty():LOADOUT.store(game,picks)
	mark_seen(owner,int(game.player_character.get("level",1)))
	close(game)
	game.get_tree().paused=false
	game._sync_pc_mouse_mode()
	game._save_combat_status()
	game._update_combat_hud()
