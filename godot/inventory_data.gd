extends RefCounted
## Godot inventory data derived from the original 2014 5e Equipment catalog.
## Currently persists the initial Fighter test loadout independently of the legacy Java save.
const SIGNATURE=preload("res://origin_signature_equipment.gd")
const STARTER := [{"id":"mindcrystal_staff","count":1}]
# The staff is the only starting weapon. All other catalog records are retained.
# Exactly twelve equippable positions in the approved inventory reference.
const SLOT_NAMES := ["Head","Body","Main Hand","Left Ring","Waist","Hands","Eyes","Cloak","Off Hand","Right Ring","Accessory","Feet"]
const SLOT_SIGNS := ["♜","♟","⚔","◇","▣","✋","◎","♧","⬟","◇","♧","♙"]

const ITEM_DATA = preload("res://item_catalog.gd")
const WEAPON_STATS = preload("res://weapon_stats.gd")
const QUEST_IDS := ["artifact_fragment","guild_letter","guild_id","employer_insignia","enemy_trophy"]
const RETIRED_FOCUSES := ["holy_symbol","arcane_focus","component_pouch"]
const STORAGE := "user://inventory_v1.json"
# Isolated preset equipment: no reads/writes to the player's actual inventory.
static var test_room_mode:bool=false
const ORIGIN_WEAPONS=preload("res://origin_weapons.gd")
static var active_character:String="unknown_gnome"
static var active_class:String="Wizard"
static var active_race:String="Gnome"
static var active_subrace:String="Forest Gnome"
static func set_active_character(id:String,character_class:String,race:String,subrace:String="")->void:
	active_character=id if not id.is_empty() else "unknown_gnome"
	active_class=character_class
	active_race=race
	active_subrace=subrace
# Shared only within the disposable combat room; never written to user://.
static var test_room_session_items:Array[Dictionary]=[]

static func reset_test_room_items()->void:
	test_room_session_items.clear()

var catalog: Dictionary = {}
var atlas: Texture2D
var items: Array[Dictionary] = []
var equipped_variants: Dictionary = {}
var equipped_enhancements: Dictionary = {}
var selected_variant := 0
var selected_enhancement := 0
var equipped: Dictionary = {}
var party_equipped:Dictionary={}
var party_variants:Dictionary={}
var party_enhancements:Dictionary={}
var strength := 10
var gold := 0
var selected_id := "ration"
static func _starter_party_equipment()->Dictionary:
	var result:Dictionary={"unknown_gnome":{"Main Hand":"mindcrystal_staff"}}
	for person in SIGNATURE.ASSIGNMENTS:result[person]=(SIGNATURE.ASSIGNMENTS[person] as Dictionary).duplicate(true)
	return result
func _grant_signature_starters()->void:
	for person in SIGNATURE.ASSIGNMENTS:
		for slot in SIGNATURE.ASSIGNMENTS[person]:
			var item:String=str(SIGNATURE.ASSIGNMENTS[person][slot])
			if count_of(item)==0:items.append({"id":item,"count":1,"variant":0,"enhancement":0})
	if count_of("crossbow_bolt")==0:items.append({"id":"crossbow_bolt","count":20,"variant":0,"enhancement":0})
	if count_of("arrow")==0:items.append({"id":"arrow","count":20,"variant":0,"enhancement":0})
## Ordinary weapons of the kinds the heroes can hold (see origin_weapons.gd).
const ORDINARY_WEAPONS:=["mace","greatsword","shortbow","longbow","quarterstaff","light_crossbow","heavy_crossbow","hand_crossbow"]
func _init() -> void:
	catalog=ITEM_DATA.ITEMS.duplicate(true)
	for id in catalog.keys():
		if (str(catalog[id].get("type",""))=="Weapon" and id!="mindcrystal_staff" and not SIGNATURE.PATHS.has(id) and id not in ORDINARY_WEAPONS) or id in ["sling_bullet"] or id in RETIRED_FOCUSES:
			catalog.erase(id)
	var imported: Resource=null
	if ResourceLoader.exists("res://inventory_icons.png"):
		imported=ResourceLoader.load("res://inventory_icons.png","Texture2D")
	if imported is Texture2D:
		atlas=imported as Texture2D
	else:
		# Allows direct local script testing before the editor imports textures.
		var img:=Image.load_from_file("res://inventory_icons.png")
		if img!=null:atlas=ImageTexture.create_from_image(img)
	if test_room_mode:
		if test_room_session_items.is_empty():
			test_room_session_items=[{"id":"mace","count":1,"variant":0,"enhancement":0},{"id":"leather_armor","count":1,"variant":0,"enhancement":0}]
		for entry in test_room_session_items:items.append(entry.duplicate(true))
		equipped={"Main Hand":"mace","Body":"leather_armor"}
		strength=10
		return
	if not _load_saved():
		for entry in STARTER:items.append(entry.duplicate(true))
		_grant_signature_starters()
		party_equipped=_starter_party_equipment()
		party_variants={}
		party_enhancements={}
		equipped=party_equipped.get(active_character,{}).duplicate(true)
		_save()
