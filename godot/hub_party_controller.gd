extends Node
## Runtime hub companions. Only one character is controlled; each of the other
## five has a designated in-world location. Heavy source models stream on phone.
const ROSTER=preload("res://hub_party_roster.gd")
const BANK=preload("res://hub_essence_bank.gd")
const LAYOUT=preload("res://hub_layout.gd")
const TALK=preload("res://talk_box.gd")
const IDLE=preload("res://origin_idle_retarget.gd")
const IDLE_REFERENCE="res://assets/origin_preview_local/unknown_shifter_source.glb"
const NEAR_RADIUS:float=2.7
const MOBILE_LOAD_RADIUS:float=20.0
const MOBILE_RELEASE_RADIUS:float=25.0
var game:Node3D
var active_id:String=""
var companions:Dictionary={}
var moving_home:Dictionary={}
var _elapsed:float=0.0
## The companion whose model is being read in the background, on phones.
var _loading_id:String=""
var hint:Button
var friend_outline:MeshInstance3D
var _highlighted_id:String=""

func _ready()->void:
    game=get_parent()
func setup()->void:
    if not game.hub_mode:return
    ROSTER.initialize()
    var bank:Dictionary=BANK.grant_starters()
    active_id=ROSTER.active()
    game.INVENTORY.set_active_character(active_id,game._hero_class,
        str(game.player_character.get("race","")),str(game.player_character.get("subrace","")))
    var from_wilds:int=preload("res://wilds_loot.gd").settle()
    if from_wilds>0:
        bank=BANK.read()
        game._show_combat_notice.call_deferred("Your finds from the Wilds became %.2f Essence" % (float(from_wilds)/100.0))
    var layer:=CanvasLayer.new()
    layer.name="HubPartyInteractionLayer"
    game.add_child(layer)
    hint=Button.new()
    hint.name="SwitchHero"
    hint.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
    hint.position=Vector2(-160,-97)
    hint.size=Vector2(320,48)
    hint.add_theme_font_size_override("font_size",19)
    hint.pressed.connect(interact)
    hint.hide()
    layer.add_child(hint)
    var bank_label:=Label.new()
    bank_label.name="SharedEssenceBalance"
    bank_label.text=_status_line()
    bank_label.position=Vector2(26,18)
    bank_label.add_theme_font_size_override("font_size",20)
    bank_label.add_theme_color_override("font_color",Color("#e5cc90"))
    layer.add_child(bank_label)
    print("HUB_PARTY_INITIALIZED active=",active_id," essence=",float(int(bank.get("essence_cp",0)))/100.0)
    set_process(true)
func _spawn(id:String)->void:
    if id==active_id or companions.has(id):return
    var row:Dictionary=ROSTER.entry(id)
    if row.is_empty():return
    var asset:String=str(row.asset)
    var source:PackedScene=load(asset) as PackedScene
    if source==null:
        push_error("HUB_PARTY_ASSET_GATE: missing "+id)
        return
    var actor:Node3D=source.instantiate() as Node3D
    if actor==null:return
    actor.name="Companion_"+id
    actor.set_meta("hub_party_id",id)
    actor.transform=LAYOUT.hero(id)
    var skeleton:=actor.find_child("Skeleton3D",true,false) as Skeleton3D
    var animation:=actor.find_child("AnimationPlayer",true,false) as AnimationPlayer
    if skeleton==null or skeleton.get_bone_count()!=(57 if id=="unknown_gnome" else 52 if id=="unknown_aasimar" else 56 if id=="unknown_tiefling" else 65 if id=="unknown_sea_elf_archer" else 35 if id=="unknown_sea_elf" else 52 if id=="unknown_shifter" else 28) or animation==null:
        push_error("HUB_PARTY_ASSET_GATE: original 28-bone source mismatch "+id)
        actor.free()
        return
    game.hub_scenery.add_child(actor)
    var active_gear:Dictionary={}
    var inventory=game.INVENTORY.new()
    var ownership:Dictionary=inventory.party_equipped.get(id,{})
    for slot in ["Main Hand","Off Hand"]:active_gear[slot]=str(ownership.get(slot,""))
    if not preload("res://origin_signature_equipment.gd").sync(actor,id,active_gear):
        push_error("HUB_PARTY_ASSET_GATE: signature gear mismatch "+id)
        actor.queue_free()
        return
    # Her staff is part of her model; it is only put away if she unequipped it.
    if id=="unknown_gnome":
        preload("res://gnome_staff_equipment.gd").attach(actor,str(ownership.get("Main Hand","mindcrystal_staff"))=="mindcrystal_staff")
    if animation.has_animation("Idle_4"):
        _set_loop(animation,"Idle_4")
    else:
        var reference:Node3D=(load(IDLE_REFERENCE) as PackedScene).instantiate() as Node3D
        game.hub_scenery.add_child(reference)
        var report:Dictionary=IDLE.install(actor,reference)
        reference.free()
        if not bool(report.get("ok",false)) or not animation.has_animation("origin_retarget/Idle_4"):
            push_error("HUB_PARTY_ASSET_GATE: idle map mismatch "+id+" "+str(report))
            actor.queue_free()
            return
        for result in report.get("reports",[]):
            if not (result.get("unmapped_track_bones",[]) as Array).is_empty():
                push_error("HUB_PARTY_ASSET_GATE: unmapped idle bones for "+id)
                actor.queue_free()
                return
        _set_loop(animation,"origin_retarget/Idle_4")
    var label:=Label3D.new()
    label.text=str(row.name)
    label.font_size=28
    label.pixel_size=0.004
    label.billboard=BaseMaterial3D.BILLBOARD_ENABLED
    label.position=Vector3(0,2.15,0)
    label.no_depth_test=true
    actor.add_child(label)
    companions[id]=actor
    print("HUB_PARTY_NPC_READY ",id)
