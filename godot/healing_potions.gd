extends RefCounted
## The four 2014 Potions of Healing: what a chest holds, and drinking one (an action).
## Each potion's dice are in item_catalog.gd under "heal": [dice, sides, bonus].
const ITEMS:=preload("res://item_catalog.gd")
const PREFIX:="Drink "
## [id, weight in a hundred]
const CHEST_ODDS:=[["potion_healing",70],["potion_greater_healing",22],["potion_superior_healing",7],["potion_supreme_healing",1]]
const CHEST_MIN:=2
const CHEST_MAX:=4
## Everything that can be swallowed for hit points.
const USABLE:=["potion_healing","potion_greater_healing","potion_superior_healing","potion_supreme_healing","healing_berry"]

static func verb(id:String)->String:
	return "Eat " if id=="healing_berry" else PREFIX

static func is_action(action:String)->bool:
	return id_for_action(action)!=""

static func is_potion(id:String)->bool:
	return ITEMS.ITEMS.get(id,{}).has("heal")

## {id: how many}
static func roll_chest(rng:RandomNumberGenerator)->Dictionary:
	var found:={}
	for i in rng.randi_range(CHEST_MIN,CHEST_MAX):
		var pick:=rng.randi_range(1,100)
		for row in CHEST_ODDS:
			pick-=int(row[1])
			if pick<=0:
				found[row[0]]=int(found.get(row[0],0))+1
				break
	return found

static func dice_text(id:String)->String:
	var heal:Array=ITEMS.ITEMS[id].heal
	return "%dd%d+%d" % [heal[0],heal[1],heal[2]]

static func can_drink(game:Node,id:String)->bool:
	return is_potion(id) and game.player_hp>0 and game.player_hp<game._effective_player_max_hp() \
		and game.ACTIONS.available(game.player_actions,game.player_conditions) and game.INVENTORY.new().count_of(id)>0

static func drink(game:Node,id:String)->bool:
	if not can_drink(game,id) or not game.INVENTORY.new().remove_item(id):return false
	var heal:Array=ITEMS.ITEMS[id].heal
	var total:=int(heal[2])
	for i in int(heal[0]):total+=game.rng.randi_range(1,int(heal[1]))
	var gained:int=mini(total,game._effective_player_max_hp()-game.player_hp)
	game.player_hp+=gained
	game._spend_primary_action()
	game._show_combat_notice("%s restored %d HP" % [ITEMS.ITEMS[id].name,gained])
	game._save_combat_status()
	game._update_combat_hud()
	return true

## Names for the abilities list, one for each kind of potion the party carries.
static func actions(game:Node)->Array[String]:
	var bag=game.INVENTORY.new()
	var out:Array[String]=[]
	for id in USABLE:
		if bag.count_of(id)>0:out.append(verb(id)+str(ITEMS.ITEMS[id].name))
	return out

static func id_for_action(action:String)->String:
	for id in USABLE:
		if action==verb(id)+str(ITEMS.ITEMS[id].name):return id
	return ""
