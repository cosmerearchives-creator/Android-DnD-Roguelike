extends SceneTree
## The replacement Sea Elf Rogue (65 bones), Sea Elf Artificer (35) and Shifter (52) load as
## the player and keep their own clips.
const SHIFTER=preload("res://predefined_shifter.gd")
var failures:Array[String]=[]
func _initialize()->void:call_deferred("run")
func check(ok:bool,why:String)->void:
	if not ok:failures.append(why);printerr("ORIGIN_V3_FAIL ",why)
func run()->void:
	for case in [["unknown_sea_elf_archer","Elf","Sea Elf","Rogue",65,"Archery_Shot"],["unknown_sea_elf","Elf","Sea Elf","Artificer",35,"signature_attack/CannonShot"],["unknown_shifter","Shifter","Longtooth","Monk",52,"Punch_Combo"]]:
		var hero=ConfigFile.new()
		SHIFTER.write(hero)
		hero.set_value("hero","origin_id",case[0])
		hero.set_value("hero","race",case[1])
		hero.set_value("hero","subrace",case[2])
		hero.set_value("hero","class",case[3])
		hero.save("user://hero.cfg")
		change_scene_to_file("res://sewer_area.tscn")
		var w=null
		for i in 500:
			await process_frame
			if current_scene!=null and current_scene.scene_file_path=="res://sewer_area.tscn" and current_scene.quest_controller!=null and current_scene._gameplay_started_once:
				w=current_scene
				break
		if w==null:check(false,str(case[0])+" world ready");continue
		var visual:Node3D=w.player.get_node("CharacterVisual")
		var rig:=visual.find_child("Skeleton3D",true,false) as Skeleton3D
		var anim:=visual.find_child("AnimationPlayer",true,false) as AnimationPlayer
		check(rig!=null and rig.get_bone_count()==case[4],"%s rig has %d bones" % [case[0],case[4]])
		check(anim!=null and anim.has_animation("Walking") and anim.has_animation("Running") and anim.has_animation(case[5]),"%s has walk, run and attack clips" % case[0])
		check(rig!=null and rig.find_bone("mixamorig_RightHand")>=0 and rig.find_bone("mixamorig_LeftHand")>=0,"%s hands carry the standard names" % case[0])
		check(w._original_predefined_attack()==case[5],"%s attacks with %s" % [case[0],case[5]])
		if case[0]!="unknown_shifter":
			check(visual.find_child("OriginSignatureMainHand",true,false)==null and visual.find_child("OriginSignatureOffHand",true,false)==null,"%s has no second weapon mounted" % case[0])
		current_scene.queue_free()
		await process_frame
	print("ORIGIN_V3_RESULT failures=",failures.size())
	quit(1 if failures.size()>0 else 0)