func _set_loop(animation:AnimationPlayer,clip:String)->void:
    if not animation.has_animation(clip):return
    var source:=animation.get_animation(clip)
    if source.loop_mode!=Animation.LOOP_LINEAR:
        var copy:Animation=source.duplicate(true)
        copy.loop_mode=Animation.LOOP_LINEAR
        var lib:=AnimationLibrary.new()
        lib.add_animation("PartyIdle",copy)
        animation.add_animation_library("hub_party_idle",lib)
        clip="hub_party_idle/PartyIdle"
    animation.play(clip)
func _set_motion(actor:Node3D,moving:bool)->void:
    var anim:=actor.find_child("AnimationPlayer",true,false) as AnimationPlayer
    if anim==null:return
    if moving and anim.has_animation("Walking"):
        if anim.current_animation!="Walking":anim.play("Walking")
    elif not moving:
        if anim.has_animation("hub_party_idle/PartyIdle"):
            if anim.current_animation!="hub_party_idle/PartyIdle":anim.play("hub_party_idle/PartyIdle")
        elif anim.has_animation("Idle_4"):
            if anim.current_animation!="Idle_4":anim.play("Idle_4")
        elif anim.has_animation("origin_retarget/Idle_4"):
            if anim.current_animation!="origin_retarget/Idle_4":anim.play("origin_retarget/Idle_4")
func nearby()->String:
    if not game.hub_mode or not is_instance_valid(game.player):return ""
    var nearest:String=""
    var best:float=NEAR_RADIUS
    for id in companions:
        if id==active_id:continue
        var actor:Node3D=companions[id]
        if not is_instance_valid(actor):continue
        var distance:float=Vector2(game.player.global_position.x-actor.global_position.x,
             game.player.global_position.z-actor.global_position.z).length()
        if distance<best:
            nearest=str(id)
            best=distance
    return nearest
func interact()->bool:
    var target:String=nearby()
    if target=="":return false
    if not ROSTER.is_set_up(target):return ask_first_time(target)
    return switch_to(target)

## The first time a character is taken over.
func ask_first_time(id:String)->bool:
    if game.get_tree().paused or is_instance_valid(game.inventory_panel) or game.player_hp<=0:return false
    var row:Dictionary=ROSTER.entry(id)
    game.stick=Vector2.ZERO
    return TALK.open(game,str(row.name),"You have not played this character before.\n\nUse the ready-made level 1 %s, or make your own choices for class, abilities and spells?" % str(row["class"]),[
        ["Use the default character",func():_switch_after_talk(id)],
        ["Customize the character",func():customize(id,"create")],
        ["Not now"]])!=null

func _switch_after_talk(id:String)->void:
    # The chat box is still closing; switching needs the game running again.
    (func():
        if not switch_to(id):return
        ROSTER.mark_set_up(id)
        # A ready-made character comes with the suggested spells, so nothing is left to choose.
        var spells:=preload("res://spell_loadout.gd")
        if spells.needs_choice(game):spells.store(game,spells.resolve(game._hero_class,game.player_character))).call_deferred()

## Opens the character screen for one character only. Leaving it without saving changes nothing.
func customize(id:String,how:String)->void:
    game._save_combat_status()
    game._persist_rest_state()
    save_current()
    preload("res://creation_request.gd").ask(id,how)
    (func():
        game.get_tree().paused=false
        ForestLoading.transition_to_scene("res://origin_character_select.tscn","Loading character creation")).call_deferred()
