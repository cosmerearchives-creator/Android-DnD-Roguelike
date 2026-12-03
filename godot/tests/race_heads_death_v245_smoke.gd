extends SceneTree
## User-authored master sheet race, rigid head attachments, fur and death rig checks.
const RULES=preload("res://race_head_rules.gd")
const APPEARANCE=preload("res://character_appearance.gd")
const RACES=preload("res://race_catalog.gd")
const WEAR=preload("res://player_equipment_visual.gd")
const DEATH=preload("res://humanoid_death_animation.gd")
var failures:Array[String]=[]
var checked:int=0
var rng:=RandomNumberGenerator.new()

func check(condition:bool,issue:String)->void:
    if not condition:
        failures.append(issue)
        push_error(issue)

func _initialize()->void:
    call_deferred("_run")

func _run() -> void:
    rng.seed=245
    var female_scene:=load(WEAR.asset("female_leather_trial")) as PackedScene
    var male_scene:=load(WEAR.asset("male_no_race")) as PackedScene
    check(female_scene!=null and male_scene!=null,"Core humanoid bodies failed to import")
    if not failures.is_empty():
        quit(1)
        return
    for profile in RULES.HEAD_OPTIONS.keys():
        var possibilities:Array=RULES.HEAD_OPTIONS[profile]
        for family in possibilities:
            for gender in ["Female","Male"]:
                var appearance:Dictionary={
                    "race":profile, "gender":gender, "head_family":family,
                    "head":0, "ears":0, "hair":0, "beard":0,
                    "skin_color":Color("#968773"), "skin_slot":0,
                    "fur_enabled":true, "fur_color":Color("#ff0000")
                }
                RULES.enforce(appearance)
                check(str(appearance.head_family)==str(family),profile+"/"+gender+" wrong head")
                var palette:Array=RULES.fur_palette(str(profile),str(family))
                check(bool(appearance.fur_enabled)==not palette.is_empty(),profile+"/"+gender+" wrong fur")
                if not palette.is_empty():
                    check(palette.has("#"+(appearance.fur_color as Color).to_html(false).to_upper()),profile+"/"+gender+" wrong fur tone")
                var path:String=RULES.textured_asset_for(appearance)
                check(ResourceLoader.exists(path),profile+"/"+gender+" missing "+path)
                if not ResourceLoader.exists(path):continue
                var character=(female_scene if gender=="Female" else male_scene).instantiate() as Node3D
                root.add_child(character)
                var original=character.find_child("Mesh0",true,false) as MeshInstance3D
                var saved:Mesh=original.mesh if original else null
                APPEARANCE.apply(character,appearance)
                var attachment:=character.find_child("ModularAppearance",true,false)
                var head:=attachment.get_node_or_null("Head") as Node3D if attachment else null
                check(head!=null,profile+"/"+gender+" not attached")
                check(head==null or str(head.get_meta("appearance_asset_path",""))==path,profile+"/"+gender+" wrong asset attached")
                check(attachment!=null and attachment.get_node_or_null("Ears")==null,profile+"/"+gender+" duplicate ears")
                check(original!=null and original.mesh!=saved,profile+"/"+gender+" did not remove old skull")
                checked+=1
                character.free()
    for gender in ["Female","Male"]:
        var character=(female_scene if gender=="Female" else male_scene).instantiate() as Node3D
        var before:int=_count_meshes(character)
        var animation:=DEATH.attach(character)
        check(APPEARANCE._skeleton(character).get_bone_count()==28,gender+" changed the supplied rig")
        check(animation!=null,gender+" death rig rejected")
        if animation!=null:
            check(animation.has_animation(DEATH.NAME),gender+" death clip missing")
            var clip:=animation.get_animation(DEATH.NAME)
            check(clip.get_track_count()>=20,gender+" death tracks missing")
            check(clip.loop_mode==Animation.LOOP_NONE,gender+" death loops")
            check(DEATH.play(character),gender+" death playback failed")
        check(before==_count_meshes(character),gender+" source death mesh added to game")
        character.free()
    print("RACE HEADS / FUR / DEATH smoke: ",checked," profiles checked; failures=",failures.size())
    for failure in failures:print("FAIL: ",failure)
    quit(0 if failures.is_empty() else 1)

func _count_meshes(node:Node)->int:
    var result:int=1 if node is MeshInstance3D else 0
    for child in node.get_children():result+=_count_meshes(child)
    return result
