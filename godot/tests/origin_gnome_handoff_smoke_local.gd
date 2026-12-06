extends SceneTree
const SCREEN=preload("res://origin_character_select.tscn")
func _initialize()->void:call_deferred("_run")
func _fail(msg:String)->void:
 printerr("GNOME_ORIGIN_HANDOFF_FAIL ",msg)
 quit(1)
func _run()->void:
 root.size=Vector2i(1600,900)
 var ui:=SCREEN.instantiate()
 root.add_child(ui)
 current_scene=ui
 await process_frame
 ui._select(3)
 ui.chosen_wizard_cantrips.assign(["Fire Bolt","Light","Ray of Frost"])
 ui.chosen_wizard_spells.assign(["Magic Missile","Shield","Mage Armor","Burning Hands","Sleep","Detect Magic"])
 ui._show_step("Abilities")
 ui._proceed()
 await process_frame
 await process_frame
 var wk:Node=current_scene
 if wk==null or wk.get_script()==null or not wk.get_script().resource_path.ends_with("creator_workshop.gd"):
  _fail("ability completion did not open save-capable creator");return
 if wk._origin_handoff_id!="unknown_gnome" or str(wk.appearance.get("race",""))!="Gnome" or str(wk.appearance.get("subrace",""))!="Forest Gnome":
  _fail("Gnome appearance and ID lost");return
 if wk._selected_class!="Wizard" or wk._selected_background!="Hermit" or not wk._origin_gold_only:
  _fail("Wizard Hermit gold-only choices lost");return
 if wk._assigned_scores!=[8,15,14,15,10,8] or wk._cantrips.size()!=3 or wk._spellbook.size()!=6 or wk._background_languages!=["Elvish"]:
  _fail("point-buy spells or Elvish lost");return
 print("GNOME_ORIGIN_HANDOFF_OK completed origin UI transfers full selections into playable creator")
 quit(0)