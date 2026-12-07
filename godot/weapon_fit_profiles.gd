extends RefCounted
## Authored fitting transforms per supplied weapon variant, hand, and animation.
## Runtime overrides stay in user://; export JSON may be reviewed/committed
## as release defaults without altering any original GLB, skeleton or clip.
const LOCAL_FILE="user://weapon_fits.cfg"
const DEFAULT_FILE="res://weapon_fit_defaults.json"
const HANDS=["Main Hand","Off Hand","Two Handed"]

static func key(item:String,variant:int,hand:String)->String:
	return "%s__%d__%s" % [item,variant,hand.replace(" ","_")]

static func _base(item:String,variant:int,hand:String)->Dictionary:
	var saved:Dictionary={}
	if FileAccess.file_exists(DEFAULT_FILE):
		var raw:Variant=JSON.parse_string(FileAccess.get_file_as_string(DEFAULT_FILE))
		if raw is Dictionary:
			var row:Variant=raw.get(key(item,variant,hand),{})
			if row is Dictionary:saved=row
	var pos:Variant=saved.get("position",[0.0,0.0,0.0])
	var rot:Variant=saved.get("rotation",[0.0,0.0,0.0])
	return {"position":Vector3(float(pos[0]),float(pos[1]),float(pos[2])) if pos is Array and pos.size()==3 else Vector3.ZERO,
			"rotation":Vector3(float(rot[0]),float(rot[1]),float(rot[2])) if rot is Array and rot.size()==3 else Vector3.ZERO,
			"scale":clampf(float(saved.get("scale",1.0)),0.05,5.0),
			"speeds":saved.get("speeds",{}) if saved.get("speeds",{}) is Dictionary else {},
			"clip_positions":saved.get("clip_positions",{}) if saved.get("clip_positions",{}) is Dictionary else {},
			"grip":normalize_grip(saved.get("grip",{})),
			"clip_grips":saved.get("clip_grips",{}) if saved.get("clip_grips",{}) is Dictionary else {}}

static func profile(item:String,variant:int=0,hand:String="Main Hand")->Dictionary:
	var row:=_base(item,variant,hand)
	var cfg:=ConfigFile.new()
	if cfg.load(LOCAL_FILE)==OK:
		var section:=key(item,variant,hand)
		for field in ["position","rotation","scale","speeds","clip_positions","grip","clip_grips"]:
			if cfg.has_section_key(section,field):
				row[field]=cfg.get_value(section,field,row[field])
	return row

static func normalize_grip(value:Variant)->Dictionary:
	var result:Dictionary={"enabled":false,"curl":[0.0,0.0,0.0,0.0,0.0],"spread":0.0,"thumb_opposition":0.0}
	if not value is Dictionary:return result
	result["enabled"]=bool(value.get("enabled",false))
	var curls:Variant=value.get("curl",[])
	if curls is Array and curls.size()==5:
		var clean:Array=[]
		for v in curls:clean.append(clampf(float(v),0.0,1.0))
		result["curl"]=clean
	result["spread"]=clampf(float(value.get("spread",0.0)),-1.0,1.0)
	result["thumb_opposition"]=clampf(float(value.get("thumb_opposition",0.0)),0.0,1.0)
	result["wrist_enabled"]=bool(value.get("wrist_enabled",false))
	var source:Variant=value.get("wrist_rotation",[0.0,0.0,0.0])
	var angles:Array=[0.0,0.0,0.0]
	if source is Vector3:source=[source.x,source.y,source.z]
	if source is Array and source.size()==3:
		for axis in range(3):
			angles[axis]=clampf(float(source[axis]),-90.0,90.0)
	result["wrist_rotation"]=angles
	return result

static func effective_grip(item:String,variant:int,hand:String,clip:String="")->Dictionary:
	var row:=profile(item,variant,hand)
	var result:Dictionary=normalize_grip(row.get("grip",{}))
	var specific:Variant=row.get("clip_grips",{})
	if not clip.is_empty() and specific is Dictionary and specific.has(clip):
		result=normalize_grip(specific[clip])
	return result

