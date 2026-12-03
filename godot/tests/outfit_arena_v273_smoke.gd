extends SceneTree
## Requires isolated Godot APPDATA/LOCALAPPDATA; tests arena integration.
const INVENTORY=preload("res://inventory_data.gd")
const OUTFITS=preload("res://placeholder_outfits.gd")
const LEATHER=preload("res://placeholder_leather_armor.gd")
const CLASS_CASTING=preload("res://class_spellcasting.gd")
const REST=preload("res://rest_rules.gd")

func _initialize()->void:call_deferred("_run")
func _count(visual:Node3D,prefix:String)->int:
 var rig:Skeleton3D=LEATHER._skeleton(visual)
 if rig==null:return -1
 var n:=0
 for child in rig.get_children():
  if child is BoneAttachment3D and child.name.begins_with(prefix) and child.visible:n+=1
 return n

func _run()->void:
 var scene:PackedScene=load("res://combat_test_arena.tscn") as PackedScene
 assert(scene!=null)
 var arena:Node3D=scene.instantiate()
 root.add_child(arena)
 await process_frame
 var visual:Node3D=arena.player.get_node_or_null("CharacterVisual") as Node3D
 assert(visual!=null)
 var original_inventory:String=FileAccess.get_file_as_string("user://inventory_v1.json")
 var original_hero:String=FileAccess.get_file_as_string("user://hero.cfg")
 var old_ac:int=arena._current_player_ac()
 var old_scores:Dictionary=arena.player_character.get("scores",{}).duplicate(true)
 for id in ["chain_shirt","chain_mail","robe_of_wisdom"]:
  var button:Button=arena.find_child("ArenaPreview_"+id,true,false) as Button
  assert(button!=null,"Missing arena preview "+id)
  button.pressed.emit()
  assert(arena.arena_preview_item==id)
  var expected:int=8 if id=="chain_shirt" else 10
  assert(_count(visual,OUTFITS.ROOT_PREFIX+id+"_")==expected)
  assert(arena._current_player_ac()==old_ac,"Cosmetic preview must not change AC")
  assert(arena.player_character.get("scores",{})==old_scores,"Cosmetic preview changed stats")
  button.pressed.emit()
  assert(arena.arena_preview_item=="")
 assert(FileAccess.get_file_as_string("user://inventory_v1.json")==original_inventory,"Cosmetic previews changed inventory")
 var grant:Button=arena.find_child("ArenaGrantOutfits",true,false) as Button
 assert(grant!=null)
 grant.pressed.emit()
 var bag=INVENTORY.new()
 for id in ["leather_armor","chain_shirt","chain_mail","robe_of_wisdom"]:
  assert(bag.count_of(id)>=1,"Arena test gear not granted: "+id)
 var count_before:=bag.count_of("robe_of_wisdom")
 grant.pressed.emit()
 assert(INVENTORY.new().count_of("robe_of_wisdom")==count_before,"Repeated grant duplicated equipment")
 # Verify actual Body equipment changes the *existing* Cleric spellcasting.
 var base_scores:Dictionary={"STR":10,"DEX":14,"CON":12,"INT":10,"WIS":14,"CHA":10}
 arena.player_character={"complete":true,"class":"Cleric","race":"Human","subrace":"",
  "scores":base_scores.duplicate(true),"background":"Acolyte","choices":{},
  "class_skills":["Insight","Religion"],"prepared_spells":[],"spellbook":[],"cantrips":[]}
 arena._original_player_scores=base_scores.duplicate(true)
 arena._hero_class="Cleric"
 arena.rest_state=REST.new_state("Cleric",1)
 CLASS_CASTING.register_resources("Cleric",base_scores,arena.rest_state)
 assert(bag.set_slot("Body","robe_of_wisdom"))
 arena._on_equipment_changed("Body","robe_of_wisdom")
 assert(arena.player_character["scores"]["WIS"]==16,"Robe did not apply WIS+2")
 assert(arena._character_sheet_summary()["Abilities"]["WIS"]==16,"Sheet does not reflect equipped WIS")
 assert(CLASS_CASTING.save_dc("Cleric",arena.player_character["scores"])==13)
 assert(int(arena.rest_state["resources"][CLASS_CASTING.WAR_PRIEST]["max"])==3)
 # Simulate a fully rested character returning with the robe already equipped.
 # Initialization must not clamp saved 3/3 War Priest uses to the base 2/2.
 var restored:Dictionary=REST.new_state("Cleric",1)
 CLASS_CASTING.register_resources("Cleric",arena.player_character["scores"],restored)
 arena.rest_state=restored
 arena._refresh_equipped_abilities("robe_of_wisdom")
 assert(int(arena.rest_state["resources"][CLASS_CASTING.WAR_PRIEST]["max"])==3)
 assert(int(arena.rest_state["resources"][CLASS_CASTING.WAR_PRIEST]["remaining"])==3,"Saved War Priest use must survive equipped robe reload")
 var shield:bool=INVENTORY.new().equipped_id("Off Hand")=="shield"
 assert(arena._current_player_ac()==12+(2 if shield else 0),"Robe must use unarmored AC plus any actual shield")
 assert(_count(visual,OUTFITS.ROOT_PREFIX+"robe_of_wisdom_")==10)
 assert(FileAccess.get_file_as_string("user://hero.cfg")==original_hero,"Robe modified permanent hero")
 assert(bag.set_slot("Body","chain_shirt"))
 arena._on_equipment_changed("Body","chain_shirt")
 assert(arena.player_character["scores"]["WIS"]==14,"WIS bonus did not revert")
 assert(CLASS_CASTING.save_dc("Cleric",arena.player_character["scores"])==12)
 assert(arena._current_player_ac()==15+(2 if shield else 0),"Chain Shirt AC differs from 2014 5e")
 assert(_count(visual,OUTFITS.ROOT_PREFIX+"chain_shirt_")==8)
 assert(int(arena.rest_state["resources"][CLASS_CASTING.WAR_PRIEST]["max"])==2)
 assert(bag.set_slot("Body","chain_mail"))
 arena._on_equipment_changed("Body","chain_mail")
 assert(arena._current_player_ac()==16+(2 if shield else 0),"Chain Mail AC differs from 2014 5e")
 assert(_count(visual,OUTFITS.ROOT_PREFIX+"chain_mail_")==10)
 for i in 450:
  await physics_frame
  if arena._gameplay_active and arena.enemies.mobs.size()==3:break
 assert(arena._gameplay_active and arena.enemies.mobs.size()==3)
 var samples:Dictionary={"leather":0,"medium":0,"heavy":0}
 for mob in arena.enemies.mobs:
  var enemy_visual:Node3D=mob.body.get_node("CharacterVisual") as Node3D
  if _count(enemy_visual,LEATHER.ROOT_NAME)>0:samples["leather"]+=1
  if _count(enemy_visual,OUTFITS.ROOT_PREFIX+"chain_shirt_")>0:samples["medium"]+=1
  if _count(enemy_visual,OUTFITS.ROOT_PREFIX+"chain_mail_")>0:samples["heavy"]+=1
 assert(samples=={"leather":1,"medium":1,"heavy":1},"Arena should show 3 distinct armor samples")
 print("OUTFIT_ARENA_V273_OK previews no stats; grants once; real Cleric robe WIS+2 / spell DC / War Priest; armor AC; 3 enemy samples")
 arena.queue_free()
 await process_frame
 quit(0)
