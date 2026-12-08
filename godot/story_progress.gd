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

static func reset_for_new_game()->bool:
	# New Game resets the story and elapsed days, not the shared inventory,
	# character roster, Essence, display preferences or downloaded content.
	# Keep an in-memory rollback copy of each affected file so a filesystem
	# failure cannot silently discard the prior story or clock state.
	var targets:=[SAVE,"user://world_clock.cfg","user://bounty_quest.cfg"]
	var originals:Dictionary={}
	for path in targets:
		if FileAccess.file_exists(path):
			originals[path]=FileAccess.get_file_as_bytes(path)
			if originals[path].is_empty():return false
	for path in targets:
		if FileAccess.file_exists(path):
			if DirAccess.remove_absolute(ProjectSettings.globalize_path(path))!=OK:
				for restore in originals:
					var output:=FileAccess.open(str(restore),FileAccess.WRITE)
					if output!=null:
						output.store_buffer(originals[restore])
						output.close()
				return false
	return true

static func flag(name:String)->bool:
	return bool(_load().get_value("story",name,false))

static func mark(name:String,value:bool=true)->bool:
	var cfg:=_load()
	cfg.set_value("story",name,value)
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
