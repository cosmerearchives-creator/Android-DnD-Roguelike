extends RefCounted
## Original unrigged character weapons, mounted to the original 28-bone assets.
## No skeleton or character animation replacement. No custom damage bonuses.
const PATHS={
    "voidreaver_greatsword":"res://assets/final_character_weapons/voidreaver_greatsword.glb",
    "azuremoon_bow":"res://assets/final_character_weapons/azuremoon_bow.glb",
    "sunforged_scepter":"res://assets/final_character_weapons/sunforged_scepter.glb",
    "sunforged_aegis":"res://assets/final_character_weapons/sunforged_aegis.glb",
    "azure_starforged_cannon":"res://assets/final_character_weapons/azure_starforged_cannon.glb"
}
const ASSIGNMENTS={
    "unknown_aasimar":{"Main Hand":"voidreaver_greatsword"},
    "unknown_sea_elf_archer":{"Main Hand":"azuremoon_bow"},
    "unknown_tiefling":{"Main Hand":"sunforged_scepter","Off Hand":"sunforged_aegis"},
    "unknown_sea_elf":{"Main Hand":"azure_starforged_cannon"}
}
static func install_artificer_attack(model:Node3D)->bool:
    # Retarget a user-supplied original bow/crossbow clip onto the original
    # Artificer 28-bone rig without changing either source skeleton or source clip.
    # The replacement Artificer carries its own baked cannon clip.
    var own_player:=model.find_child("AnimationPlayer",true,false) as AnimationPlayer
    if own_player!=null and own_player.has_animation("signature_attack/CannonShot"):return true
    var reference:PackedScene=load("res://assets/origin_preview_local/unknown_sea_elf_male_archer_source.glb") as PackedScene
    if reference==null:return false
    var archer:Node3D=reference.instantiate() as Node3D
    if archer==null:return false
    var source:Skeleton3D=archer.find_child("Skeleton3D",true,false) as Skeleton3D
    var destination:Skeleton3D=model.find_child("Skeleton3D",true,false) as Skeleton3D
    var source_player:AnimationPlayer=archer.find_child("AnimationPlayer",true,false) as AnimationPlayer
    var player:AnimationPlayer=model.find_child("AnimationPlayer",true,false) as AnimationPlayer
    if source==null or destination==null or source_player==null or player==null:
        archer.free()
        return false
    if source.get_bone_count()!=28 or destination.get_bone_count()!=28 or not source_player.has_animation("hand_crossbow"):
        archer.free()
        return false
    var transfer=preload("res://origin_idle_retarget.gd")
    var original:Animation=source_player.get_animation("hand_crossbow")
    var audit:Dictionary=transfer.audit(source,destination,original)
    if not (audit.get("unmapped_track_bones",[]) as Array).is_empty() or int(audit.get("mapped_bones",0))<20:
        archer.free()
        return false
    var adapted:Animation=transfer.build(source,destination,original)
    adapted.loop_mode=Animation.LOOP_NONE
    var library:=AnimationLibrary.new()
    library.add_animation("CannonShot",adapted)
    if player.has_animation_library("signature_attack"):player.remove_animation_library("signature_attack")
    var result:Error=player.add_animation_library("signature_attack",library)
    archer.free()
    return result==OK

static func items_for(origin:String)->Dictionary:
    return (ASSIGNMENTS.get(origin,{}) as Dictionary).duplicate(true)
static func _bounds(node:Node3D,parent:Transform3D,acc:Dictionary)->void:
    var t:Transform3D=parent*node.transform
    if node is MeshInstance3D and node.mesh!=null:
        var aabb:AABB=node.get_aabb()
        for i in range(8):
            var p:Vector3=t*aabb.get_endpoint(i)
            if not bool(acc.get("found",false)):
                acc["bounds"]=AABB(p,Vector3.ZERO)
                acc["found"]=true
            else:acc["bounds"]=(acc["bounds"] as AABB).expand(p)
    for child in node.get_children():
        if child is Node3D:_bounds(child,t,acc)
static func attach(model:Node3D,origin:String,slot:String,item:String)->bool:
    if model==null:return false
    # The custom Aasimar Paladin holds her sword in the model itself; mounting
    # the old greatsword would put a second blade in her hand.
    if model.has_meta("holds_sword") and slot=="Main Hand":return true
    # The replacement Tiefling Cleric carries her mace and shield in the model.
    if model.has_meta("holds_gear"):return true
    var name:String="OriginSignature"+slot.replace(" ","")
    var old=model.find_child(name,true,false)
    if old!=null:
        old.get_parent().remove_child(old)
        old.queue_free()
    if item=="":return true
    # An ordinary weapon or shield has no model of its own: the hero keeps their usual one in hand.
    var usual:String=str(items_for(origin).get(slot,""))
    if usual=="":return true
    item=usual
    var path:String=str(PATHS.get(item,""))
    if path=="" or not ResourceLoader.exists(path):return false
    var rig:=model.find_child("Skeleton3D",true,false) as Skeleton3D
    if rig==null or rig.get_bone_count()!=28:return false
    var bone:String="mixamorig_LeftHand" if slot=="Off Hand" else "mixamorig_RightHand"
    var index:int=rig.find_bone(bone)
    if index<0:return false
    var packed:=load(path) as PackedScene
    if packed==null:return false
    var source:=packed.instantiate() as Node3D
    if source==null:return false
    var acc:Dictionary={"found":false}
    _bounds(source,Transform3D.IDENTITY,acc)
    if not bool(acc.found):
        source.free()
        return false
    var bounds:AABB=acc.bounds
    var size:Vector3=bounds.size
    var longest:float=maxf(size.x,maxf(size.y,size.z))
    if longest<0.00001:
        source.free()
        return false
    var attachment:=BoneAttachment3D.new()
    attachment.name=name
    attachment.bone_idx=index
    rig.add_child(attachment)
    var pivot:=Node3D.new()
    pivot.name="WeaponFitOffset"
    attachment.add_child(pivot)
    pivot.add_child(source)
    source.name="SourceWeapon"
    var target:float=1.38 if item=="voidreaver_greatsword" else 1.1 if item=="azuremoon_bow" else 0.85 if item=="sunforged_scepter" else 0.65 if item=="sunforged_aegis" else 0.80
    var rot:=Basis.IDENTITY
    if size.x>size.y and size.x>size.z:rot=Basis(Vector3.FORWARD,PI*0.5)
    elif size.z>size.y and size.z>size.x:rot=Basis(Vector3.RIGHT,-PI*0.5)
    var lower:=Vector3(INF,INF,INF)
    var upper:=Vector3(-INF,-INF,-INF)
    for i in range(8):
        var v:Vector3=rot*bounds.get_endpoint(i)
        lower=lower.min(v)
        upper=upper.max(v)
    var factor:float=target/longest
    source.basis=rot.scaled(Vector3.ONE*factor)
    source.position=-Vector3((upper.x+lower.x)*0.5,lower.y,(upper.z+lower.z)*0.5)*factor
    pivot.position=Vector3(0,0,0)
    attachment.set_meta("signature_item",item)
    attachment.set_meta("signature_slot",slot)
    return true
static func sync(model:Node3D,origin:String,equipment:Dictionary)->bool:
    if not ASSIGNMENTS.has(origin):return true
    for slot in ["Main Hand","Off Hand"]:
        var item:String=str(equipment.get(slot,""))
        if not attach(model,origin,slot,item):return false
    return true
