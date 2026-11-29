extends RefCounted
## Non-destructive, authorable local grip points. The hand point follows
## BoneAttachment3D; the weapon point follows the original normalized GLB.
## Nothing is baked into the user-supplied meshes, bones or animations.
const PATH="user://weapon_grip_anchors.cfg"
static func _key(item:String,variant:int)->String:
	return item+"|"+str(variant)
static func load_hand(gender:String,hand:String)->Vector3:
	var config:=ConfigFile.new()
	if config.load(PATH)!=OK:return Vector3.ZERO
	var value:Variant=config.get_value("hand",gender+"|"+hand,Vector3.ZERO)
	return value if value is Vector3 else Vector3.ZERO
static func load_weapon(item:String,variant:int)->Vector3:
	var config:=ConfigFile.new()
	if config.load(PATH)!=OK:return Vector3.ZERO
	var value:Variant=config.get_value("weapon",_key(item,variant),Vector3.ZERO)
	return value if value is Vector3 else Vector3.ZERO
static func save_hand(gender:String,hand:String,value:Vector3)->bool:
	if not value.is_finite() or value.length()>2.0:return false
	var config:=ConfigFile.new()
	config.load(PATH)
	config.set_value("hand",gender+"|"+hand,value)
	return config.save(PATH)==OK
static func save_weapon(item:String,variant:int,value:Vector3)->bool:
	if item.is_empty() or not value.is_finite() or value.length()>5.0:return false
	var config:=ConfigFile.new()
	config.load(PATH)
	config.set_value("weapon",_key(item,variant),value)
	return config.save(PATH)==OK
