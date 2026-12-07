extends RefCounted
## Godot inventory data derived from the original 2014 5e Equipment catalog.
## Currently persists the initial Fighter test loadout independently of the legacy Java save.
const STARTER := [
	{"id":"leather_armor","count":1},{"id":"chain_mail","count":1},{"id":"shield","count":1},
	{"id":"backpack","count":1},{"id":"bedroll","count":1},
	{"id":"mess_kit","count":1},{"id":"tinderbox","count":1},{"id":"torch","count":10},
	{"id":"ration","count":10},{"id":"waterskin","count":1},{"id":"rope_hemp","count":1}
]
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
var strength := 10
var gold := 10
var selected_id := "ration"
func _init() -> void:
	catalog=ITEM_DATA.ITEMS.duplicate(true)
	for id in catalog.keys():
		if (str(catalog[id].get("type",""))=="Weapon" and id!="mindcrystal_staff") or id in ["arrow","crossbow_bolt","sling_bullet"] or id in RETIRED_FOCUSES:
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
		for entry in STARTER:
			items.append(entry.duplicate(true))
		equipped={"Body":"chain_mail","Off Hand":"shield"}
		_save()
# Apply a just-created character's chosen gear exactly once. Do not touch
# inventories from existing saves; the old test chest remains separate.
func initialize_character(starting:Dictionary,owner:String,character_class:String,background:String,strength_score:int)->bool:
	if owner.is_empty() or (starting.is_empty() and not (character_class=="Monk" or (character_class=="Wizard" and background=="Hermit"))):return false
	var marker:=ConfigFile.new()
	var marker_path:="user://character_inventory_origin.cfg"
	var marked:bool=marker.load(marker_path)==OK
	if marked and str(marker.get_value("origin","owner",""))==owner:return false
	# Only an explicitly newly created generation may reset the current
	# single-character inventory. Existing legacy saves have no generation.
	var hero:=ConfigFile.new()
	if hero.load("user://hero.cfg")!=OK or str(hero.get_value("hero","generation",""))!=owner:return false
	if str(hero.get_value("hero","class",""))!=character_class:return false
	for item_id in starting:
		if not catalog.has(str(item_id)) and ITEM_DATA.ITEMS.has(str(item_id)):continue
		if not catalog.has(str(item_id)):return false
		if int(starting[item_id])<1:return false
	items.clear()
	equipped.clear()
	equipped_variants.clear()
	equipped_enhancements.clear()
	for item_id in starting:
		if not catalog.has(str(item_id)):continue
		items.append({"id":str(item_id),"count":int(starting[item_id]),"variant":0,"enhancement":0})
	var armor_candidates:Array=["chain_mail","scale_mail","leather_armor","ring_mail","hide_armor"]
	for id in armor_candidates:
		if count_of(id)>0:
			equipped["Body"]=id
			break
	var hand_candidates:Array=["mindcrystal_staff","longsword","greatsword","warhammer","mace","quarterstaff","dagger","rapier","shortbow","light_crossbow"]
	match str(hero.get_value("hero","origin_id","")):
		"unknown_sea_elf_archer":hand_candidates.push_front("shortbow")
		"unknown_sea_elf":hand_candidates.push_front("light_crossbow")
	for id in hand_candidates:
		if count_of(id)>0:
			equipped["Main Hand"]=id
			break
	if count_of("shield")>0 and count_of("greatsword")==0:equipped["Off Hand"]="shield"
	strength=clampi(strength_score,1,30)
	gold=int(preload("res://character_profile.gd").BACKGROUNDS.get(background,{}).get("gold",10))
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
	equipped=parsed.get("equipped",{})
	if not equipped is Dictionary:equipped={}
	for slot in equipped.keys():
		if not catalog.has(str(equipped[slot])):equipped.erase(slot)
	equipped_variants=parsed.get("equipped_variants",{})
	if not equipped_variants is Dictionary:equipped_variants={}
	equipped_enhancements=parsed.get("equipped_enhancements",{})
	if not equipped_enhancements is Dictionary:equipped_enhancements={}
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
	gold=maxi(0,int(parsed.get("gold",10)))
	var revision:=int(parsed.get("starter_revision",1))
	if revision<2 and count_of("leather_armor")==0:
		items.append({"id":"leather_armor","count":1})
	if revision<3:
		# Existing characters could own these weapons before ammunition existed.
		var ammo_types:Array[String]=[]
		for item in items:
			var ammo:=WEAPON_STATS.ammunition_for(str(item.id))
			if ammo!="" and ammo not in ammo_types:ammo_types.append(ammo)
		for ammo in ammo_types:
			if count_of(ammo)==0:items.append({"id":ammo,"count":20,"variant":0,"enhancement":0})
	if revision < 5:
		_save()
	return true
func _save() -> void:
	if test_room_mode:
		# Practice loot survives reopening the inventory in this session only.
		# Real character inventory files are never touched by test mode.
		test_room_session_items.clear()
		for entry in items:test_room_session_items.append(entry.duplicate(true))
		return
	var f := FileAccess.open(STORAGE,FileAccess.WRITE)
	if f!=null: f.store_string(JSON.stringify({"starter_revision":5,"items":items,"equipped":equipped,"equipped_variants":equipped_variants,"equipped_enhancements":equipped_enhancements,"strength":strength,"gold":gold}))
func add_item(id:String,variant:int=0,enhancement:int=0) -> bool:
	if not catalog.has(id):return false
	var selected:=maxi(0,variant)
	var magic:=clampi(enhancement,0,3) if str(detail(id).get("type",""))=="Weapon" else 0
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
		"Body":return kind=="Armor"
		"Main Hand":return kind=="Weapon"
		"Off Hand":return kind=="Shield" or kind=="Weapon"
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