# Apply a just-created character's chosen gear exactly once. Do not touch
# inventories from existing saves; the old test chest remains separate.
func initialize_character(starting:Dictionary,owner:String,character_class:String,background:String,strength_score:int)->bool:
	if owner.is_empty() or (starting.is_empty() and not (character_class=="Monk" or active_character=="unknown_shifter" or (character_class=="Wizard" and background=="Hermit"))):return false
	var marker:=ConfigFile.new()
	var marker_path:="user://character_inventory_origin.cfg"
	var marked:bool=marker.load(marker_path)==OK
	# The party shares one inventory, so it is filled once per game: another character
	# entering play must never empty it. New Game removes the marker.
	if marked:return false
	# Only an explicitly newly created generation may reset the current
	# single-character inventory. Existing legacy saves have no generation.
	var hero:=ConfigFile.new()
	if hero.load("user://hero.cfg")!=OK or str(hero.get_value("hero","generation",""))!=owner:return false
	if str(hero.get_value("hero","class",""))!=character_class:return false
	for item_id in starting:
		if not catalog.has(str(item_id)) and ITEM_DATA.ITEMS.has(str(item_id)):continue
		if not catalog.has(str(item_id)):return false
		if int(starting[item_id])<1:return false
	# Starting equipment is converted into the shared Essence Bank, not added
	# to the equipment inventory. The unique Mindcrystal Staff is retained.
	items.clear()
	items.append({"id":"mindcrystal_staff","count":1,"variant":0,"enhancement":0})
	_grant_signature_starters()
	party_equipped=_starter_party_equipment()
	party_variants={}
	party_enhancements={}
	equipped=party_equipped.get(active_character,{}).duplicate(true)
	equipped_variants.clear()
	equipped_enhancements.clear()
	strength=clampi(strength_score,1,30)
	gold=0 # Essence is managed centrally; no per-character currency.
	_save()
	marker.set_value("origin","owner",owner)
	marker.set_value("origin","class",character_class)
	marker.save(marker_path)
	return true

