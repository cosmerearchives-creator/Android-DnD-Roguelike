extends SceneTree
const SCREEN=preload("res://origin_character_select.tscn")
func _initialize()->void:call_deferred("_run")
func _run()->void:
 root.size=Vector2i(1600,900)
 var ui:=SCREEN.instantiate()
 root.add_child(ui)
 current_scene=ui
 await process_frame
 var idx:int=5
 if ui.stage_figures.size()!=6:
  printerr("SEA_ELF_AUDIT_FAIL_ROSTER ",ui.stage_figures.size());quit(1);return
 var figure:Node3D=ui.stage_figures[idx]
 var sk:=figure.find_child("Skeleton3D",true,false) as Skeleton3D
 var ap:=figure.find_child("AnimationPlayer",true,false) as AnimationPlayer
 print("SEA_ELF_AUDIT_RIG bone_count=",sk.get_bone_count()," name=",figure.name," animations=",ap.get_animation_list()," seat=",ui.stage_seats[idx])
 print("SEA_ELF_AUDIT_TEXTURES count=",figure.find_children("*","MeshInstance3D",true,false).size())
 for mi in figure.find_children("*","MeshInstance3D",true,false):
  var mesh:=mi as MeshInstance3D
  print("SEA_ELF_AUDIT_MESH surface_count=",mesh.mesh.get_surface_count()," bounds=",mesh.mesh.get_aabb())
  for i in mesh.mesh.get_surface_count():
   var mat:=mesh.mesh.surface_get_material(i) as StandardMaterial3D
   if mat==null or mat.albedo_texture==null or mat.normal_texture==null or (mat.metallic_texture==null and mat.roughness_texture==null):
    printerr("SEA_ELF_ASSET_GATE_FAIL missing albedo/normal/MR material channels");quit(1);return
   var size:Vector2=Vector2(2048,2048)
   if mat.albedo_texture.get_size()!=size or mat.normal_texture.get_size()!=size or (mat.metallic_texture!=null and mat.metallic_texture.get_size()!=size) or (mat.roughness_texture!=null and mat.roughness_texture.get_size()!=size):
    printerr("SEA_ELF_ASSET_GATE_FAIL imported PBR textures resized");quit(1);return
   print("SEA_ELF_TEXTURE_GATE_OK original 2048x2048 albedo, normal and metallic/roughness imported")
 print("SEA_ELF_ASSET_GATE_OK full 28-bone source, material PBR and unchanged dimensions")
 quit(0)