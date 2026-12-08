extends SceneTree
const SIGNATURE=preload("res://origin_signature_equipment.gd")
func _initialize()->void:call_deferred("_run")
func _run()->void:
    var packed:=load("res://assets/origin_preview_local/unknown_sea_elf_source.glb") as PackedScene
    if packed==null:
        printerr("ARTIFICER_RETARGET_FAIL missing avatar")
        quit(1)
        return
    var actor:=packed.instantiate() as Node3D
    root.add_child(actor)
    var success:bool=SIGNATURE.install_artificer_attack(actor)
    var anim:=actor.find_child("AnimationPlayer",true,false) as AnimationPlayer
    var clip:Animation=anim.get_animation("signature_attack/CannonShot") if success else null
    if not success or clip==null or clip.get_track_count()<40:
        printerr("ARTIFICER_RETARGET_FAIL ",success," tracks=",clip.get_track_count() if clip!=null else 0)
        quit(1)
        return
    anim.play("signature_attack/CannonShot")
    await process_frame
    print("ARTIFICER_RETARGET_PASS tracks=",clip.get_track_count()," length=",clip.length)
    quit(0)
