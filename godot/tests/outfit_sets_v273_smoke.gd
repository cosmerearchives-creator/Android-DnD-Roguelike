extends SceneTree
const OUTFITS=preload("res://placeholder_outfits.gd")
const LEATHER=preload("res://placeholder_leather_armor.gd")
const WEARABLE=preload("res://player_equipment_visual.gd")
const ABILITIES=preload("res://equipment_ability_effects.gd")
const ARMOR=preload("res://armor_rules.gd")
const CLASS_CASTING=preload("res://class_spellcasting.gd")
const INVENTORY=preload("res://inventory_data.gd")
const REST=preload("res://rest_rules.gd")

func _initialize()->void:call_deferred("_run")
func _count(skeleton:Skeleton3D,key:String)->int:
 var result:int=0
 for child in skeleton.get_children():
  if child is BoneAttachment3D and child.name.begins_with(key):
   result+=1
 return result
func _visible_count(skeleton:Skeleton3D)->int:
 var result:int=0
 for child in skeleton.get_children():
  if child is BoneAttachment3D and child.visible:
   if child.name.begins_with(OUTFITS.ROOT_PREFIX) or child.name.begins_with(LEATHER.ROOT_NAME):result+=1
 return result
func _run()->void:
 var verified:int=0
 for source_name in ["female_topology_quad.glb","male_topology_quad.glb","female_no_race_base.glb","male_no_race_base.glb"]:
  var scene:PackedScene=load("res://assets/"+source_name) as PackedScene
  assert(scene!=null,"Missing supplied original source "+source_name)
  var model:Node3D=scene.instantiate()
  root.add_child(model)
  await process_frame
  var check:Dictionary=LEATHER.validate_skeleton(model)
  assert(check.get("ok",false),"STOP rig mismatch "+str(check.get("reason","")))
  var rig:Skeleton3D=check["skeleton"]
  var before:Array=[]
  for i in rig.get_bone_count():
   before.append([rig.get_bone_name(i),rig.get_bone_parent(i),rig.get_bone_rest(i)])
  for id in ["chain_shirt","chain_mail","robe_of_wisdom"]:
   WEARABLE.apply_item(model,id)
   var expected:int=8 if id=="chain_shirt" else 10
   assert(_count(rig,OUTFITS.ROOT_PREFIX+id+"_")==expected, "Missing "+id+" attachments")
   assert(_visible_count(rig)==expected,"Invisible or leaked other outfit "+id)
   for child in rig.get_children():
    if child is BoneAttachment3D and child.name.begins_with(OUTFITS.ROOT_PREFIX+id+"_"):
     assert(child.bone_idx>=0 and child.bone_idx<rig.get_bone_count())
     var visual:MeshInstance3D=child.get_child(0) as MeshInstance3D
     assert(visual!=null and visual.cast_shadow==GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)
     assert(visual.mesh is BoxMesh or visual.mesh is CylinderMesh)
   WEARABLE.apply_item(model,id)
   assert(_count(rig,OUTFITS.ROOT_PREFIX+id+"_")==expected,"Duplicate preview parts")
   verified+=1
  WEARABLE.apply_item(model,"leather_armor")
  assert(_visible_count(rig)==7,"Leather visual incompatible")
  WEARABLE.apply_item(model,"")
  assert(_visible_count(rig)==0,"Unequipped outfits remain visible")
  WEARABLE.apply_item(model,"robe_of_wisdom")
  assert(_visible_count(rig)==10,"Outfit could not be re-equipped")
  assert(rig.get_bone_count()==before.size(),"Original supplied bone map was modified")
  for i in rig.get_bone_count():
   assert(rig.get_bone_name(i)==before[i][0])
   assert(rig.get_bone_parent(i)==before[i][1])
   assert(rig.get_bone_rest(i)==before[i][2])
  model.queue_free()
  await process_frame
 print("OUTFIT_RIG_V273_OK verified=",verified," original supplied 28/66/82 bone maps unchanged")
 var original:Dictionary={"STR":10,"DEX":14,"CON":12,"INT":10,"WIS":14,"CHA":10}
 var magic:Dictionary=ABILITIES.adjusted_scores(original,ABILITIES.ROBE_ID)
 assert(magic["WIS"]==16 and original["WIS"]==14)
 assert(CLASS_CASTING.casting_modifier("Cleric",magic)==CLASS_CASTING.casting_modifier("Cleric",original)+1)
 assert(CLASS_CASTING.attack_bonus("Cleric",magic)==CLASS_CASTING.attack_bonus("Cleric",original)+1)
 assert(CLASS_CASTING.save_dc("Cleric",magic)==CLASS_CASTING.save_dc("Cleric",original)+1)
 assert(CLASS_CASTING.SPELLS.prepare_limit("Cleric",int(magic["WIS"]))==CLASS_CASTING.SPELLS.prepare_limit("Cleric",14)+1)
 assert(CLASS_CASTING.attack_bonus("Wizard",magic)==CLASS_CASTING.attack_bonus("Wizard",original))
 assert(ABILITIES.adjusted_scores(magic,"")["WIS"]==16,"Source must come from base; no repeated bonus stacking")
 assert(ABILITIES.adjusted_scores(original,"")["WIS"]==14)
 assert(ARMOR.data(ABILITIES.ROBE_ID).is_empty(),"Magic robe must remain unarmored")
 assert(ARMOR.proficient(ABILITIES.ROBE_ID,false,"Cleric"))
 assert(ARMOR.ac("chain_shirt",false,14)==15)
 assert(ARMOR.ac("chain_mail",false,14)==16)
 assert(ARMOR.ac(ABILITIES.ROBE_ID,false,14)==12)
 assert(ARMOR.heavy_speed_penalty("chain_mail",10,"Human")==10)
 assert(ARMOR.heavy_speed_penalty("chain_shirt",10,"Human")==0)
 var pool:Dictionary=REST.new_state("Cleric",1)
 CLASS_CASTING.register_resources("Cleric",original,pool)
 assert(int(pool["resources"][CLASS_CASTING.WAR_PRIEST]["max"])==2)
 REST.spend_resource(pool,CLASS_CASTING.WAR_PRIEST)
 CLASS_CASTING.register_resources("Cleric",magic,pool)
 assert(int(pool["resources"][CLASS_CASTING.WAR_PRIEST]["max"])==3)
 assert(int(pool["resources"][CLASS_CASTING.WAR_PRIEST]["remaining"])==1,"Robe must not refill War Priest")
 var inv=INVENTORY.new()
 for id in ["chain_shirt","chain_mail","robe_of_wisdom"]:
  assert(inv.add_item(id))
  assert(inv.compatible(id,"Body"))
 assert(inv.set_slot("Body","robe_of_wisdom"))
 assert(INVENTORY.new().equipped_id("Body")=="robe_of_wisdom")
 assert(inv.set_slot("Body","chain_shirt"))
 assert(inv.set_slot("Body","chain_mail"))
 assert(inv.set_slot("Body",""))
 print("OUTFIT_WISDOM_V273_OK +2 WIS, attack/DC/preparation, no stacking/persistent stat mutation, normal armor rules, inventory")
 quit(0)
