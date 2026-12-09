extends SceneTree
## Exact skeleton, full bone map, source-animation, signature weapon, and new-art gate.
const SOURCE:PackedScene=preload("res://assets/origin_preview_local/unknown_aasimar_source.glb")
const DUSK:PackedScene=preload("res://assets/origin_preview_local/unknown_aasimar_duskbound.glb")
const ROSTER=preload("res://hub_party_roster.gd")
const EQUIP=preload("res://gnome_staff_equipment.gd")
const WEAPON=preload("res://origin_signature_equipment.gd")
# Creator script needs project autoload singletons; verify its roster via a full scene smoke.

func _initialize()->void:
    call_deferred("_run")

func _fail(reason:String)->void:
    push_error("DUSKBOUND_AASIMAR_FAIL "+reason)
    quit(1)

func _run()->void:
    var original:Node3D=SOURCE.instantiate()
    var new_hero:Node3D=DUSK.instantiate()
    root.add_child(original)
    root.add_child(new_hero)
    var a:=original.find_child("Skeleton3D",true,false) as Skeleton3D
    var b:=new_hero.find_child("Skeleton3D",true,false) as Skeleton3D
    var aa:=original.find_child("AnimationPlayer",true,false) as AnimationPlayer
    var ba:=new_hero.find_child("AnimationPlayer",true,false) as AnimationPlayer
    if a==null or b==null or aa==null or ba==null:_fail("Rig/AnimationPlayer missing");return
    if a.get_bone_count()!=28 or b.get_bone_count()!=28:_fail("supplied 28-bone rig changed");return
    for i in range(28):
        if a.get_bone_name(i)!=b.get_bone_name(i):_fail("name mismatch "+str(i));return
        if a.get_bone_parent(i)!=b.get_bone_parent(i):_fail("parent mismatch "+str(i));return
        if not a.get_bone_rest(i).is_equal_approx(b.get_bone_rest(i)):_fail("rest mismatch "+str(i));return
    var required:=["Running","Walking","Axe_Spin_Attack","Double_Combo_Attack","Right_Hand_Sword_Slash"]
    for clip in required:
        if not aa.has_animation(clip) or not ba.has_animation(clip):_fail("original clip missing "+clip);return
        var before:Animation=aa.get_animation(clip)
        var after:Animation=ba.get_animation(clip)
        print("DUSK_CLIP_COMPARE ",clip," original_len=",before.length," new_len=",after.length," original_tracks=",before.get_track_count()," new_tracks=",after.get_track_count())
        if clip=="Running":
            var actual_paths:Array=[]
            for j in range(after.get_track_count()):actual_paths.append(str(after.track_get_path(j)))
            for j in range(before.get_track_count()):
                var name:String=str(before.track_get_path(j))
                if not actual_paths.has(name):print("DUSK_MISSING_TRACK ",name)
        if absf(before.length-after.length)>0.0001 or before.get_track_count()!=after.get_track_count():_fail("animation altered "+clip);return
    if EQUIP.asset_for_origin("unknown_aasimar")!="res://assets/origin_preview_local/unknown_aasimar_duskbound.glb":_fail("gameplay/model mapping");return
    if str(ROSTER.entry("unknown_aasimar").get("asset",""))!=EQUIP.asset_for_origin("unknown_aasimar"):_fail("hub mapping");return
    # Character selection linkage validated by origin scene smoke test.
    var geometry:=new_hero.find_child("model",true,false) as MeshInstance3D
    if geometry==null or geometry.mesh==null:_fail("new character mesh missing");return
    var triangles:int=0
    for surface in range(geometry.mesh.get_surface_count()):
        var arrays:Array=geometry.mesh.surface_get_arrays(surface)
        triangles+=(arrays[Mesh.ARRAY_INDEX] as PackedInt32Array).size()/3
        var material:=geometry.mesh.surface_get_material(surface) as StandardMaterial3D
        if material==null:_fail("new art material missing");return
        if material.albedo_texture!=null:_fail("source texture reused");return
    if triangles<1800 or triangles>5000:_fail("generated art polygon budget");return
    var equipment:Dictionary={"Main Hand":"voidreaver_greatsword","Off Hand":""}
    if not WEAPON.sync(new_hero,"unknown_aasimar",equipment):_fail("new original-art sword attachment failed");return
    if new_hero.find_child("OriginSignatureMainHand",true,false)==null:_fail("sword attachment absent");return
    ba.play("Right_Hand_Sword_Slash")
    ba.advance(0.3)
    if ba.current_animation!="Right_Hand_Sword_Slash":_fail("sword slash playback failed");return
    ba.play("Walking")
    ba.advance(0.2)
    if ba.current_animation!="Walking":_fail("walk playback failed");return
    print("DUSKBOUND_AASIMAR_VISUAL_PASS bones=28 all_original_names_parents_rests; clips=5; new_triangles=",triangles,"; source_textures=0; sword_attached=true; walking_and_slash=true")
    quit(0)
