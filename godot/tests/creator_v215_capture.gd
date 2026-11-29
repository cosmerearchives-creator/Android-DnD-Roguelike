extends SceneTree
const AP=preload("res://character_appearance.gd")
func _initialize()->void:call_deferred("_run")
func _run()->void:
 root.size=Vector2i(1673,940)
 var previous:Dictionary=AP.settings()
 var ui:Control=(load("res://creator_workshop.tscn") as PackedScene).instantiate()
 root.add_child(ui)
 await process_frame
 ui.appearance["race"]=""
 ui.appearance["subrace"]=""
 ui.appearance["race_saved_states"]={}
 ui.appearance["race_last_subrace"]={}
 ui._select_page("Race")
 ui._choose_race("Elf")
 ui._choose_subrace("Drow")
 await _capture("race_drow")
 ui._choose_race("Dwarf")
 await _capture("race_dwarf_incomplete")
 ui._select_page("Appearance")
 ui._show_category("Body")
 for v in [
  {"height":30.0,"frame":0.25,"weight":40.0,"name":"min_body"},
  {"height":120.0,"frame":2.0,"weight":300.0,"name":"max_body"}
 ]:
  (ui.controls.get_node("PSDHeightSlider") as HSlider).value=v["height"]
  (ui.controls.get_node("PSDFrameSlider") as HSlider).value=v["frame"]
  (ui.controls.get_node("PSDWeightSlider") as HSlider).value=v["weight"]
  await _capture(v["name"])
 AP.save(previous)
 quit(0)
func _capture(name:String)->void:
 for i in range(3):await process_frame
 await RenderingServer.frame_post_draw
 var path:String="G:/ChatGPT Projects/Forests of Hell/Creator Review/v215_"+name+".png"
 var result:Error=root.get_texture().get_image().save_png(path)
 print("CAPTURE_V215 ",name," status ",result," path ",path)
