extends RefCounted
## User-owned 0-9 quick bindings and per-ability casting preferences.
## One owner per character; separate isolated test-room profile.
const FILE_PATH="user://combat_action_preferences.cfg"
const TYPES=["Instant","Hold","Tactical"]
var owner:String=""
var bindings:Dictionary={}
var casting:Dictionary={}
var damage:Dictionary={}
var active:String=""
var secondary:String=""

func _init(owner_key:String="")->void:
	owner=owner_key
	if owner.is_empty():return
	var cfg:=ConfigFile.new()
	if cfg.load(FILE_PATH)!=OK:return
	var section:String="owner_"+owner.sha256_text().substr(0,16)
	var stored:Variant=cfg.get_value(section,"bindings",{})
	if stored is Dictionary:
		for key in stored:
			if str(key) in ["0","1","2","3","4","5","6","7","8","9"]:
				bindings[str(key)]=str(stored[key])
	stored=cfg.get_value(section,"casting",{})
	if stored is Dictionary:
		for key in stored:
			if str(stored[key]) in TYPES:casting[str(key)]=str(stored[key])
	active=str(cfg.get_value(section,"active",""))
	secondary=str(cfg.get_value(section,"secondary",""))

func _save()->void:
	if owner.is_empty():return
	var cfg:=ConfigFile.new()
	cfg.load(FILE_PATH)
	var section:String="owner_"+owner.sha256_text().substr(0,16)
	cfg.set_value(section,"bindings",bindings)
	cfg.set_value(section,"casting",casting)
	cfg.set_value(section,"active",active)
	cfg.set_value(section,"secondary",secondary)
	cfg.save(FILE_PATH)

func assign(digit:int,id:String)->void:
	if digit<0 or digit>9 or id.is_empty():return
	# A single action cannot claim multiple keys, nor a key multiple actions.
	for key in bindings.keys():
		if str(bindings[key])==id:bindings.erase(key)
	bindings[str(digit)]=id
	_save()

func key_for(id:String)->String:
	for key in bindings:
		if str(bindings[key])==id:return str(key)
	return ""

func action_for(digit:int)->String:
	return str(bindings.get(str(digit),""))

func mode_for(id:String)->String:
	return str(casting.get(id,"Instant"))

func set_mode(id:String,mode:String)->void:
	if id.is_empty() or mode not in TYPES:return
	casting[id]=mode
	_save()

func select_secondary(id:String)->void:
	if id==secondary:return
	secondary=id
	_save()

func select(id:String)->void:
	if id==active:return
	active=id
	_save()

## Chosen element for spells that let the caster pick one (Chromatic Orb).
## Stored on its own so older copies of these preferences never overwrite it.
func damage_for(id:String,fallback:String="fire")->String:
	var cfg:=ConfigFile.new()
	if not owner.is_empty() and cfg.load(FILE_PATH)==OK:
		return str(cfg.get_value("owner_"+owner.sha256_text().substr(0,16),"damage_"+id,fallback))
	return str(damage.get(id,fallback))

func set_damage(id:String,kind:String)->void:
	if id.is_empty() or kind.is_empty():return
	damage[id]=kind
	if owner.is_empty():return
	var cfg:=ConfigFile.new()
	cfg.load(FILE_PATH)
	cfg.set_value("owner_"+owner.sha256_text().substr(0,16),"damage_"+id,kind)
	cfg.save(FILE_PATH)

static func digit_for(event:InputEventKey)->int:
	var key:int=event.keycode if event.keycode!=0 else event.physical_keycode
	if key>=KEY_0 and key<=KEY_9:return key-KEY_0
	if key>=KEY_KP_0 and key<=KEY_KP_9:return key-KEY_KP_0
	return -1
