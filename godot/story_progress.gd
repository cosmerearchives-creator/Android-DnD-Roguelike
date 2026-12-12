extends RefCounted
## Durable one-time story markers and quest-entry snapshots. Never overwrites
## existing character, inventory, world-time or quest saves on initial load.
const SAVE:String="user://forests_story.cfg"
const SNAPSHOT:Array[String]=["combat_status.cfg","rest_status.cfg"]
const INTRO=[
	"Oh... hello. I wasn't expecting another arrival.",
	"My name is Vae. At least, that much I remember.",
	"There are others here. Adventurers, I suppose you could call them. None of them remember who they are, where they came from, or how they arrived in this place.",
	"I'm afraid I'm not much better off. I remember certain things, but others are... frustratingly unclear.",
	"Although... there's something different about you, isn't there?",
	"How curious. Perhaps you could help us.",
	"I believe I can bind your consciousness to one of the others. You would be able to guide their movements, experience what they experience, and perhaps help them rediscover who they once were.",
	"Their memories will remain beyond your reach, just as they are beyond theirs. You will have to uncover them together.",
	"And should you wish to accompany another, I can transfer your consciousness again.",
	"Now then... whose story shall we uncover first?"]
const GUIDANCE=[
	"Curious, isn't it? These runes seem to change on their own, revealing tasks for us to undertake. I'm still not entirely sure how it works, or where these requests come from.",
	"Try touching one of them. It will key your consciousness to the portal. Once activated, the portal will allow you to travel to wherever the task awaits.",
	"Perhaps completing these tasks will help us make sense of this place."]
const FIRST_ACTIVATION_TAUGHT=[
	"Yes, just like that! Now enter the portal and see where it takes you."]
const FIRST_ACTIVATION_INDEPENDENT=[
	"You managed to figure that out without assistance? We may be saved after all. Go into the portal and see what awaits you on the other side."]
const SUCCESS=[
	"You've returned. Wonderful!",
	"I cannot help but wonder if these tasks are more than mere requests. There must be a reason they appear before us.",
	"Perhaps the board is leading us toward something. Answers about this place, about the people here... perhaps even about myself.",
	"I believe it is important that we continue pursuing these tasks. Whatever the truth may be, I doubt we will discover it by remaining here.",
	"We have much to uncover, you and I."]
const DEATH=[
	"That's strange... No one has ever returned after being defeated on the other side of the portal.",
	"Perhaps your consciousness inhabiting them has an unexpected effect, allowing the portal to bring them back even when they would ordinarily perish.",
	"How peculiar..."]

static func _load()->ConfigFile:
	var cfg:=ConfigFile.new()
	cfg.load(SAVE)
	return cfg

## Everything that is progress. Settings (display, sound, performance, weapon fitting) and
## downloaded content are not in this list and always survive a New Game.
const PROGRESS:Array[String]=["hero.cfg","hub_party_roster.cfg","inventory_v1.json","character_inventory_origin.cfg",
	"hub_essence_bank.json","gnome_mindcrystal_grant.cfg","combat_status.cfg","rest_status.cfg","progression.cfg",
	"expedition.cfg","expedition_terrain.cfg","forests_story.cfg","forests_portal_snapshot_combat_status.cfg",
	"forests_portal_snapshot_rest_status.cfg","world_clock.cfg","bounty_quest.cfg","quest_progress.cfg","tracked_quest.cfg",
	"combat_action_preferences.cfg","origin_creation_handoff.cfg","world_app_session.cfg"]
const OLD_GAMES:String="user://previous_games"

## Is there a game to continue?
static func has_progress()->bool:
	return FileAccess.file_exists("user://hero.cfg") or FileAccess.file_exists("user://hub_party_roster.cfg")

