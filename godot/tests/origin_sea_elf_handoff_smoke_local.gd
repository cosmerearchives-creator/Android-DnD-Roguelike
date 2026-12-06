extends SceneTree
const SCENE=preload("res://origin_character_select.tscn")
func _initialize()->void:call_deferred("_run")
func _fail(msg:String)->void:
 printerr("SEA_ELF_HANDOFF_FAIL ",msg)
 quit(1)
func _run()->void:
 root.size=Vector2i(1600,900)
 var ui:=SCENE.instantiate()
 root.add_child(ui)
 current_scene=ui
 await process_frame
 ui._select(5)
 if ui.ROSTER[5]["id"]!="unknown_sea_elf":
  _fail("wrong origin");return
 ui._show_step("Race")
 ui._proceed()
 await process_frame
 await process_frame
 var wk:Node=current_scene
 if wk==null or wk.get_script()==null or not wk.get_script().resource_path.ends_with("creator_workshop.gd"):
  _fail("Race page did not enter save-capable workshop");return
 print("SEA_ELF_HANDOFF_VALUES id=",wk._origin_handoff_id," race=",wk.appearance.get("race","")," subrace=",wk.appearance.get("subrace",""))
 if wk._origin_handoff_id!="unknown_sea_elf" or str(wk.appearance.get("race",""))!="Elf" or str(wk.appearance.get("subrace",""))!="Sea Elf":
  _fail("Sea Elf identity not transferred");return
 if not wk._cantrips.is_empty() or not wk._spellbook.is_empty() or not wk._class_skills.is_empty() or wk._origin_gold_only:
  _fail("Sea Elf inherited previous character choices");return
 if FileAccess.file_exists("user://origin_creation_handoff.cfg"):
  _fail("handoff not consumed");return
 print("SEA_ELF_HANDOFF_OK Sea Elf race retained; unknown choices are clean; save-capable creator loaded")
 quit(0)