func _load_saved() -> bool:
	if not FileAccess.file_exists(STORAGE): return false
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(STORAGE))
	if not parsed is Dictionary: return false
	if not parsed.get("items",null) is Array: return false
	for stack in parsed.items:
		if stack is Dictionary and catalog.has(str(stack.get("id",""))):
			items.append({"id":str(stack.id),"count":maxi(1,int(stack.get("count",1))),"variant":maxi(0,int(stack.get("variant",0))),"enhancement":clampi(int(stack.get("enhancement",0)),0,3)})
	# Version 2 moves all six heroes to one persistent shared inventory.
	# One item copy cannot be equipped by two heroes simultaneously.
	if int(parsed.get("party_schema",0))<2:
		items=[{"id":"mindcrystal_staff","count":1,"variant":0,"enhancement":0}]
		_grant_signature_starters()
		party_equipped=_starter_party_equipment()
		party_variants={}
		party_enhancements={}
	else:
		party_equipped=parsed.get("party_equipped",{})
		party_variants=parsed.get("party_variants",{})
		party_enhancements=parsed.get("party_enhancements",{})
		if not party_equipped is Dictionary:party_equipped={}
		if not party_variants is Dictionary:party_variants={}
		if not party_enhancements is Dictionary:party_enhancements={}
	equipped=(party_equipped.get(active_character,{}) as Dictionary).duplicate(true)
	equipped_variants=(party_variants.get(active_character,{}) as Dictionary).duplicate(true)
	equipped_enhancements=(party_enhancements.get(active_character,{}) as Dictionary).duplicate(true)
	for key in equipped.keys():
		if not catalog.has(str(equipped[key])):equipped.erase(key)
		# A weapon this character's model cannot hold goes back in the bag.
		elif key in ["Main Hand","Off Hand"] and str(catalog[str(equipped[key])].get("type",""))=="Weapon" and not ORIGIN_WEAPONS.allows(active_character,str(equipped[key])):equipped.erase(key)
	# Removed slot keys are migrated once; never delete inventory items.
	# Earlier saves may have two weapon loadouts; keep the secondary item owned.
	if equipped.has("Neck") and not equipped.has("Accessory"):
		equipped["Accessory"]=equipped["Neck"]
		if equipped_variants.has("Neck"):equipped_variants["Accessory"]=equipped_variants["Neck"]
		if equipped_enhancements.has("Neck"):equipped_enhancements["Accessory"]=equipped_enhancements["Neck"]
	if equipped.has("Wrists") and not equipped.has("Hands"):
		equipped["Hands"]=equipped["Wrists"]
		if equipped_variants.has("Wrists"):equipped_variants["Hands"]=equipped_variants["Wrists"]
		if equipped_enhancements.has("Wrists"):equipped_enhancements["Hands"]=equipped_enhancements["Wrists"]
	for legacy in ["Ranged","Ears","Legs","Secondary","Neck","Wrists"]:
		equipped.erase(legacy)
		equipped_variants.erase(legacy)
		equipped_enhancements.erase(legacy)
	for key in equipped.keys():
		if str(key) not in SLOT_NAMES:
			equipped.erase(key)
			equipped_variants.erase(key)
			equipped_enhancements.erase(key)
	strength=clampi(int(parsed.get("strength",10)),1,30)
	gold=0
	var revision:=int(parsed.get("starter_revision",1))
	if revision<2 and int(parsed.get("party_schema",0))>=2 and count_of("leather_armor")==0:
		items.append({"id":"leather_armor","count":1})
	if revision<3 and int(parsed.get("party_schema",0))>=2:
		# Existing characters could own these weapons before ammunition existed.
		var ammo_types:Array[String]=[]
		for item in items:
			var ammo:=WEAPON_STATS.ammunition_for(str(item.id))
			if ammo!="" and ammo not in ammo_types:ammo_types.append(ammo)
		for ammo in ammo_types:
			if count_of(ammo)==0:items.append({"id":ammo,"count":20,"variant":0,"enhancement":0})
	if int(parsed.get("signature_equipment_revision",0))<1:
		_grant_signature_starters()
		for character in SIGNATURE.ASSIGNMENTS:
			if not party_equipped.has(character):party_equipped[character]=(SIGNATURE.ASSIGNMENTS[character] as Dictionary).duplicate(true)
	if int(parsed.get("signature_equipment_revision",0))<1:
		equipped=(party_equipped.get(active_character,{}) as Dictionary).duplicate(true)
	if revision < 5 or int(parsed.get("party_schema",0))<2 or int(parsed.get("signature_equipment_revision",0))<1:
		_save()
	return true
func _save() -> void:
	if test_room_mode:
		# Practice loot survives reopening the inventory in this session only.
		# Real character inventory files are never touched by test mode.
		test_room_session_items.clear()
		for entry in items:test_room_session_items.append(entry.duplicate(true))
		return
	party_equipped[active_character]=equipped.duplicate(true)
	party_variants[active_character]=equipped_variants.duplicate(true)
	party_enhancements[active_character]=equipped_enhancements.duplicate(true)
	var f := FileAccess.open(STORAGE,FileAccess.WRITE)
	if f!=null:
		f.store_string(JSON.stringify({"party_schema":2,"starter_revision":5,"signature_equipment_revision":1,"items":items,
			"party_equipped":party_equipped,"party_variants":party_variants,
			"party_enhancements":party_enhancements,"equipped":equipped,
			"equipped_variants":equipped_variants,"equipped_enhancements":equipped_enhancements,
			"strength":strength,"gold":0}))
		f.close()
func add_item(id:String,variant:int=0,enhancement:int=0) -> bool:
	if not catalog.has(id):return false
	var selected:=maxi(0,variant)
	var magic:=clampi(enhancement,0,3) if str(detail(id).get("type","")) in ["Weapon","Shield"] else 0
	for stack in items:
		if str(stack.id)==id and int(stack.get("variant",0))==selected and int(stack.get("enhancement",0))==magic:
			stack.count=int(stack.count)+1
			_save()
			return true
	items.append({"id":id,"count":1,"variant":selected,"enhancement":magic})
	_save()
	return true