func switch_to(id:String)->bool:
    if not game.hub_mode or not is_instance_valid(game.player) or id!=nearby() or game.player_hp<=0:return false
    if is_instance_valid(game.inventory_panel) or game.get_tree().paused or game.menu_panel.visible:return false
    var target_actor:Node3D=companions.get(id)
    if not is_instance_valid(target_actor):return false

    var destination:Vector3=target_actor.global_position
    var old_id:String=active_id
    var current:Dictionary=ROSTER._read_hero()
    game._save_combat_status()
    game._persist_rest_state()
    ROSTER.save_hero(old_id,current,game.player_hp,game.player_temp_hp,
        int(game.player_character.get("level",1)))
    if not ROSTER.choose(id):return false
    var old_player:CharacterBody3D=game.player
    old_player.set_meta("hub_party_id",old_id)
    old_player.collision_layer=0
    old_player.collision_mask=0
    companions[old_id]=old_player
    moving_home[old_id]=true
    companions.erase(id)
    if is_instance_valid(friend_outline):
        friend_outline.visible=false
        if friend_outline.get_parent()==target_actor:target_actor.remove_child(friend_outline)
    target_actor.queue_free()
    active_id=id
    game.player_character=ROSTER.read_profile(id)
    # Character-specific spell/weapon states must not leak between heroes.
    game.shifter_shift={}
    game.monk_bonus_ready=false
    game.player_racial_profile=game.RACIAL_RULES.profile(str(game.player_character.get("race","")),
        str(game.player_character.get("subrace","")))
    game._hero_class=str(game.player_character.get("class","Fighter"))
    game._original_player_scores=game.player_character.get("scores",{}).duplicate(true)
    game.INVENTORY.set_active_character(id,game._hero_class,
        str(game.player_character.get("race","")),str(game.player_character.get("subrace","")))
    game.player_weapon_item=game.INVENTORY.new().equipped_id("Main Hand")
    preload("res://progression_rules.gd").apply(game)
    game.rest_state=game.REST.load_state(game._combat_owner_key(),game._hero_class,
        int(game.player_character.get("level",1)),game.REST.SAVE_PATH,game.world_clock.elapsed)
    preload("res://progression_rules.gd").fit_rest_state(game.rest_state,game._hero_class,
        int(game.player_character.get("level",1)))
    preload("res://progression_rules.gd").register_features(game)
    if game._is_shifter():preload("res://progression_rules.gd").register_shifting(game)
    game.player_conditions=[]
    game.player_concentration={}
    game.player_actions=game.ACTIONS.initial()
    game._saved_player_hp=-1
    game._load_combat_status()
    game.player_max_hp=game.CHAR_PROFILE.level_one_max_hp(game.player_character,game._hero_class)
    var selected:Dictionary=ROSTER.stats(id)
    var hp:int=int(selected.get("hp",-1))
    var progress:=preload("res://progression_rules.gd")
    var level:int=int(game.player_character.get("level",1))
    if hp>0:hp=progress.carry_hp(game,hp,progress.applied_level(game._combat_owner_key()))
    progress.set_applied_level(game._combat_owner_key(),level)
    game.player_hp=clampi(hp if hp>=0 else game.player_max_hp,1,game.player_max_hp)
    game.player_temp_hp=int(selected.get("temp_hp",0))
    game.model_index=0
    var visual:String=game._player_asset()
    game.player=game.scene_builder.body(destination,visual,Color.BEIGE)
    # A first-person camera filters the current actor's head mesh. New heroes
    # have different originals, so discard references to the old hero before
    # applying first-person occlusion to the newly spawned character.
    game.player_camera.first_person_meshes.clear()
    if game.first_person:game.set_first_person(true)
    game.hub_scenery.set("stream_target",game.player)
    game.inventory_equipment._refresh_equipped_abilities(game.INVENTORY.new().equipped_id("Body"))
    game._refresh_player_armor_speed()
    game._refresh_player_ac()
    game.enemies.player=game.player
    game.enemies.player_ac=game._current_player_ac()
    game.enemies.player_resistances=game.CORE.resistances(str(game.player_character.get("race","")),
        str(game.player_character.get("subrace","")))
    game.action_preferences=game.ACTION_PREFERENCES.new(game._combat_owner_key())
    game.active_combat_action=str(game.action_preferences.active)
    if game.active_combat_action=="":game.active_combat_action="Weapon Attack" if game.player_weapon_item!="" else "Unarmed Strike"
    game._update_active_attack_display()
    game._update_combat_hud()
    game.hud.queue_redraw()
    game.stick=Vector2.ZERO
    game.lock_enabled=false
    game.locked_target=null
    if is_instance_valid(game.targeting_overlay):game._cancel_combat_targeting()
    game._refresh_target()
    preload("res://subclass_choice.gd").offer_if_needed.call_deferred(game)
    game._show_combat_notice("Now controlling "+str(ROSTER.entry(id).name))
    print("HUB_PARTY_SWITCH ",old_id," -> ",id)
    return true
