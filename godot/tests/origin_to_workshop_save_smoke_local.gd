extends SceneTree
const WORKSHOP=preload("res://creator_workshop.tscn")
const CORE=preload("res://character_rules.gd")
const PROFILE=preload("res://character_profile.gd")
const RACIAL=preload("res://racial_rules.gd")
func _initialize()->void:call_deferred("_run")
func fail(m:String)->void:
 printerr("ORIGIN_TO_SAVE_FAIL ",m)
 quit(1)
func _run()->void:
 root.size=Vector2i(1600,900)
 var h:=ConfigFile.new()
 h.set_value("origin","id","unknown_gnome")
 h.set_value("origin","name","Unknown Gnome")
 h.set_value("origin","race","Gnome")
 h.set_value("origin","subrace","Forest Gnome")
 h.set_value("origin","class","Wizard")
 h.set_value("origin","background","Hermit")
 h.set_value("origin","class_skills",["Arcana","Investigation"])
 h.set_value("origin","cantrips",["Fire Bolt","Light","Ray of Frost"])
 h.set_value("origin","spellbook",["Magic Missile","Shield","Mage Armor","Burning Hands","Sleep","Detect Magic"])
 h.set_value("origin","abilities",[8,15,14,15,10,8])
 h.set_value("origin","background_languages",["Elvish"])
 h.set_value("origin","gold_only",true)
 if h.save("user://origin_creation_handoff.cfg")!=OK:
  fail("cannot save temporary handoff");return
 var ui:=WORKSHOP.instantiate()
 root.add_child(ui)
 current_scene=ui
 await process_frame
 if ui._origin_handoff_id!="unknown_gnome" or ui._selected_class!="Wizard" or ui._selected_background!="Hermit" or not ui._origin_gold_only:
  fail("wizard/hermit origin handoff ignored");return
 if not CORE.valid_assignment(ui._rolled_scores,ui._assigned_scores) or ui._assigned_scores!=[8,15,14,15,10,8]:
  fail("point buy values lost");return
 if ui._cantrips.size()!=3 or ui._spellbook.size()!=6 or ui._prepared_spells.size()!=4 or ui._background_languages!=["Elvish"]:
  fail("spell/language selection lost");return
 if str(ui.appearance.get("race",""))!="Gnome" or str(ui.appearance.get("subrace",""))!="Forest Gnome":
  fail("race/subrace choice lost "+str(ui.appearance));return
 var racial:Dictionary=RACIAL.profile("Gnome","Forest Gnome")
 if not PROFILE.class_choice_valid({"class":"Wizard","background":"Hermit","class_skills":ui._class_skills,"racial_skills":racial.get("skills",[]),"background_skill_replacements":[],"cantrips":ui._cantrips,"spellbook":ui._spellbook,"prepared_spells":ui._prepared_spells}):
  fail("profile validator rejects prepared transfer");return
 if int(PROFILE.BACKGROUNDS["Hermit"]["gold"])!=5:
  fail("Hermit 5GP missing from gameplay profile");return
 if FileAccess.file_exists("user://origin_creation_handoff.cfg"):
  fail("one-time handoff not consumed");return
 print("ORIGIN_TO_WORKSHOP_OK pointbuy, Hermit 5gp, Elvish, wizard spells, prep, no starting items")
 # Test actual save without altering any existing user profile: test runs with
 # isolated APPDATA/LOCALAPPDATA provided by the launcher command.
 ui.completed.connect(func():
  var saved:=ConfigFile.new()
  var error:int=saved.load("user://hero.cfg")
  if error!=OK:
   fail("completed signal without hero save");return
  if str(saved.get_value("hero","origin_id",""))!="unknown_gnome" or saved.get_value("hero","starting_equipment",{"error":1})!={}:
   fail("saved origin ID or gold-only inventory wrong");return
  if str(saved.get_value("hero","background",""))!="Hermit" or saved.get_value("hero","assigned_scores",[])!=[8,15,14,15,10,8]:
   fail("saved wizard origin choices incorrect");return
  print("ORIGIN_TO_SAVE_OK persisted Gnome Hermit 5GP/no-item point-buy hero")
  quit(0)
 )
 ui._finish()
 await create_timer(0.8).timeout
 if not FileAccess.file_exists("user://hero.cfg"):
  fail("finish did not save - "+str(ui._warning_label.text))
 quit(0)