func remove_item(id:String,count:int=1)->bool:
	if count<1 or count_of(id)<count:return false
	var remaining:int=count
	for index in range(items.size()-1,-1,-1):
		if str(items[index].get("id",""))!=id:continue
		var take:int=mini(remaining,int(items[index].get("count",0)))
		items[index]["count"]=int(items[index]["count"])-take
		remaining-=take
		if int(items[index]["count"])<=0:items.remove_at(index)
		if remaining==0:break
	_save()
	return true

func equipped_variant(slot:String) -> int:
	return maxi(0,int(equipped_variants.get(slot,0)))

func equipped_enhancement(slot:String) -> int:
	return clampi(int(equipped_enhancements.get(slot,0)),0,3)

func selected_stack()->Dictionary:
	for stack in items:
		if str(stack.id)==selected_id and int(stack.get("variant",0))==selected_variant and int(stack.get("enhancement",0))==selected_enhancement:
			return stack
	return {}

func count_of(id: String) -> int:
	var total := 0
	for stack in items:
		if str(stack.id)==id: total+=int(stack.count)
	return total
func capacity() -> float: return float(strength)*15.0
func weight() -> float:
	var total:=0.0
	for stack in items:
		var item: Dictionary=catalog.get(str(stack.id),{})
		total+=float(item.get("weight",0))*int(stack.count)
	if count_of("waterskin")>0: total+=4.18
	return total
func detail(id:String) -> Dictionary:
	return catalog.get(id,{})
func category(id:String) -> String:
	if QUEST_IDS.has(id):return "Quest"
	var item: Dictionary=detail(id)
	var kind:=str(item.get("type",""))
	if kind=="Material":return "Materials"
	if kind in ["Weapon","Armor","Shield"]:return "Equipment"
	return "Items"
func stacks(tab:String) -> Array[Dictionary]:
	var result: Array[Dictionary]=[]
	for stack in items:
		if category(str(stack.id))==tab:result.append(stack)
	return result
static func equipment_icon(id:String)->Texture2D:
	if id=="mindcrystal_staff":return preload("res://action_icon_registry.gd").texture_for("Mindcrystal Staff")
	if id in ["leather_armor","scale_mail","chain_mail","shield","robe_of_wisdom"]:
		return load("res://assets/action_icons/"+id+".svg") as Texture2D
	var item:Dictionary=ITEM_DATA.ITEMS.get(id,{})
	if str(item.get("type",""))!="Armor":return null
	return _atlas_icon(preload("res://inventory_icons.png"),int(item.get("icon",-1)))

func equipment_stats(id:String,enhancement:int=0)->String:
	if id=="shield":return "+%d AC when wielded" % (2+enhancement)
	if id=="robe_of_wisdom":return "+2 Wisdom while worn"
	if id=="sunforged_aegis":return "+%d AC when wielded" % (2+enhancement)
	if str(detail(id).get("type",""))=="Weapon":return WEAPON_STATS.details_text(id,enhancement)
	var armor:=preload("res://armor_rules.gd").data(id)
	if not armor.is_empty():
		var category:=str(armor["class"])
		var formula:="AC %d" % (int(armor["ac"])+enhancement)
		if category=="light":formula+=" + DEX"
		if category=="medium":formula+=" + DEX (max +%d)" % int(armor["dex_cap"])
		var lines:=PackedStringArray([formula+" • "+category.capitalize()+" armor"])
		if armor.has("strength_min"):lines.append("STR %d for full speed" % int(armor["strength_min"]))
		if armor.get("stealth_disadvantage",false):lines.append("Disadvantage on Stealth")
		return "\n".join(lines)
	return ""

func icon(id:String) -> Texture2D:
	var gear_icon:=equipment_icon(id)
	if gear_icon!=null:return gear_icon
	return _atlas_icon(atlas,int(detail(id).get("icon",-1)))

static func _atlas_icon(atlas_texture:Texture2D,slot:int) -> Texture2D:
	if atlas_texture==null or slot<0:return null
	var region:=AtlasTexture.new()
	region.atlas=atlas_texture
	region.region=Rect2(float(slot%10)*128,float(floori(float(slot)/10.0))*128.0,128,128)
	return region
