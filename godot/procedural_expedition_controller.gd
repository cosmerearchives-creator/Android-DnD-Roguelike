extends Node
## Optional procedural graphics sandbox. Never mutates bounty/Essence state.
const HUB:="res://world_hub.tscn"
const STORY:=preload("res://story_progress.gd")
const PROGRESSION:=preload("res://progression_rules.gd")
## How long a fallen adventurer lies there before being brought home.
const DEATH_SECONDS:=3.0
var death_left:float=-1.0
const FPS_SETTINGS=preload("res://fps_counter_settings.gd")
var game:Node3D
var overlay:CanvasLayer
var exit_button:Button
var tour_button:Button
var last_portal_local:Variant=null
const LANDMARKS=preload("res://procedural_expedition_landmarks.gd")
var info_label:Label
var fps_label:Label
var tour_index:int=-1
const TOUR_STOPS=[
    {"name":"Moon Arch","at":Vector2(61,-59),"yaw":0.0},
    {"name":"Ruined Observatory","at":Vector2(-165,-132),"yaw":0.0},
    {"name":"Silver River","at":Vector2(130,10),"yaw":-1.15},
    {"name":"Thornspire Circle","at":Vector2(-224,267),"yaw":0.0},
    {"name":"Mistfall Sanctuary","at":Vector2(95,400),"yaw":0.0},
    {"name":"Stormglass Watchtower","at":Vector2(472,-463),"yaw":0.0},
    {"name":"Ancient Highland Citadel","at":Vector2(-555,552),"yaw":0.0},
    {"name":"Veiled Silver Falls","at":Vector2(161,695),"yaw":0.0},
    {"name":"Return Gateway","at":Vector2(0,16),"yaw":0.0}
]
var transitioning:bool=false
var ticks:float=0.0

func _ready()->void:
    game=get_parent()
    overlay=CanvasLayer.new()
    overlay.layer=18
    add_child(overlay)
    exit_button=Button.new()
    exit_button.name="ExpeditionReturnHub"
    exit_button.text="Return to Hub"
    exit_button.anchor_left=1.0
    exit_button.anchor_right=1.0
    exit_button.offset_left=-240.0
    exit_button.offset_right=-16.0
    exit_button.offset_top=90.0 if not game.pc_mode else 18.0
    exit_button.offset_bottom=137.0 if not game.pc_mode else 65.0
    exit_button.pressed.connect(return_to_hub)
    overlay.add_child(exit_button)
    tour_button=Button.new()
    tour_button.name="ExpeditionNextLandmark"
    tour_button.text="Tour Landmarks"
    tour_button.anchor_left=1.0
    tour_button.anchor_right=1.0
    tour_button.offset_left=-240.0
    tour_button.offset_right=-16.0
    tour_button.offset_top=146.0 if not game.pc_mode else 73.0
    tour_button.offset_bottom=193.0 if not game.pc_mode else 120.0
    tour_button.pressed.connect(visit_next_landmark)
    overlay.add_child(tour_button)
    info_label=Label.new()
    info_label.name="ProceduralWorldDiagnostics"
    info_label.anchor_left=0.5
    info_label.anchor_right=0.5
    info_label.offset_left=-290.0
    info_label.offset_right=290.0
    info_label.offset_top=68.0
    info_label.offset_bottom=104.0
    info_label.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
    info_label.add_theme_font_size_override("font_size",14)
    info_label.add_theme_color_override("font_color",Color("#d6eee0"))
    info_label.text="ECLIPSED WILDS | 2 km generated world"
    overlay.add_child(info_label)
    fps_label=Label.new()
    fps_label.name="ExpeditionFpsCounter"
    fps_label.anchor_left=0.5
    fps_label.anchor_right=0.5
    fps_label.offset_left=-290.0
    fps_label.offset_right=290.0
    fps_label.offset_top=105.0
    fps_label.offset_bottom=132.0
    fps_label.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
    fps_label.add_theme_font_size_override("font_size",16)
    fps_label.add_theme_color_override("font_color",Color("#f0e2b3"))
    overlay.add_child(fps_label)
    sync_fps_visibility()
    set_process(true)

func refresh_diagnostics()->void:
    if not is_instance_valid(game.procedural_expedition):return
    var at:Vector3=game.player.global_position
    var report:Dictionary=game.procedural_expedition.report()
    info_label.text="ECLIPSED WILDS  |  %d / 2048 m   |   %d / %d terrain chunks   |   3D grass %s" % [
        roundi(Vector2(at.x,at.z).length()),int(report.resident_chunks),
        int(report.selected_terrain_chunks),"ON" if bool(report.grass_enabled) else "OFF"]