static func store_grip(item:String,variant:int,hand:String,grip:Dictionary,clip:String="")->bool:
	var cfg:=ConfigFile.new()
	cfg.load(LOCAL_FILE)
	var section:=key(item,variant,hand)
	var value:=normalize_grip(grip)
	if clip.is_empty():
		cfg.set_value(section,"grip",value)
	else:
		var rows:Dictionary=cfg.get_value(section,"clip_grips",_base(item,variant,hand).get("clip_grips",{}))
		rows[clip]=value
		cfg.set_value(section,"clip_grips",rows)
	return cfg.save(LOCAL_FILE)==OK

static func store_transform(item:String,variant:int,hand:String,position:Vector3,rotation:Vector3,scale:float)->bool:
	var cfg:=ConfigFile.new()
	cfg.load(LOCAL_FILE)
	var section:=key(item,variant,hand)
	cfg.set_value(section,"position",position)
	cfg.set_value(section,"rotation",rotation)
	cfg.set_value(section,"scale",clampf(scale,0.05,5.0))
	return cfg.save(LOCAL_FILE)==OK

static func speed(item:String,variant:int,hand:String,clip:String)->float:
	var rates:Dictionary=profile(item,variant,hand).get("speeds",{})
	return clampf(float(rates.get(clip,1.0)),0.1,3.0)

static func store_speed(item:String,variant:int,hand:String,clip:String,rate:float)->bool:
	var cfg:=ConfigFile.new()
	cfg.load(LOCAL_FILE)
	var section:=key(item,variant,hand)
	var speeds:Dictionary=cfg.get_value(section,"speeds",_base(item,variant,hand).get("speeds",{}))
	speeds[clip]=clampf(rate,0.1,3.0)
	cfg.set_value(section,"speeds",speeds)
	return cfg.save(LOCAL_FILE)==OK

static func store_clip_transform(item:String,variant:int,hand:String,clip:String,position:Vector3,rotation:Vector3,scale:float,extras:Dictionary={})->bool:
	var cfg:=ConfigFile.new()
	cfg.load(LOCAL_FILE)
	var section:=key(item,variant,hand)
	var offsets:Dictionary=cfg.get_value(section,"clip_positions",_base(item,variant,hand).get("clip_positions",{}))
	offsets[clip]={"position":[position.x,position.y,position.z],"rotation":[rotation.x,rotation.y,rotation.z],"scale":clampf(scale,0.05,5.0)}
	for field in ["attachment_hand","finger_grips"]:
		if extras.has(field):offsets[clip][field]=extras[field]
	cfg.set_value(section,"clip_positions",offsets)
	return cfg.save(LOCAL_FILE)==OK

static func effective(item:String,variant:int,hand:String,clip:String="")->Dictionary:
	var p:=profile(item,variant,hand)
	if clip.is_empty():return p
	var offsets:Dictionary=p.get("clip_positions",{})
	if not offsets.has(clip):return p
	var row:Dictionary=offsets[clip]
	var pos:Array=row.get("position",[])
	var rot:Array=row.get("rotation",[])
	if pos.size()==3:p["position"]=Vector3(pos[0],pos[1],pos[2])
	if rot.size()==3:p["rotation"]=Vector3(rot[0],rot[1],rot[2])
	p["scale"]=float(row.get("scale",p.scale))
	for field in ["attachment_hand","finger_grips"]:
		if row.has(field):p[field]=row[field]
	return p

static func export_defaults()->String:
	var cfg:=ConfigFile.new()
	cfg.load(LOCAL_FILE)
	var rows:Dictionary={}
	if FileAccess.file_exists(DEFAULT_FILE):
		var raw:Variant=JSON.parse_string(FileAccess.get_file_as_string(DEFAULT_FILE))
		if raw is Dictionary:rows=raw.duplicate(true)
	for section in cfg.get_sections():
		var p:Dictionary=rows.get(section,{}).duplicate(true)
		for field in ["position","rotation","scale","speeds","clip_positions","grip","clip_grips"]:
			if not cfg.has_section_key(section,field):continue
			var val:Variant=cfg.get_value(section,field)
			if val is Vector3:val=[val.x,val.y,val.z]
			p[field]=val
		rows[section]=p
	var target:="user://weapon_fit_export.json"
	var f:=FileAccess.open(target,FileAccess.WRITE)
	if f==null:return ""
	f.store_string(JSON.stringify(rows,"\t"))
	f.close()
	return ProjectSettings.globalize_path(target)