func compatible(id:String,slot:String) -> bool:
	if slot not in SLOT_NAMES:return false
	var kind:=str(detail(id).get("type",""))
	if id=="":return true
	if count_of(id)<1:return false
	match slot:
		"Body":return kind=="Armor" and (id=="robe_of_wisdom" or preload("res://armor_rules.gd").proficient(id,false,active_class,[], "Light Domain" if active_character=="unknown_tiefling" else ""))
		"Main Hand":return kind=="Weapon" and ORIGIN_WEAPONS.allows(active_character,id) and WEAPON_STATS.is_proficient(id,active_class,active_race,active_subrace)
		"Off Hand":
			return preload("res://armor_rules.gd").proficient("",true,active_class) if kind=="Shield" else ORIGIN_WEAPONS.allows(active_character,id) and WEAPON_STATS.is_proficient(id,active_class,active_race,active_subrace) if kind=="Weapon" else false
		"Head","Eyes","Cloak","Hands","Waist","Feet","Left Ring","Right Ring":return false
		"Accessory":return id=="pouch"
	return false
func set_slot(slot:String,id:String,variant:int=-1,enhancement:int=-1) -> bool:
	if not compatible(id,slot):return false
	var wanted:int=variant if variant>=0 else selected_variant if selected_id==id else 0
	var magic:int=enhancement if enhancement>=0 else selected_enhancement if selected_id==id else 0
	magic=clampi(magic,0,3)
	var found:bool=false
	if id!="":
		for stack in items:
			if str(stack.id)==id and int(stack.get("variant",0))==wanted and int(stack.get("enhancement",0))==magic:
				found=true
				break
		if not found:
			for stack in items:
				if str(stack.id)==id:
					wanted=int(stack.get("variant",0))
					magic=int(stack.get("enhancement",0))
					found=true
					break
		if not found:return false
		# Reserve exactly one copy for each wearer. If every copy of the
		# same item/variant/enhancement is already assigned, transfer one
		# from its previous wearer rather than duplicating equipment.
		var total:int=0
		for stack in items:
			if str(stack.get("id",""))==id and int(stack.get("variant",0))==wanted and int(stack.get("enhancement",0))==magic:
				total+=int(stack.get("count",0))
		var owners:Array=[]
		for person in party_equipped:
			var assigned:Dictionary=party_equipped.get(person,{})
			var variants:Dictionary=party_variants.get(person,{})
			var enhancements:Dictionary=party_enhancements.get(person,{})
			for position in assigned:
				if str(assigned[position])==id and int(variants.get(position,0))==wanted and int(enhancements.get(position,0))==magic:
					if str(person)!=active_character or str(position)!=slot:owners.append([person,position])
		if total<=owners.size() and not owners.is_empty():
			var taken:Array=owners[0]
			var old_owner:String=str(taken[0])
			var old_slot:String=str(taken[1])
			(party_equipped[old_owner] as Dictionary).erase(old_slot)
			if party_variants.has(old_owner):(party_variants[old_owner] as Dictionary).erase(old_slot)
			if party_enhancements.has(old_owner):(party_enhancements[old_owner] as Dictionary).erase(old_slot)
		# Existing inventory behavior: one item family occupies one hand slot.
		# Keep distinct stack variants/enhancements within that family in inventory.
		if slot!="Body":
			for key in equipped.keys():
				if str(key)!=slot and str(equipped[key])==id:
					equipped.erase(key)
					equipped_variants.erase(key)
					equipped_enhancements.erase(key)
		equipped[slot]=id
		equipped_variants[slot]=wanted
		equipped_enhancements[slot]=magic
	else:
		equipped.erase(slot)
		equipped_variants.erase(slot)
		equipped_enhancements.erase(slot)
	_save()
	return true
func equipped_id(slot:String) -> String:return str(equipped.get(slot,""))
func select(id:String,variant:int=0,enhancement:int=0) -> void:
	selected_id=id
	selected_variant=variant
	selected_enhancement=clampi(enhancement,0,3)

func wearers(id:String,variant:int=0,enhancement:int=0)->Array[String]:
	var people:Array[String]=[]
	for person in party_equipped:
		var equipment:Dictionary=party_equipped.get(person,{})
		var variants:Dictionary=party_variants.get(person,{})
		var enchantments:Dictionary=party_enhancements.get(person,{})
		for slot in equipment:
			if str(equipment[slot])==id and int(variants.get(slot,0))==variant and int(enchantments.get(slot,0))==enhancement:
				if str(person) not in people:people.append(str(person))
	return people

func eligible(id:String)->bool:
	var kind:String=str(detail(id).get("type",""))
	if kind=="Weapon":return compatible(id,"Main Hand")
	if kind=="Armor":return compatible(id,"Body")
	if kind=="Shield":return compatible(id,"Off Hand")
	return true