func sync_fps_visibility()->void:
    if is_instance_valid(fps_label):
        fps_label.visible=FPS_SETTINGS.enabled()
        # Retain legacy visibility state for existing settings/tests; LITE uses
        # its unified 15-second statistics overlay in both hub and expedition.
        fps_label.modulate.a=0.0

func interact()->bool:
    if transitioning or not is_instance_valid(game.player):return false
    if preload("res://wilds_encounters.gd").interact(game):return true
    var pos:Vector3=game.player.global_position
    if Vector2(pos.x,pos.z).length()>8.5:return false
    game._show_combat_notice("The portal is open to the hub. Walk through it to return.")
    return true

## Walking through the always-open return portal sends the player home.
func _check_portal_crossing()->void:
    var portal:Node3D=null
    if is_instance_valid(game.procedural_expedition):
        portal=game.procedural_expedition.get_node_or_null("ReturnPortal") as Node3D
    if portal==null:
        last_portal_local=null
        return
    var now:Vector3=portal.to_local(game.player.global_position)
    if last_portal_local!=null and LANDMARKS.crossed_portal(last_portal_local,now):
        last_portal_local=null
        return_to_hub()
        return
    last_portal_local=now if Vector2(now.x,now.z).length()<8.0 else null

func visit_next_landmark()->void:
    if transitioning or not is_instance_valid(game.player):return
    tour_index=(tour_index+1)%TOUR_STOPS.size()
    var entry:Dictionary=TOUR_STOPS[tour_index]
    var at:Vector2=entry.at
    var height:float=preload("res://procedural_expedition_data.gd").height_at(at.x,at.y)
    game.player.global_position=Vector3(at.x,height+0.8,at.y)
    game.player.velocity=Vector3.ZERO
    game.camera_yaw=float(entry.yaw)
    game.camera_pitch=deg_to_rad(11.0)
    game.procedural_expedition._update_chunk_queue(true)
    game.procedural_expedition._update_landmarks()
    game.player_camera.update_camera()
    game._show_combat_notice("Eclipsed Wilds viewpoint: "+str(entry.name))

func return_to_hub()->void:
    if transitioning:return
    transitioning=true
    game.get_tree().paused=false
    game.stick=Vector2.ZERO
    game._persist_world_clock()
    if game.player_hp<=0:_recover_fallen()
    else:
        game._persist_rest_state()
        game._save_combat_status()
        STORY.clear_entry_snapshot()
    ForestLoading.transition_to_scene(HUB,"Returning from Eclipsed Wilds")
    if not ForestLoading.loading_scene_target==HUB:
        transitioning=false

## Death undoes the trip for the character: health and spell uses go back to what they were at
## the portal, as in the other dungeons.
func _recover_fallen()->void:
    var owner:String=game._combat_owner_key()
    var healthy:int=STORY.snapshot_health(owner)
    if healthy>0 and STORY.restore_entry(owner):
        # Reload what was restored, so nothing saved on the way out overwrites it.
        game._load_combat_status()
        game.rest_state=game.REST.load_state(owner,game._hero_class,1,game.REST.SAVE_PATH,game.world_clock.elapsed)
        PROGRESSION.fit_rest_state(game.rest_state,game._hero_class,int(game.player_character.get("level",1)))
        game.player_hp=PROGRESSION.carry_hp(game,healthy,PROGRESSION.entry_level(owner))
    else:
        game.player_hp=game._effective_player_max_hp()
    game._saved_player_hp=game.player_hp
    game._save_combat_status()
    game._persist_rest_state()
    STORY.clear_entry_snapshot()

func _process(delta:float)->void:
    if not is_instance_valid(game.player):return
    if not transitioning and game.player_hp<=0:
        if death_left<0.0:death_left=DEATH_SECONDS
        death_left=maxf(0.0,death_left-delta)
        info_label.text="Defeated - returning to the hub in %d" % ceili(death_left)
        if death_left==0.0:return_to_hub()
        return
    if not transitioning:_check_portal_crossing()
    exit_button.disabled=transitioning
    tour_button.disabled=transitioning
    ticks+=delta
    if ticks<1.2:return
    ticks=0.0
    if not is_instance_valid(game.procedural_expedition):return
    sync_fps_visibility()
    if fps_label.visible:fps_label.text="FPS: %d" % Engine.get_frames_per_second()
    refresh_diagnostics()