## New Game starts from scratch. The old game is first copied to previous_games, and nothing
## is removed unless every copy is good; if a file cannot be removed, all are put back.
static func reset_for_new_game()->bool:
	var originals:Dictionary={}
	for name in PROGRESS:
		var path:String="user://"+name
		if not FileAccess.file_exists(path):continue
		originals[path]=FileAccess.get_file_as_bytes(path)
		if originals[path].is_empty() and FileAccess.get_open_error()!=OK:return false
	if originals.is_empty():return true
	var folder:="%s/%d_%d" % [OLD_GAMES,int(Time.get_unix_time_from_system()),Time.get_ticks_msec()]
	if DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(folder))!=OK:return false
	for path in originals:
		if not _put(folder.path_join(str(path).get_file()),originals[path]):return false
	for path in originals:
		if DirAccess.remove_absolute(ProjectSettings.globalize_path(path))!=OK:
			for restore in originals:_put(str(restore),originals[restore])
			return false
	return true

static func _put(path:String,bytes:PackedByteArray)->bool:
	var output:=FileAccess.open(path,FileAccess.WRITE)
	if output==null:return false
	output.store_buffer(bytes)
	output.close()
	return FileAccess.get_file_as_bytes(path)==bytes

static func flag(name:String)->bool:
	return bool(_load().get_value("story",name,false))

static func mark(name:String,value:bool=true)->bool:
	var cfg:=_load()
	cfg.set_value("story",name,value)
	return cfg.save(SAVE)==OK

## Other small things the story remembers (numbers and words).
static func value(name:String,fallback:Variant)->Variant:
	return _load().get_value("story",name,fallback)

static func remember(name:String,what:Variant)->bool:
	var cfg:=_load()
	cfg.set_value("story",name,what)
	return cfg.save(SAVE)==OK

static func script_for(kind:String)->Array[String]:
	var source:Array=[]
	match kind:
		"intro":source=INTRO
		"guidance":source=GUIDANCE
		"activation_taught":source=FIRST_ACTIVATION_TAUGHT
		"activation_independent":source=FIRST_ACTIVATION_INDEPENDENT
		"success":source=SUCCESS
		"death":source=DEATH
	var result:Array[String]=[]
	for line in source:result.append(str(line))
	return result

static func next_vae_dialogue()->String:
	if not flag("first_portal_activated"):
		if not flag("spoke_before_portal"):return "guidance"
		return ""
	if flag("first_quest_entered") or flag("first_activation_dialogue_seen"):return ""
	return "activation_taught" if flag("spoke_before_portal") else "activation_independent"

static func checkpoint(world:Node3D,quest:Node,tag:String)->void:
	world._save_combat_status()
	world._persist_rest_state()
	world._persist_world_clock()
	quest.save_state()
	print("STORY_AUTOSAVE ",tag," status=",str(quest.state.get("status","")))

static func snapshot_entry(owner:String)->bool:
	var cfg:=_load()
	var ok:bool=true
	for name in SNAPSHOT:
		var src:String=ProjectSettings.globalize_path("user://"+name)
		var dst:String=ProjectSettings.globalize_path("user://forests_portal_snapshot_"+name)
		if FileAccess.file_exists(src):
			ok=ok and DirAccess.copy_absolute(src,dst)==OK
		else:ok=false
	if not ok:return false
	cfg.set_value("portal","snapshot_owner",owner)
	cfg.set_value("portal","snapshot_active",true)
	return cfg.save(SAVE)==OK

static func restore_entry(owner:String)->bool:
	var cfg:=_load()
	if not bool(cfg.get_value("portal","snapshot_active",false)):return false
	if str(cfg.get_value("portal","snapshot_owner",""))!=owner:return false
	for name in SNAPSHOT:
		var src:String=ProjectSettings.globalize_path("user://forests_portal_snapshot_"+name)
		var dst:String=ProjectSettings.globalize_path("user://"+name)
		if not FileAccess.file_exists(src) or DirAccess.copy_absolute(src,dst)!=OK:return false
	return true

static func snapshot_health(owner:String)->int:
	var meta:=_load()
	if not bool(meta.get_value("portal","snapshot_active",false)):return -1
	if str(meta.get_value("portal","snapshot_owner",""))!=owner:return -1
	var saved:=ConfigFile.new()
	if saved.load("user://forests_portal_snapshot_combat_status.cfg")!=OK:return -1
	if str(saved.get_value("combat","owner_key",""))!=owner:return -1
	return int(saved.get_value("combat","hp",-1))

static func clear_entry_snapshot()->void:
	var cfg:=_load()
	cfg.set_value("portal","snapshot_active",false)
	cfg.save(SAVE)
