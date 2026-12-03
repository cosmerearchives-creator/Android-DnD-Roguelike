extends RefCounted
## Alignment-only transfer. Never includes hero, inventory, quests or credentials.
## Original GLBs, materials, skeletons and animations are never rewritten.
const FORMAT:="forests-of-hell-alignment"
const SCHEMA:=1
const MAX_PROFILE_BYTES:=512000
const MAX_SECTION_BYTES:=400000
const EXPORT_PATH:="user://alignment_profile_export.json"
const FILES:Dictionary={
	"appearance":"user://appearance.cfg",
	"weapon_fits":"user://weapon_fits.cfg",
	"grip_anchors":"user://weapon_grip_anchors.cfg",
	"preview_presets":"user://equipment_fitting_presets.cfg"
}
const WEAPON_FIELDS:=["position","rotation","scale","speeds","clip_positions","grip","clip_grips"]

static func _read_text(path:String)->String:
	if not FileAccess.file_exists(path):return ""
	return FileAccess.get_file_as_string(path)

static func create_json()->Dictionary:
	var sections:Dictionary={}
	for id in FILES:
		var value:String=_read_text(FILES[id])
		if value.is_empty():continue
		if value.to_utf8_buffer().size()>MAX_SECTION_BYTES:
			return {"ok":false,"error":"Alignment file too large: "+str(id)}
		var cfg:=ConfigFile.new()
		if cfg.parse(value)!=OK:
			return {"ok":false,"error":"Saved alignment file is invalid: "+str(id)}
		sections[id]={"config":value,"sha256":value.sha256_text()}
	if sections.is_empty():
		return {"ok":false,"error":"No saved alignment adjustments found yet."}
	var payload:Dictionary={"format":FORMAT,"schema":SCHEMA,
		"created_unix":int(Time.get_unix_time_from_system()),"sections":sections}
	var data:String=JSON.stringify(payload,"  ")
	if data.to_utf8_buffer().size()>MAX_PROFILE_BYTES:
		return {"ok":false,"error":"Alignment profile exceeds the safe sharing size."}
	return {"ok":true,"json":data,"sections":sections.keys()}

static func export_file()->Dictionary:
	var result:Dictionary=create_json()
	if not bool(result.get("ok",false)):return result
	var file:=FileAccess.open(EXPORT_PATH,FileAccess.WRITE)
	if file==null:return {"ok":false,"error":"Unable to write alignment export."}
	file.store_string(str(result["json"]))
	file.close()
	if _read_text(EXPORT_PATH)!=str(result["json"]):
		return {"ok":false,"error":"Export verification failed."}
	result["path"]=ProjectSettings.globalize_path(EXPORT_PATH)
	return result

static func _allowed_value(value:Variant,depth:int=0)->bool:
	if depth>14:return false
	if value==null or value is bool or value is int:return true
	if value is float:return is_finite(value)
	if value is String:return value.length()<=200000
	if value is Vector2 or value is Vector3 or value is Vector4:
		return value.is_finite()
	if value is Color:
		return is_finite(value.r) and is_finite(value.g) and is_finite(value.b) and is_finite(value.a)
	if value is Array:
		if value.size()>4096:return false
		for part in value:
			if not _allowed_value(part,depth+1):return false
		return true
	if value is Dictionary:
		if value.size()>4096:return false
		for key in value:
			if not key is String or key.length()>128 or not _allowed_value(value[key],depth+1):
				return false
		return true
	return false

static func _valid_config(id:String,source:String)->bool:
	if source.is_empty() or source.to_utf8_buffer().size()>MAX_SECTION_BYTES:return false
	var cfg:=ConfigFile.new()
	if cfg.parse(source)!=OK:return false
	var sections:PackedStringArray=cfg.get_sections()
	if sections.is_empty() or sections.size()>1024:return false
	for section in sections:
		if section.is_empty() or section.length()>160:return false
		if id=="appearance" and section!="appearance":return false
		if id=="preview_presets" and section!="presets":return false
		if id=="grip_anchors" and section not in ["hand","weapon"]:return false
		for field in cfg.get_section_keys(section):
			if field.is_empty() or field.length()>160:return false
			if id=="weapon_fits" and field not in WEAPON_FIELDS:return false
			if id=="preview_presets" and field!="items":return false
			if not _allowed_value(cfg.get_value(section,field)):return false
	return true

static func inspect_json(data:String)->Dictionary:
	if data.is_empty() or data.to_utf8_buffer().size()>MAX_PROFILE_BYTES:
		return {"ok":false,"error":"Empty or oversized alignment profile."}
	var parsed:Variant=JSON.parse_string(data)
	if not parsed is Dictionary:return {"ok":false,"error":"Invalid JSON alignment profile."}
	if str(parsed.get("format",""))!=FORMAT or int(parsed.get("schema",-1))!=SCHEMA:
		return {"ok":false,"error":"Unsupported alignment profile format or version."}
	var incoming:Variant=parsed.get("sections",{})
	if not incoming is Dictionary or incoming.is_empty() or incoming.size()>FILES.size():
		return {"ok":false,"error":"No supported alignment sections were supplied."}
	var lines:Array=[]
	for id in incoming:
		if not FILES.has(id):return {"ok":false,"error":"Unknown profile section: "+str(id)}
		var entry:Variant=incoming[id]
		if not entry is Dictionary:return {"ok":false,"error":"Malformed section: "+str(id)}
		var body:Variant=entry.get("config",null)
		var digest:Variant=entry.get("sha256",null)
		if not body is String or not digest is String:
			return {"ok":false,"error":"Missing file or checksum for "+str(id)}
		if body.sha256_text()!=digest or not _valid_config(str(id),body):
			return {"ok":false,"error":"Checksum or validation failed for "+str(id)}
		lines.append(str(id).replace("_"," ").capitalize())
	return {"ok":true,"sections":incoming,"names":lines}

static func import_json(data:String)->Dictionary:
	var verified:Dictionary=inspect_json(data)
	if not bool(verified.get("ok",false)):return verified
	var incoming:Dictionary=verified["sections"]
	var folder:String="user://alignment_backups/import_%d_%d" % [Time.get_unix_time_from_system(),Time.get_ticks_usec()]
	var base:String=ProjectSettings.globalize_path(folder)
	if DirAccess.make_dir_recursive_absolute(base)!=OK:
		return {"ok":false,"error":"Could not create an import backup; nothing changed."}
	var originals:Dictionary={}
	for id in incoming:
		var path:String=FILES[id]
		var existed:bool=FileAccess.file_exists(path)
		var original:String=_read_text(path) if existed else ""
		originals[id]={"exists":existed,"contents":original}
		if existed:
			var backup_path:String=folder+"/"+path.get_file()
			if not _write_checked(backup_path,original):
				return {"ok":false,"error":"Backup failed; nothing changed."}
	for id in incoming:
		if not _write_checked(FILES[id],str(incoming[id]["config"])):
			_restore(originals)
			return {"ok":false,"error":"Import write failed; previous files restored."}
	return {"ok":true,"backup":base,"names":verified["names"],"restart":true}

static func _write_checked(path:String,source:String)->bool:
	var file:=FileAccess.open(path,FileAccess.WRITE)
	if file==null:return false
	file.store_string(source)
	file.close()
	return FileAccess.file_exists(path) and _read_text(path)==source

static func _restore(originals:Dictionary)->void:
	for id in originals:
		var row:Dictionary=originals[id]
		if bool(row["exists"]):
			_write_checked(FILES[id],str(row["contents"]))
		elif FileAccess.file_exists(FILES[id]):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(FILES[id]))
