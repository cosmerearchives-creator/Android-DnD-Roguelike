extends SceneTree
## Writes docs/ANIMATIONS.md: who uses which animation for what, and every animation we own.
## Run: godot --headless --path godot -s res://tools/list_animations.gd
## When an animation is put to use, add a line to USED; a wrong clip name is reported.
const S:="res://assets/"
const TIEFLING:=S+"tiefling_cleric/tiefling_cleric_playable.scn"
const AASIMAR:=S+"aasimar_paladin/aasimar_paladin_playable.scn"
const ROGUE:=S+"sea_elf_rogue/sea_elf_rogue_playable.scn"
const GNOME:=S+"gnome_staff/gnome_playable.scn"
const SHIFTER:=S+"shifter_v2/shifter_v2_playable.scn"
const ARTIFICER:=S+"sea_elf_artificer/sea_elf_artificer_playable.scn"
const ARCHER:=S+"wounded_archer/wounded_archer_playable.scn"
const SKELETON:=S+"skeleton_archer/skeleton_archer_playable.scn"
const AXE:=S+"ogres/axe_ogre_playable.scn"
const BOULDER:=S+"ogres/boulder_ogre_playable.scn"
const HOB:=S+"sewer_boss/hob_boss.glb"
const LIBRARY:=S+"humanoid_mixamo_animation_library.glb"
const TWIG:=S+"twig_blight.glb"
const BEETLE:=S+"fire_beetle.glb"
const CODE:="made in code"
const USED:=[
	["Unknown Tiefling (Cleric)","Idle","Idle_4",TIEFLING],["Unknown Tiefling (Cleric)","Walking, sneaking","Walking",TIEFLING],["Unknown Tiefling (Cleric)","Running","Running",TIEFLING],["Unknown Tiefling (Cleric)","Attacking","Axe_Spin_Attack",TIEFLING],
	["Unknown Aasimar (Paladin)","Idle","Idle_4",AASIMAR],["Unknown Aasimar (Paladin)","Walking, sneaking","Walking",AASIMAR],["Unknown Aasimar (Paladin)","Running","Running",AASIMAR],["Unknown Aasimar (Paladin)","Attacking","Right_Hand_Sword_Slash",AASIMAR],
	["Unknown Sea Elf, Male (Rogue)","Idle","Idle_4",ROGUE],["Unknown Sea Elf, Male (Rogue)","Walking, sneaking","Walking",ROGUE],["Unknown Sea Elf, Male (Rogue)","Running","Running",ROGUE],["Unknown Sea Elf, Male (Rogue)","Attacking","Archery_Shot",ROGUE],
	["Unknown Gnome (Wizard)","Idle","Idle_4",GNOME],["Unknown Gnome (Wizard)","Walking, sneaking","Walking",GNOME],["Unknown Gnome (Wizard)","Running","Running",GNOME],["Unknown Gnome (Wizard)","Attacking","Attack",GNOME],
	["Unknown Shifter (Monk / Fighter)","Idle","Idle_4",SHIFTER],["Unknown Shifter (Monk / Fighter)","Walking, sneaking","Walking",SHIFTER],["Unknown Shifter (Monk / Fighter)","Running","Running",SHIFTER],["Unknown Shifter (Monk / Fighter)","Attacking","Punch_Combo",SHIFTER],
	["Unknown Sea Elf (Artificer)","Idle","Idle_4",ARTIFICER],["Unknown Sea Elf (Artificer)","Walking, sneaking","Walking",ARTIFICER],["Unknown Sea Elf (Artificer)","Running","Running",ARTIFICER],["Unknown Sea Elf (Artificer)","Attacking","signature_attack/CannonShot",ARTIFICER],
	["Wounded Archer (rescue)","Hurt, asking for help","Groan_Holding_Stomach_in_Sleep",ARCHER],["Wounded Archer (rescue)","Getting up; played backwards when he falls","Stand_Up3",ARCHER],["Wounded Archer (rescue)","Idle","Idle_4",ARCHER],["Wounded Archer (rescue)","In conversation (town)","Talk_with_Left_Hand_on_Hip",ARCHER],["Wounded Archer (rescue)","Walking","Walking",ARCHER],["Wounded Archer (rescue)","Running","Running",ARCHER],["Wounded Archer (rescue)","Attacking","Archery_Shot_1",ARCHER],
	["Vae","Idle","vae/Idle",CODE],["Merchant","Idle","merchant/Idle",CODE],
	["Kobold","Idle","Idle",CODE],["Kobold","Walking","Walk",CODE],["Kobold","Attacking","Attack",CODE],
	["Hobgoblin","Idle","Idle",HOB],["Hobgoblin","Walking","Walking",HOB],["Hobgoblin","Attacking","Shield_Push_Left",HOB],
	["Axe Ogre","Idle","Idle",AXE],["Axe Ogre","Walking","Walk",AXE],["Axe Ogre","Attacking","Attack",AXE],
	["Boulder Ogre","Idle","Idle",BOULDER],["Boulder Ogre","Walking","Walk",BOULDER],["Boulder Ogre","Attacking up close","Attack",BOULDER],["Boulder Ogre","Throwing a boulder","Throw",BOULDER],
	["Skeleton Archer","Idle","Idle",SKELETON],["Skeleton Archer","Walking","Walk",SKELETON],["Skeleton Archer","Attacking up close","Attack",SKELETON],["Skeleton Archer","Shooting","Shoot",SKELETON],
	["Goblin Warrior (bounties, forest)","Idle","Walking (held still)",S+"quest_creatures/razorclaw.glb"],["Goblin Warrior (bounties, forest)","Walking","Walking",S+"quest_creatures/razorclaw.glb"],["Goblin Warrior (bounties, forest)","Attacking","Triple_Combo_Attack",S+"quest_creatures/razorclaw.glb"],
	["Ironclaw Queen","Walking","Walking",S+"quest_creatures/ironclaw_queen.glb"],["Ironclaw Queen","Attacking","Triple_Combo_Attack",S+"quest_creatures/ironclaw_queen.glb"],
	["Twig Blight","Attacking","Shield_Push_Left",TWIG],
	["Fire Beetle","Idle, walking and attacking","Walk",BEETLE],
	["Older player models, Hostile Adventurer, Twig Blight","Walking","Walking",LIBRARY],["Older player models, Hostile Adventurer","Running","Running",LIBRARY],["Older player models","Sneaking","Sneaky_Walk",LIBRARY],["Older player models","Jumping","Regular_Jump",LIBRARY],["Older player models","Ritual casting","Self_Cast",LIBRARY],["Older player models","Casting","_1_hand_cast",LIBRARY],["Older player models","Attacking with no weapon clip","Attack",LIBRARY],
	["Humanoids without a death animation of their own","Dying","",S+"animations/death_falling_down_source.glb"]]