## Reading a hero model takes about a second, which froze the game when done in one go. It is read
## in the background and placed once it is ready.
func _finish_loading()->void:
    var paths:Array[String]=[str(ROSTER.entry(_loading_id).asset),IDLE_REFERENCE]
    for path in paths:
        if ResourceLoader.load_threaded_get_status(path)==ResourceLoader.THREAD_LOAD_IN_PROGRESS:return
    # Held until the companion is placed, so _spawn finds them already loaded.
    var held:Array=[]
    for path in paths:
        if ResourceLoader.load_threaded_get_status(path)==ResourceLoader.THREAD_LOAD_LOADED:held.append(ResourceLoader.load_threaded_get(path))
    var id:String=_loading_id
    _loading_id=""
    if game.player.global_position.distance_to(LAYOUT.hero(id).origin)<=MOBILE_RELEASE_RADIUS:_spawn(id)
func _update_mobile_streaming()->void:
    if not is_instance_valid(game.player):return
    if _loading_id!="":
        _finish_loading()
        return
    for row in ROSTER.ENTRIES:
        var id:String=str(row.id)
        if id==active_id:continue
        var dist:float=game.player.global_position.distance_to(LAYOUT.hero(id).origin)
        if OS.has_feature("android") or OS.get_environment("FOH_TEST_MOBILE_HUB_STREAMING")=="1":
            if dist>MOBILE_RELEASE_RADIUS and companions.has(id) and not moving_home.has(id):
                var old:Node3D=companions[id]
                if is_instance_valid(old):old.queue_free()
                companions.erase(id)
                return
            if dist<=MOBILE_LOAD_RADIUS and not companions.has(id):
                ResourceLoader.load_threaded_request(str(row.asset))
                ResourceLoader.load_threaded_request(IDLE_REFERENCE)
                _loading_id=id
                return
        elif not companions.has(id):
            _spawn(id)
            return
func _process(delta:float)->void:
    if not game.hub_mode:return
    for id in moving_home.keys():
        var actor:Node3D=companions.get(id)
        if not is_instance_valid(actor):
            moving_home.erase(id)
            continue
        var home:Vector3=LAYOUT.hero(id).origin
        var direction:Vector3=home-actor.global_position
        direction.y=0.0
        if direction.length()<0.08:
            actor.global_position=home
            _set_motion(actor,false)
            moving_home.erase(id)
        else:
            _set_motion(actor,true)
            actor.global_position+=direction.normalized()*minf(direction.length(),2.1*delta)
            actor.rotation.y=atan2(direction.x,direction.z)
    _elapsed+=delta
    if _elapsed<0.35:return
    _elapsed=0.0
    # However a hero got there, nobody is left standing in town at 0 hit points.
    if game.player_hp<=0:
        game.player_hp=game._effective_player_max_hp()
        game._saved_player_hp=game.player_hp
        game._save_combat_status()
        game._update_combat_hud()
    _update_mobile_streaming()
    var essence_ui:=game.get_node_or_null("HubPartyInteractionLayer/SharedEssenceBalance") as Label
    if is_instance_valid(essence_ui):essence_ui.text=_status_line()
    var id:String=nearby()
    if id!=_highlighted_id:
        if is_instance_valid(friend_outline):
            friend_outline.visible=false
        _highlighted_id=id
    if id!="" and companions.has(id) and not game.get_tree().paused:
        var target:Node3D=companions[id]
        if not is_instance_valid(friend_outline):
            friend_outline=preload("res://hub_target_outline.gd").new()
        if friend_outline.get_parent()!=target:
            if friend_outline.get_parent()!=null:friend_outline.get_parent().remove_child(friend_outline)
            target.add_child(friend_outline)
        friend_outline.visible=true
    elif is_instance_valid(friend_outline):
        friend_outline.visible=false
    if is_instance_valid(hint):
        hint.visible=id!="" and not game.get_tree().paused and not is_instance_valid(game.inventory_panel)
        if id!="":hint.text="Switch to "+str(ROSTER.entry(id).name)+" (E)"
func save_current()->void:
    if not game.hub_mode or active_id.is_empty():return
    ROSTER.save_hero(active_id,ROSTER._read_hero(),game.player_hp,
        game.player_temp_hp,int(game.player_character.get("level",1)))

func _status_line()->String:
    return "Level %d    Essence: %.2f" % [int(game.player_character.get("level",1)),BANK.amount()]