var owned:Dictionary={}

func _initialize()->void:call_deferred("run")

func _scan(path:String)->void:
	for file in DirAccess.get_files_at(path):
		if file.get_extension() in ["glb","scn","fbx"]:_read(path.path_join(file))
	for folder in DirAccess.get_directories_at(path):_scan(path.path_join(folder))

func _read(path:String)->void:
	var packed:=load(path) as PackedScene
	if packed==null:return
	var made:=packed.instantiate()
	var clips:={}
	for player in made.find_children("*","AnimationPlayer",true,false):
		for clip in (player as AnimationPlayer).get_animation_list():
			if clip!="RESET":clips[str(clip)]=(player as AnimationPlayer).get_animation(clip).length
	made.free()
	if not clips.is_empty():owned[path]=clips

func run()->void:
	_scan("res://assets")
	var out:PackedStringArray=["# Animations","",
		"Made by `godot/tools/list_animations.gd` from the model files themselves. Run it again after adding or changing animations.","",
		"## In use","","| Who | State | Animation | Seconds | File |","|---|---|---|---|---|"]
	var rows:Array=USED.duplicate()
	for person in [TIEFLING,AASIMAR,ROGUE,GNOME,SHIFTER,ARTIFICER]:
		var who:String=USED.filter(func(row):return row[3]==person)[0][0]
		rows.append([who,"Character screen: seated","origin_seating/Sit_and_Doze_Off",person])
		rows.append([who,"Character screen: standing up","origin_seating/Sit_to_standTransition_Female_2",person])
		rows.append([who,"Character screen: sitting down","origin_seating/Stand_to_Sit_Transition_M",person])
	var weapons:Dictionary=load("res://weapon_catalog.gd").ATTACK_CLIPS
	for family in weapons:
		if str(weapons[family]).begins_with("Weapon/"):rows.append(["Older player models, Hostile Adventurer","Attacking: "+str(family).replace("_"," "),str(weapons[family]).trim_prefix("Weapon/"),S+"weapon_animations/animation_package.glb"])
	rows.append(["Older player models, Hostile Adventurer","Idle with a weapon","Idle_5",S+"weapon_animations/animation_package.glb"])
	var order:Array=[]
	for row in rows:
		if row[0] not in order:order.append(row[0])
	var grouped:Array=[]
	for who in order:grouped.append_array(rows.filter(func(row):return row[0]==who))
	var wrong:=0
	var taken:={}
	for row in grouped:
		var clip:String=str(row[2]).get_slice(" (",0)
		var file:String=row[3]
		var length:="–"
		if file!=CODE:
			var clips:Dictionary=owned.get(file,{})
			if clip=="" and not clips.is_empty():clip=clips.keys()[0]
			if clips.has(clip):
				length="%.1f" % float(clips[clip])
				taken[file+"|"+clip]=true
				taken[file+"|origin_retarget/"+clip]=true
			else:
				wrong+=1
				printerr("ANIMATION_LIST_WRONG ",row[0]," ",clip," not in ",file," ",clips.keys())
		out.append("| %s | %s | `%s` | %s | %s |" % [row[0],row[1],row[2] if str(row[2])!="" else clip,length,file.trim_prefix("res://assets/")])
	out.append_array(["","## Owned but not in use","","The game doesn't play these yet. \"Source\" files are the originals that the playable models were made from.","","| File | Animations (seconds) |","|---|---|"])
	for file in owned:
		var spare:PackedStringArray=[]
		for clip in owned[file]:
			if not taken.has(file+"|"+clip):spare.append("`%s` (%.1f)" % [clip,float(owned[file][clip])])
		if not spare.is_empty():out.append("| %s | %s |" % [file.trim_prefix("res://assets/"),", ".join(spare)])
	var text:="\n".join(out)+"\n"
	var path:=ProjectSettings.globalize_path("res://").path_join("../docs/ANIMATIONS.md").simplify_path()
	var saved:=FileAccess.open(path,FileAccess.WRITE)
	saved.store_string(text)
	saved.close()
	print("ANIMATION_LIST files=",owned.size()," used=",grouped.size()," wrong=",wrong)
	quit(1 if wrong>0 else 0)
